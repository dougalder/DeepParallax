//  WebView.swift
//  Shows DeepParallax.html (bundled with the app) in a web view, and connects it to Swift.

import SwiftUI
import WebKit
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// One web view for the whole app, kept alive while the window is open.
final class WebHost: NSObject, WKUIDelegate, WKNavigationDelegate, WKScriptMessageHandlerWithReply {
    static let shared = WebHost()
    let bridge = Bridge()
    private var pageURL: URL?

    lazy var webView: WKWebView = {
        let config = WKWebViewConfiguration()
        // "dpx://bridge/…" addresses are answered by Swift (Bridge.swift): video frames, sound and saved files
        config.setURLSchemeHandler(bridge, forURLScheme: "dpx")
        // a second, slower channel, used only if the dpx addresses don't work
        config.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "dpx")
        config.applicationNameForUserAgent = "DeepParallaxApp/2.0"
        config.mediaTypesRequiringUserActionForPlayback = []
        #if os(iOS)
        config.allowsInlineMediaPlayback = true
        #endif
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.uiDelegate = self
        wv.navigationDelegate = self
        if #available(macOS 13.3, iOS 16.4, *) { wv.isInspectable = true }   // Safari › Develop can inspect it
        bridge.webView = wv
        if let url = Bundle.main.url(forResource: "DeepParallax", withExtension: "html") {
            pageURL = url
            wv.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else {
            wv.loadHTMLString("<h2 style='font-family:sans-serif'>DeepParallax.html is missing from the app.</h2>", baseURL: nil)
        }
        return wv
    }()

    // MARK: message channel (backup route)
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping (Any?, String?) -> Void) {
        guard let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else {
            replyHandler(nil, "Bad message"); return
        }
        var params: [String: String] = [:]
        for (k, v) in (body["params"] as? [String: Any] ?? [:]) { params[k] = "\(v)" }
        let data = (body["b64"] as? String).flatMap { Data(base64Encoded: $0) } ?? Data()
        bridge.handle(cmd: cmd, params: params, body: data) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let json): replyHandler(String(data: json, encoding: .utf8) ?? "{}", nil)
                case .failure(let error):
                    let o = (try? JSONSerialization.data(withJSONObject: ["error": error.localizedDescription])) ?? Data()
                    replyHandler(String(data: o, encoding: .utf8) ?? "{}", nil)
                }
            }
        }
    }

    // MARK: navigation — the app page stays put; web links open in the browser
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { decisionHandler(.allow); return }
        let scheme = url.scheme ?? ""
        if scheme == "http" || scheme == "https" {
            if navigationAction.targetFrame?.isMainFrame ?? true { openExternally(url); decisionHandler(.cancel); return }
            decisionHandler(.allow); return
        }
        // a file dropped outside the drop area would otherwise replace the app with that file
        if scheme == "file", let page = pageURL, url.path != page.path, navigationAction.targetFrame?.isMainFrame ?? false {
            decisionHandler(.cancel); return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url { openExternally(url) }
        return nil
    }

    private func openExternally(_ url: URL) {
        #if os(macOS)
        NSWorkspace.shared.open(url)
        #else
        UIApplication.shared.open(url)
        #endif
    }

    #if os(macOS)
    // MARK: the Open… dialog for <input type=file> (iPad shows its own picker)
    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.begin { response in completionHandler(response == .OK ? panel.urls : nil) }
    }
    #endif
}

#if os(macOS)
struct WebView: NSViewRepresentable {
    func makeNSView(context: Context) -> WKWebView { WebHost.shared.webView }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
#else
struct WebView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView { WebHost.shared.webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
#endif
