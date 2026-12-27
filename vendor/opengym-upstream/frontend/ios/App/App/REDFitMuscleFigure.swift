import SwiftUI
import WebKit

// The 3D muscle figure: the complete human-muscle-rig viewer (see NOTICE.md), built as a static page
// into `muscle-figure/` and shown offline. frontend/muscle-figure/ holds our changes and the build.

enum RFMuscleFigure {
    /// The clip that shows exactly this exercise; variants with other equipment keep their own media.
    /// The core may name an exercise in both languages, "Klimmzug (pull-up)"; the English name decides then.
    static func clip(for name: String) -> String? {
        // The same movement, only filmed from the side.
        let name = name.lowercased().replacing(" (side pov)", with: "").replacing(" (seitenansicht)", with: "")
        if name.hasSuffix(")"), let open = name.lastIndex(of: "("), let clip = clips[String(name[name.index(after: open)...].dropLast())] { return clip }
        return clips[name]
    }

    private static let clips: [String: String] = {
        let byClip: [String: [String]] = [
            "squat": ["squat", "kniebeuge", "air squat"],
            "push_up": ["push-up", "liegestütz"],
            "crunch": ["crunch floor", "crunch am boden"],
            "jumping_jack": ["jumping jack", "hampelmann"],
            "side_bend": ["side bend", "seitbeuge", "standing side bend", "stehende seitneigung"],
            "chin_up": ["chin-up", "klimmzug im untergriff"],
            "pull_up": ["pull-up", "klimmzug"],
            "muscle_up": ["muscle up", "muscle-up"],
            "hanging_leg_raise": ["hanging leg raise", "hängendes beinheben"],
            "skin_the_cat": ["skin the cat"],
            "inverted_row": ["inverted row", "umgekehrtes rudern"],
            "dip": ["chest dip", "brust-dip", "triceps dip", "trizeps-dip"],
            "cat_cow": ["cat cow stretch", "katze-kuh-dehnung"],
            "couch_stretch": ["couch stretch", "couch-stretch"],
            "bankdruecken": ["barbell bench press", "bankdrücken mit langhantel"],
            "kreuzheben": ["barbell romanian deadlift", "rumänisches kreuzheben mit langhantel"],
            "rudern": ["barbell bent over row", "langhantelrudern vorgebeugt"],
            "schulterdruecken": ["dumbbell standing overhead press", "überkopfdrücken stehend mit kurzhantel"],
            "seitheben": ["dumbbell lateral raise", "seitliches heben mit kurzhantel"],
            "frontheben": ["dumbbell front raise", "frontheben mit kurzhanteln"],
            "bizepscurl": ["dumbbell biceps curl", "bizeps-curl mit kurzhantel"],
            "ausfallschritt": ["dumbbell lunge", "ausfallschritt mit kurzhantel", "static lunge", "statischer ausfallschritt"],
            "hueftheben": ["low glute bridge on floor", "flache glute bridge am boden"],
            "wadenheben": ["standing calf raise", "stehendes wadenheben"],
            "beinheben": ["lying leg raise", "liegendes beinheben"],
        ]
        return Dictionary(byClip.flatMap { clip, names in names.map { ($0, clip) } }, uniquingKeysWith: { a, _ in a })
    }()
}

/// Opens the figure over the whole screen, so that neither the tab bar nor the running workout covers its own tabs.
struct RFMuscleFigureButton: View {
    let title: String
    var clip: String?
    @State private var open = false
    var body: some View {
        Button(title, systemImage: "rotate.3d") { open = true }.frame(minHeight: 44)
            .fullScreenCover(isPresented: $open) { NavigationStack { RFMuscleFigureView(clip: clip) } }
    }
}

/// The figure with all its tabs; `clip` starts that movement.
struct RFMuscleFigureView: View {
    var clip: String?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @State private var phase = RFFigureWebView.Phase.loading
    @State private var attempt = 0

    var body: some View {
        ZStack {
            (scheme == .dark ? Color.black : RFTheme.background).ignoresSafeArea()
            RFFigureWebView(clip: clip, still: reduceMotion, phase: $phase).id(attempt)
                .opacity(phase == .ready ? 1 : 0)
                .animation(.easeOut(duration: 0.25), value: phase)
                .ignoresSafeArea(.container, edges: .bottom)
            switch phase {
            case .loading: ProgressView("3D-Figur wird geladen").tint(RFTheme.accent)
            case .failed:
                ContentUnavailableView {
                    Label("3D-Figur lädt nicht", systemImage: "figure.stand")
                } actions: {
                    Button("Nochmals laden") { phase = .loading; attempt += 1 }.frame(minHeight: 44)
                }
            case .ready: EmptyView()
            }
        }
        .navigationTitle("3D-Figur").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Schließen", systemImage: "xmark") { dismiss() }.accessibilityIdentifier("redfit-figure-close") } }
        .accessibilityIdentifier("redfit-muscle-figure")
    }
}

private struct RFFigureWebView: UIViewRepresentable {
    enum Phase { case loading, ready, failed }
    let clip: String?
    let still: Bool
    @Binding var phase: Phase

