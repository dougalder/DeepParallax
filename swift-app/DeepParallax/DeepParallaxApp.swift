//  DeepParallaxApp.swift
//  DeepParallax 2.0 — a native Mac and iPad app around the DeepParallax web app.
//  The window shows the web app; Apple's own encoder writes the videos (see VideoWriter.swift).

import SwiftUI

@main
struct DeepParallaxApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        #if os(macOS)
        .defaultSize(width: 1440, height: 900)
        #endif
    }
}

struct ContentView: View {
    var body: some View {
        WebView()
            #if os(macOS)
            .frame(minWidth: 900, minHeight: 600)
            #else
            .ignoresSafeArea(.container, edges: .bottom)
            #endif
    }
}
