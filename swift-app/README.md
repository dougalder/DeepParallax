# DeepParallax for Mac and iPad (version 2.0)

This is DeepParallax as a real app, written in Swift. It shows the same DeepParallax you know (the
file `DeepParallax/DeepParallax.html` inside this folder), and adds what a web page can't do well:

- **Apple's own video encoder** writes every export: H.264 or HEVC, up to 4K, with the soundtrack
  as AAC sound. No more browser encoder quirks.
- **Files save straight to your Downloads folder** on a Mac, with **Show in Finder** and **Open**
  buttons. On an iPad they are kept in the app's folder (Files › On My iPad › DeepParallax) and the
  **Share** sheet offers *Save Video* (to Photos), AirDrop and the rest.
- A normal Mac window with an **Open…** dialog, drag and drop, and paste.

## Building it

1. Double-click `DeepParallax.xcodeproj` to open it in Xcode.
2. At the top of the Xcode window, choose **My Mac** as the destination, then press **⌘R** (Run).
   The first time, macOS may ask whether DeepParallax may use your Downloads folder: click **Allow**.

### On an iPad (free Apple ID, no paid membership needed)

1. Xcode › Settings › Accounts: add your Apple ID.
2. Click the project (blue icon, top of the list on the left) › target **DeepParallax** ›
   **Signing & Capabilities** › Team: choose **(Your Name) (Personal Team)**.
3. Plug in the iPad, choose it as the destination at the top of the window, and press **⌘R**.
4. On the iPad, the first time: Settings › Privacy & Security › **Developer Mode** on (it restarts),
   then Settings › General › **VPN & Device Management** › trust your Apple ID.

With a free Apple ID the app works for **7 days**; run it from Xcode again to renew it.

## How it fits together

| File | What it does |
|---|---|
| `DeepParallaxApp.swift` | The app and its window |
| `WebView.swift` | Shows DeepParallax.html, the Open… dialog, keeps web links in your browser |
| `Bridge.swift` | Answers the page's requests (`dpx://bridge/…`): video frames, sound, saving |
| `VideoWriter.swift` | Apple's encoder (AVFoundation): frames → MP4, soundtrack → AAC |
| `Saver.swift` | Puts finished files in Downloads (Mac) or the app's folder and Share sheet (iPad) |
| `DeepParallax.html` | The DeepParallax app itself; also works on its own in any browser |

To update the app, replace `DeepParallax/DeepParallax.html` with a newer one and run again.

The page shows **Browser check › DeepParallax app: Yes** on the Main tab when the connection to Swift
works. If it ever fails, the page quietly falls back to its own browser encoder.

To look inside the page while it runs: Safari › Settings › Advanced › "Show features for web
developers", then Safari › Develop › (your Mac) › DeepParallax.