    func makeCoordinator() -> Coordinator { Coordinator(phase: $phase) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(RFFigureFiles(), forURLScheme: RFFigureFiles.scheme)
        config.userContentController.add(RFWeakHandler(context.coordinator), name: "figure")
        // The page counts as shown once the figure stands, not when its HTML has arrived.
        config.userContentController.addUserScript(WKUserScript(source: """
        (() => { const say = m => webkit.messageHandlers.figure.postMessage(m); const t = setInterval(() => { if (window.hmr?.ready) { clearInterval(t); window.hmr.ready.then(() => say('ready'), () => say('failed')) } }, 50) })()
        """, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        let view = WKWebView(frame: .zero, configuration: config)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.isScrollEnabled = false
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.navigationDelegate = context.coordinator
        view.uiDelegate = context.coordinator
        var url = URLComponents(string: "\(RFFigureFiles.scheme)://app/index.html")!
        var query = [URLQueryItem(name: "app", value: "1")]
        if let clip { query.append(URLQueryItem(name: "clip", value: clip)) }
        if still { query.append(URLQueryItem(name: "still", value: "1")) }
        url.queryItems = query
        view.load(URLRequest(url: url.url!))
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.stopLoading()
        view.configuration.userContentController.removeAllScriptMessageHandlers()
        view.loadHTMLString("", baseURL: nil) // frees the GPU memory at once
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        @Binding var phase: Phase
        init(phase: Binding<Phase>) { _phase = phase }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) { phase = message.body as? String == "ready" ? .ready : .failed }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { phase = .failed }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { phase = .failed }

        /// Only the bundled page opens here; the licence links go to Safari.
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { return decisionHandler(.cancel) }
            if url.scheme == RFFigureFiles.scheme || url.scheme == "about" || url.scheme == "blob" { return decisionHandler(.allow) }
            if action.navigationType == .linkActivated, url.scheme == "https" { UIApplication.shared.open(url) }
            decisionHandler(.cancel)
        }
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url {
                if url.scheme == RFFigureFiles.scheme { webView.load(action.request) } else if url.scheme == "https" { UIApplication.shared.open(url) }
            }
            return nil
        }
    }
}

/// WebKit keeps its message handlers alive; this one lets the view go.
private final class RFWeakHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}

/// Serves the files of `muscle-figure/` from the app bundle, nothing outside that folder.
private final class RFFigureFiles: NSObject, WKURLSchemeHandler {
    static let scheme = "redfit-figure"
    private static let types = [
        "html": "text/html; charset=utf-8", "js": "text/javascript; charset=utf-8", "css": "text/css; charset=utf-8",
        "json": "application/json", "md": "text/plain; charset=utf-8", "txt": "text/plain; charset=utf-8",
        "woff2": "font/woff2", "glb": "model/gltf-binary", "png": "image/png", "svg": "image/svg+xml",
    ]
    private let root = Bundle.main.resourceURL!.appending(path: "muscle-figure", directoryHint: .isDirectory).standardizedFileURL

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url else { return task.didFailWithError(URLError(.badURL)) }
        let file = root.appending(path: url.path(percentEncoded: false)).standardizedFileURL
        guard file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file, options: .mappedIfSafe) else {
            task.didReceive(HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: nil)!)
            return task.didFinish()
        }
        task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: [
            "Content-Type": Self.types[file.pathExtension] ?? "application/octet-stream",
            "Content-Length": String(data.count),
        ])!)
        task.didReceive(data)
        task.didFinish()
    }
    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}

/// `-REDFitFigureReport`: opens the figure in motion and prints how many pictures per second it reaches, for a check over the cable.
@MainActor enum RFFigureReport {
    static func runIfAsked() async {
        guard ProcessInfo.processInfo.arguments.contains("-REDFitFigureReport") else { return }
        try? await Task.sleep(for: .seconds(6))
        guard let root = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController }).first else { return print("RFFIGURE no window") }
        let shown = UIHostingController(rootView: NavigationStack { RFMuscleFigureView(clip: "bizepscurl") })
        shown.modalPresentationStyle = .fullScreen
        root.present(shown, animated: false)
        try? await Task.sleep(for: .seconds(9))
        func web(_ v: UIView) -> WKWebView? { v as? WKWebView ?? v.subviews.lazy.compactMap(web).first }
        let js = "return await new Promise(r => { let n = 0, worst = 0, t = performance.now(), last = t; const f = now => { worst = Math.max(worst, now - last); last = now; if (now - t > 6000) { const c = document.querySelector('canvas'); r(Math.round(n * 1000 / (now - t)) + ' fps, longest ' + Math.round(worst) + ' ms, ' + c.width + 'x' + c.height) } else { n++; requestAnimationFrame(f) } }; requestAnimationFrame(f) })"
        let result = try? await web(shown.view)?.callAsyncJavaScript(js, arguments: [:], in: nil, contentWorld: .page)
        print("RFFIGURE \(result as? String ?? "no answer")"); fflush(stdout)
        shown.dismiss(animated: false)
    }
}
