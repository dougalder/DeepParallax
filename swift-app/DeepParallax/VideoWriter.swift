//  VideoWriter.swift
//  Turns the web app's finished frames into an MP4 with Apple's own encoder (H.264 or HEVC),
//  and adds the soundtrack as AAC. All of this runs on the bridge's background queue.

import Foundation
import AVFoundation
import Accelerate
import ImageIO

final class VideoWriter {
    let name: String
    private let url: URL
    private let width: Int, height: Int, fps: Int32
    private let writer: AVAssetWriter
    private let videoInput: AVAssetWriterInput
    private let adaptor: AVAssetWriterInputPixelBufferAdaptor
    private var audioInput: AVAssetWriterInput?

    // the soundtrack, as interleaved 32-bit float samples, sent a little ahead of the pictures
    private var pcm = Data()
    private var pcmRate = 48000.0
    private var pcmChannels = 2
    private var pcmSent = 0
    private var audioFormat: CMAudioFormatDescription?

    init(width: Int, height: Int, fps: Int, bitrate: Int, hevc: Bool, audio: Bool, name: String) throws {
        guard width >= 16, height >= 16, width % 2 == 0, height % 2 == 0 else { throw BridgeError("Video size \(width) × \(height) is not usable.") }
        self.width = width; self.height = height; self.fps = Int32(max(1, fps)); self.name = name
        url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("mp4")
        writer = try AVAssetWriter(outputURL: url, fileType: .mp4)

        var compression: [String: Any] = [AVVideoAverageBitRateKey: bitrate,
                                          AVVideoExpectedSourceFrameRateKey: fps,
                                          AVVideoMaxKeyFrameIntervalKey: fps * 2]
        if !hevc { compression[AVVideoProfileLevelKey] = AVVideoProfileLevelH264HighAutoLevel }
        let settings: [String: Any] = [
            AVVideoCodecKey: hevc ? AVVideoCodecType.hevc : AVVideoCodecType.h264,
            AVVideoWidthKey: width, AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: compression,
            AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                                        AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                                        AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2]]
        videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        videoInput.expectsMediaDataInRealTime = false
        adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: videoInput, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height])
        guard writer.canAdd(videoInput) else { throw BridgeError("This Mac cannot make \(hevc ? "HEVC" : "H.264") video at \(width) × \(height).") }
        writer.add(videoInput)

        if audio {
            let a = AVAssetWriterInput(mediaType: .audio, outputSettings: [
                AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48000, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 192_000])
            a.expectsMediaDataInRealTime = false
            if writer.canAdd(a) { writer.add(a); audioInput = a }
        }
        guard writer.startWriting() else { throw writer.error ?? BridgeError("The video encoder could not start.") }
        writer.startSession(atSourceTime: .zero)
    }

    func setAudio(_ data: Data, rate: Double, channels: Int) {
        pcm = data; pcmRate = rate; pcmChannels = max(1, channels); pcmSent = 0
    }

    func appendFrame(index: Int, data: Data, format: String) throws {
        try wait(for: videoInput, aheadSeconds: Double(index) / Double(fps))
        guard let pool = adaptor.pixelBufferPool else { throw writer.error ?? BridgeError("The video encoder is not ready.") }
        var out: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &out)
        guard let pb = out else { throw BridgeError("Out of memory for video frames.") }
        CVBufferSetAttachment(pb, kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_ITU_R_709_2, .shouldPropagate)
        CVBufferSetAttachment(pb, kCVImageBufferTransferFunctionKey, kCVImageBufferTransferFunction_ITU_R_709_2, .shouldPropagate)
        CVBufferSetAttachment(pb, kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_709_2, .shouldPropagate)

        CVPixelBufferLockBaseAddress(pb, [])
        defer { CVPixelBufferUnlockBaseAddress(pb, []) }
        guard let base = CVPixelBufferGetBaseAddress(pb) else { throw BridgeError("Out of memory for video frames.") }
        let rowBytes = CVPixelBufferGetBytesPerRow(pb)

        if format == "rgba" {
            // the page's pixels are red-green-blue-alpha; the encoder wants blue-green-red-alpha
            guard data.count >= width * height * 4 else { throw BridgeError("A frame arrived incomplete (\(data.count) bytes).") }
            var err: vImage_Error = kvImageNoError
            data.withUnsafeBytes { raw in
                var src = vImage_Buffer(data: UnsafeMutableRawPointer(mutating: raw.baseAddress!), height: vImagePixelCount(height),
                                        width: vImagePixelCount(width), rowBytes: width * 4)
                var dst = vImage_Buffer(data: base, height: vImagePixelCount(height), width: vImagePixelCount(width), rowBytes: rowBytes)
                let map: [UInt8] = [2, 1, 0, 3]
                err = vImagePermuteChannels_ARGB8888(&src, &dst, map, vImage_Flags(kvImageNoFlags))
            }
            if err != kvImageNoError { throw BridgeError("Could not convert a frame (\(err)).") }
        } else {
            // backup route: each frame arrives as a JPEG picture
            guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
                  let ctx = CGContext(data: base, width: width, height: height, bitsPerComponent: 8, bytesPerRow: rowBytes,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
            else { throw BridgeError("A frame could not be read.") }
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }

        let time = CMTime(value: CMTimeValue(index), timescale: fps)
        guard adaptor.append(pb, withPresentationTime: time) else { throw writer.error ?? BridgeError("The video encoder stopped.") }
        try feedAudio(upTo: Double(index + 1) / Double(fps) + 0.5)
    }

    /// waits until an input can take more; meanwhile keeps the sound flowing so the two never wait for each other
    private func wait(for input: AVAssetWriterInput, aheadSeconds: Double) throws {
        var ahead = aheadSeconds + 0.5
        let start = Date()
        while !input.isReadyForMoreMediaData {
            if writer.status == .failed { throw writer.error ?? BridgeError("The video encoder stopped.") }
            if Date().timeIntervalSince(start) > 60 { throw BridgeError("The video encoder stopped responding.") }
            if input !== audioInput { ahead += 0.25; try feedAudio(upTo: ahead) }
            usleep(2000)
        }
    }

    private var pcmFrames: Int { pcm.count / (4 * pcmChannels) }

    private func feedAudio(upTo seconds: Double) throws {
        guard let audioInput, !pcm.isEmpty else { return }
        let target = min(pcmFrames, Int(seconds * pcmRate))
        while pcmSent < target && audioInput.isReadyForMoreMediaData {
            let n = min(4800, target - pcmSent)
            guard let buffer = makeAudioBuffer(start: pcmSent, count: n) else { throw BridgeError("The soundtrack could not be prepared.") }
            guard audioInput.append(buffer) else { throw writer.error ?? BridgeError("The sound encoder stopped.") }
            pcmSent += n
        }
    }

    private func makeAudioBuffer(start: Int, count: Int) -> CMSampleBuffer? {
        if audioFormat == nil {
            var asbd = AudioStreamBasicDescription(mSampleRate: pcmRate, mFormatID: kAudioFormatLinearPCM,
                                                   mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,
                                                   mBytesPerPacket: UInt32(4 * pcmChannels), mFramesPerPacket: 1,
                                                   mBytesPerFrame: UInt32(4 * pcmChannels), mChannelsPerFrame: UInt32(pcmChannels),
                                                   mBitsPerChannel: 32, mReserved: 0)
            CMAudioFormatDescriptionCreate(allocator: kCFAllocatorDefault, asbd: &asbd, layoutSize: 0, layout: nil,
                                           magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &audioFormat)
        }
        guard let format = audioFormat else { return nil }
        let bytes = count * 4 * pcmChannels, offset = start * 4 * pcmChannels
        var block: CMBlockBuffer?
        guard CMBlockBufferCreateWithMemoryBlock(allocator: kCFAllocatorDefault, memoryBlock: nil, blockLength: bytes,
                                                 blockAllocator: kCFAllocatorDefault, customBlockSource: nil, offsetToData: 0,
                                                 dataLength: bytes, flags: 0, blockBufferOut: &block) == noErr, let block else { return nil }
        let copied: OSStatus = pcm.withUnsafeBytes { raw in
            CMBlockBufferReplaceDataBytes(with: raw.baseAddress!.advanced(by: offset), blockBuffer: block, offsetIntoDestination: 0, dataLength: bytes)
        }
        guard copied == noErr else { return nil }
        var sample: CMSampleBuffer?
        let pts = CMTime(value: CMTimeValue(start), timescale: CMTimeScale(pcmRate))
        guard CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: kCFAllocatorDefault, dataBuffer: block, formatDescription: format,
                                                                   sampleCount: count, presentationTimeStamp: pts, packetDescriptions: nil,
                                                                   sampleBufferOut: &sample) == noErr else { return nil }
        return sample
    }

    func finish(_ completion: @escaping (Result<URL, Error>) -> Void) {
        do {
            videoInput.markAsFinished()
            if let audioInput {
                while pcmSent < pcmFrames {
                    try wait(for: audioInput, aheadSeconds: 0)
                    try feedAudio(upTo: .greatestFiniteMagnitude)
                }
                audioInput.markAsFinished()
            }
        } catch { cancel(); completion(.failure(error)); return }
        writer.finishWriting { [self] in
            if writer.status == .completed { completion(.success(url)) }
            else { completion(.failure(writer.error ?? BridgeError("The video could not be finished."))) }
        }
    }

    func cancel() {
        if writer.status == .writing { writer.cancelWriting() }
        try? FileManager.default.removeItem(at: url)
    }
}
