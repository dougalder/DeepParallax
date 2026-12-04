//  Bridge.swift
//  Answers the web app's requests to "dpx://bridge/<command>?…". The request body carries the data
//  (a video frame, the soundtrack, a file to save), and the answer is a small JSON message.
//
//  Commands: ping · begin · frame · audio · finish · cancel · save · reveal · open · share

import Foundation
import WebKit

struct BridgeError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

final class Bridge: NSObject, WKURLSchemeHandler {
    weak var webView: WKWebView?
    /// video sessions, only touched on `queue`
    private var sessions: [String: VideoWriter] = [:]
    /// requests the web view gave up on (answering those would crash)
    private var stopped = Set<ObjectIdentifier>()
    /// the heavy work (encoding) happens here, away from the main thread
    private let queue = DispatchQueue(label: "DeepParallax.bridge", qos: .userInitiated)

    // MARK: WKURLSchemeHandler
    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url else { return }
        let headers = ["Access-Control-Allow-Origin": "*", "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
                       "Access-Control-Allow-Headers": "*", "Cache-Control": "no-store"]
        if urlSchemeTask.request.httpMethod == "OPTIONS" {
            let r = HTTPURLResponse(url: url, statusCode: 204, httpVersion: "HTTP/1.1", headerFields: headers)!
            urlSchemeTask.didReceive(r); urlSchemeTask.didFinish(); return
        }
        let cmd = url.lastPathComponent
        var params: [String: String] = [:]
        URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.forEach { params[$0.name] = $0.value ?? "" }
        let body = Bridge.readBody(urlSchemeTask.request)
        let key = ObjectIdentifier(urlSchemeTask)
        handle(cmd: cmd, params: params, body: body) { [weak self] result in
            DispatchQueue.main.async {
                guard let self, !self.stopped.contains(key) else { return }
                var h = headers
                let status: Int, data: Data
                switch result {
                case .success(let d): status = 200; data = d; h["Content-Type"] = "application/json"
                case .failure(let e): status = 500; data = Data(e.localizedDescription.utf8); h["Content-Type"] = "text/plain; charset=utf-8"
                }
                let r = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: h)!
                urlSchemeTask.didReceive(r)
                urlSchemeTask.didReceive(data)
                urlSchemeTask.didFinish()
            }
        }
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {
        stopped.insert(ObjectIdentifier(urlSchemeTask))
    }

    static func readBody(_ request: URLRequest) -> Data {
        if let d = request.httpBody { return d }
        guard let stream = request.httpBodyStream else { return Data() }
        stream.open(); defer { stream.close() }
        var out = Data()
        let size = 1 << 20
        var buffer = [UInt8](repeating: 0, count: size)
        while true {
            let n = stream.read(&buffer, maxLength: size)
            if n <= 0 { break }
            out.append(buffer, count: n)
        }
        return out
    }

    // MARK: commands
    func handle(cmd: String, params: [String: String], body: Data, done: @escaping (Result<Data, Error>) -> Void) {
        func json(_ o: [String: Any]) -> Result<Data, Error> {
            do { return .success(try JSONSerialization.data(withJSONObject: o)) } catch { return .failure(error) }
        }
        func int(_ k: String, _ d: Int = 0) -> Int { Int(params[k] ?? "") ?? d }

        switch cmd {
        case "ping":
            // the web app checks that data arrives intact before trusting this route
            var sum = 0
            body.withUnsafeBytes { raw in for b in raw.bindMemory(to: UInt8.self) { sum = (sum + Int(b)) % 1000003 } }
            done(json(["bytes": body.count, "sum": sum, "platform": Saver.platform, "version": Saver.appVersion]))

        case "begin":
            queue.async {
                do {
                    let w = try VideoWriter(width: int("w"), height: int("h"), fps: int("fps", 30), bitrate: int("bitrate", 20_000_000),
                                            hevc: params["codec"] == "hevc", audio: params["audio"] == "1",
                                            name: params["name"] ?? "DeepParallax.mp4")
                    let id = UUID().uuidString
                    self.sessions[id] = w
                    done(json(["id": id]))
                } catch { done(.failure(error)) }
            }

        case "frame":
            queue.async {
                guard let w = self.sessions[params["id"] ?? ""] else { done(.failure(BridgeError("That video is no longer being made."))); return }
                do { try w.appendFrame(index: int("n"), data: body, format: params["fmt"] ?? "rgba"); done(json(["ok": true])) }
                catch { done(.failure(error)) }
            }

        case "audio":
            queue.async {
                guard let w = self.sessions[params["id"] ?? ""] else { done(.failure(BridgeError("That video is no longer being made."))); return }
                w.setAudio(body, rate: Double(params["rate"] ?? "") ?? 48000, channels: int("ch", 2))
                done(json(["ok": true]))
            }

        case "finish":
            queue.async {
                guard let w = self.sessions.removeValue(forKey: params["id"] ?? "") else { done(.failure(BridgeError("That video is no longer being made."))); return }
                w.finish { result in
                    switch result {
                    case .failure(let e): done(.failure(e))
                    case .success(let tmp):
                        DispatchQueue.main.async {
                            do { done(json(try Saver.keep(fileAt: tmp, name: w.name))) } catch { done(.failure(error)) }
                        }
                    }
                }
            }

        case "cancel":
            queue.async {
                self.sessions.removeValue(forKey: params["id"] ?? "")?.cancel()
                done(json(["ok": true]))
            }

        case "save":
            DispatchQueue.main.async {
                do { done(json(try Saver.keep(data: body, name: params["name"] ?? "DeepParallax file"))) } catch { done(.failure(error)) }
            }

        case "reveal", "open", "share":
            DispatchQueue.main.async {
                Saver.act(cmd, path: params["path"] ?? "", from: self.webView)
                done(json(["ok": true]))
            }

        default:
            done(.failure(BridgeError("Unknown request: \(cmd)")))
        }
    }
}
