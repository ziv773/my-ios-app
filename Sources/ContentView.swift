import SwiftUI
import WebKit

/// 全屏加载「电表故障速查手册」线上 PWA 的 WebView 容器。
/// 页面本身是 PWA，有 Service Worker 缓存，首次联网后断网也能用。
struct ContentView: View {
    private let appURL = URL(string: "https://wbapp-1c4h2dldskfity6ykhqv5t.app.workbuddy.host/?sharecode=K5DNAGEVAV")!

    var body: some View {
        WebView(url: appURL)
            .ignoresSafeArea(edges: .all)
    }
}

struct WebView: UIViewRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        // 允许网页存储（localStorage / IndexedDB），保证故障记录保存在本机
        let preferences = WKPreferences()
        preferences.javaScriptEnabled = true
        preferences.javaScriptCanOpenWindowsAutomatically = true
        config.preferences = preferences
        config.websiteDataStore = .default()

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.bounces = false
        webView.backgroundColor = UIColor(red: 0.957, green: 0.965, blue: 0.984, alpha: 1.0)
        webView.load(URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 30))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        // 首页自身是全屏应用，屏蔽长按放大镜/选择等原生干扰
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            webView.evaluateJavaScript(
                "document.documentElement.style.webkitTouchCallout='none';"
                + "document.documentElement.style.webkitUserSelect='none';"
            )
        }

        // 允许网页内 window.open / target=_blank 在同一 WebView 打开
        func webView(_ webView: WKWebView,
                     createWebViewWithConfiguration configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil, let u = navigationAction.request.url {
                webView.load(URLRequest(url: u))
            }
            return nil
        }
    }
}
