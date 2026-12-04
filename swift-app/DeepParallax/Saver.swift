//  Saver.swift
//  Where finished files go.
//  Mac: straight into your Downloads folder (with "-2", "-3"… added if the name is taken).
//  iPad: into the app's own folder, which the Files app shows under On My iPad › DeepParallax,
//  and the Share sheet offers "Save Video" (to Photos), AirDrop and the rest.

import Foundation
import WebKit
#if os(macOS)
import AppKit
#else
import UIKit
#endif

enum Saver {
    #if os(macOS)
    static let platform = "mac"
    #else
    static let platform = "ios"
    #endif
    static var appVersion: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2" }

    /// files made since the Share sheet was last shown (iPad)
    private static var recent: [URL] = []

    private static var folder: URL {
        #if os(macOS)
        let f = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first ?? FileManager.default.temporaryDirectory
        #else
        let f = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        #endif
        try? FileManager.default.createDirectory(at: f, withIntermediateDirectories: true)
        return f
    }

    private static func cleanName(_ name: String) -> String {
        let bad = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        let s = name.components(separatedBy: bad).joined(separator: " ").trimmingCharacters(in: .whitespaces)
        return s.isEmpty ? "DeepParallax file" : s
    }

    /// a free name in the folder: "name.mp4", then "name-2.mp4", "name-3.mp4"…
    private static func freeURL(for name: String) -> URL {
        let clean = cleanName(name)
        let ext = (clean as NSString).pathExtension, stem = (clean as NSString).deletingPathExtension
        var url = folder.appendingPathComponent(clean)
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = folder.appendingPathComponent(ext.isEmpty ? "\(stem)-\(n)" : "\(stem)-\(n).\(ext)")
            n += 1
        }
        return url
    }

    private static func info(_ url: URL) -> [String: Any] {
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
        recent.append(url)
        return ["name": url.lastPathComponent, "size": size, "path": url.path, "where": platform == "mac" ? "downloads" : "app"]
    }

    static func keep(fileAt tmp: URL, name: String) throws -> [String: Any] {
        let dest = freeURL(for: name)
        try FileManager.default.moveItem(at: tmp, to: dest)
        return info(dest)
    }

    static func keep(data: Data, name: String) throws -> [String: Any] {
        let dest = freeURL(for: name)
        try data.write(to: dest)
        return info(dest)
    }

    /// reveal / open (Mac), share (iPad; one file, or everything made since the last time)
    static func act(_ cmd: String, path: String, from webView: WKWebView?) {
        let url = path.isEmpty ? nil : URL(fileURLWithPath: path)
        #if os(macOS)
        switch cmd {
        case "reveal": if let url { NSWorkspace.shared.activateFileViewerSelecting([url]) }
        case "open": if let url { NSWorkspace.shared.open(url) }
        default: if let url { NSWorkspace.shared.activateFileViewerSelecting([url]) }
        }
        #else
        let items: [URL] = url.map { [$0] } ?? recent
        recent.removeAll()
        guard !items.isEmpty, let view = webView,
              let root = view.window?.rootViewController else { return }
        var top = root
        while let p = top.presentedViewController { top = p }
        let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = view
            pop.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
            pop.permittedArrowDirections = []
        }
        top.present(sheet, animated: true)
        #endif
    }
}
