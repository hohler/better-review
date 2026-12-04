import Cocoa
import WebKit
// Runs the demo page in a real WKWebView (the engine of the app on macOS), plays the JS steps given as arguments and saves the real window pixels as w0.png, w1.png, ... Needs the server of capture.sh. Build: swiftc -O webview.swift -o /tmp/webview
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 880), styleMask: [.titled], backing: .buffered, defer: false)
let cfg = WKWebViewConfiguration()
cfg.websiteDataStore = .nonPersistent() // no cache, or an old fixture is shown
let web = WKWebView(frame: win.contentView!.bounds, configuration: cfg)
win.contentView!.addSubview(web)
win.orderFrontRegardless()
web.load(URLRequest(url: URL(string: "http://127.0.0.1:4718/docs/demo/index.html?t=\(Date().timeIntervalSince1970)")!, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData))
let steps = Array(CommandLine.arguments.dropFirst())
func run(_ i: Int) {
  if i >= steps.count { exit(0) }
  web.evaluateJavaScript(steps[i]) { res, err in
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
      typealias Fn = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
      let fn = unsafeBitCast(dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage"), to: Fn.self)
      if let cg = fn(.null, 8, UInt32(win.windowNumber), 1)?.takeRetainedValue() {
        try? NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "w\(i).png"))
        print("step \(i): js=\(res ?? err?.localizedDescription ?? "-") \(cg.width)x\(cg.height)")
      } else { print("step \(i): no image") }
      run(i + 1)
    }
  }
}
DispatchQueue.main.asyncAfter(deadline: .now() + 3) { run(0) }
app.run()
