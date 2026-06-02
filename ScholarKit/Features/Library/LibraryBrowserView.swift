import SwiftUI
import WebKit

struct LibraryBrowserView: View {
    @AppStorage("library_url") private var libraryURLString = "https://www.lib.kyoto-u.ac.jp"
    @State private var inputURL = ""
    @State private var currentURL: URL?
    @State private var isLoading = false
    @State private var canGoBack = false
    @State private var canGoForward = false
    @State private var webViewKey = UUID()

    var body: some View {
        VStack(spacing: 0) {
            // アドレスバー
            HStack(spacing: 8) {
                Image(systemName: "lock.fill").foregroundStyle(.green).font(.caption)
                TextField("URLを入力", text: $inputURL)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .autocapitalization(.none)
                    .onSubmit { navigate() }
                    .font(.callout)
                Button { navigate() } label: {
                    Image(systemName: "arrow.right.circle.fill").foregroundStyle(.blue)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.systemGray6))
            .cornerRadius(10)
            .padding(.horizontal)
            .padding(.top, 8)

            // ナビゲーションバー
            HStack(spacing: 20) {
                Button { webViewKey = UUID() } label: {
                    Image(systemName: "arrow.left").font(.body)
                }
                .disabled(!canGoBack)

                Button {} label: { Image(systemName: "arrow.right").font(.body) }
                    .disabled(!canGoForward)

                Spacer()

                if isLoading {
                    ProgressView().scaleEffect(0.8)
                }

                Button {
                    webViewKey = UUID()
                    if let url = URL(string: libraryURLString) { currentURL = url }
                } label: {
                    Image(systemName: "building.columns").font(.body)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)

            Divider()

            // WebView
            if let url = currentURL {
                WebViewContainer(url: url, isLoading: $isLoading, currentURLString: $inputURL)
                    .id(webViewKey)
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(.blue.opacity(0.3))
                    Text("大学図書館ブラウザ")
                        .font(.title2.bold())
                    Text("URLを入力するか「図書館」ボタンで\nデフォルトの図書館サイトを開きます")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    Button("図書館サイトを開く") {
                        inputURL = libraryURLString
                        navigate()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
                Spacer()
            }
        }
        .navigationTitle("図書館ブラウザ")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            inputURL = libraryURLString
            if currentURL == nil && !libraryURLString.isEmpty {
                navigate()
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        libraryURLString = inputURL
                    } label: { Label("デフォルトに設定", systemImage: "star") }
                } label: { Image(systemName: "ellipsis.circle") }
            }
        }
    }

    private func navigate() {
        var urlString = inputURL.trimmingCharacters(in: .whitespaces)
        if !urlString.hasPrefix("http") { urlString = "https://" + urlString }
        currentURL = URL(string: urlString)
    }
}

struct WebViewContainer: UIViewRepresentable {
    let url: URL
    @Binding var isLoading: Bool
    @Binding var currentURLString: String

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    class Coordinator: NSObject, WKNavigationDelegate {
        let parent: WebViewContainer
        init(_ parent: WebViewContainer) { self.parent = parent }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            parent.isLoading = true
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            parent.isLoading = false
            if let url = webView.url?.absoluteString {
                parent.currentURLString = url
            }
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            parent.isLoading = false
        }
    }
}
