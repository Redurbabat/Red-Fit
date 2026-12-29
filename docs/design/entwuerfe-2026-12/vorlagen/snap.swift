import AppKit
import WebKit
let a = CommandLine.arguments, w = Double(a[3])!, h = Double(a[4])!
final class D: NSObject, WKNavigationDelegate { func webView(_ v: WKWebView, didFinish n: WKNavigation!) {
  DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { let c = WKSnapshotConfiguration(); c.snapshotWidth = NSNumber(value: w)
    v.takeSnapshot(with: c) { i, e in
      if let t = i?.tiffRepresentation, let r = NSBitmapImageRep(data: t) { try? r.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2])) } else { print(e as Any) }
      exit(0) } } } }
NSApplication.shared.setActivationPolicy(.prohibited)
let v = WKWebView(frame: CGRect(x: 0, y: 0, width: w, height: h)); let d = D(); v.navigationDelegate = d
let win = NSWindow(contentRect: v.frame, styleMask: [.borderless], backing: .buffered, defer: false); win.contentView = v
let u = URL(fileURLWithPath: a[1]); v.loadFileURL(u, allowingReadAccessTo: u.deletingLastPathComponent())
NSApplication.shared.run()
