import UIKit
import WebKit

/// The whole app: a native shell around the mobile YouTube web client
/// (m.youtube.com) with inline playback, picture in picture support,
/// background audio and a few quality-of-life controls.
final class BrowserViewController: UIViewController {

    private enum Constants {
        static let homeURLString = "https://m.youtube.com/"
        static let searchURLString = "https://m.youtube.com/results?search_query="
        static let desktopUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) "
            + "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Safari/605.1.15"
    }

    private static let homeURL = URL(string: Constants.homeURLString)!

    private let settings = AppSettings.shared

    private var webView: WKWebView!
    private var webViewConfiguration: WKWebViewConfiguration!
    private let progressView = UIProgressView(progressViewStyle: .bar)
    private let toolbar = UIToolbar()
    private var backButton: UIBarButtonItem!
    private var forwardButton: UIBarButtonItem!
    private var shareButton: UIBarButtonItem!
    private var progressObservation: NSKeyValueObservation?
    private var canGoBackObservation: NSKeyValueObservation?
    private var canGoForwardObservation: NSKeyValueObservation?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureWebView()
        configureProgressView()
        configureToolbar()
        layoutInterface()
        observeWebView()
        applyUserScripts()
        applyUserAgent()
        loadHome()
    }

    // MARK: - Interface

    private func configureWebView() {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.websiteDataStore = .default()

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        webView.scrollView.backgroundColor = .systemBackground

        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        webView.scrollView.refreshControl = refreshControl

        view.addSubview(webView)
        self.webView = webView
        self.webViewConfiguration = configuration
    }

    private func configureProgressView() {
        progressView.translatesAutoresizingMaskIntoConstraints = false
        progressView.progressTintColor = .systemRed
        progressView.trackTintColor = .clear
        progressView.isHidden = true
        view.addSubview(progressView)
    }

    private func configureToolbar() {
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toolbar)

        backButton = UIBarButtonItem(
            image: UIImage(systemName: "chevron.backward"),
            style: .plain,
            target: self,
            action: #selector(goBack)
        )
        forwardButton = UIBarButtonItem(
            image: UIImage(systemName: "chevron.forward"),
            style: .plain,
            target: self,
            action: #selector(goForward)
        )
        let homeButton = UIBarButtonItem(
            image: UIImage(systemName: "house"),
            style: .plain,
            target: self,
            action: #selector(goHome)
        )
        let searchButton = UIBarButtonItem(
            image: UIImage(systemName: "magnifyingglass"),
            style: .plain,
            target: self,
            action: #selector(presentSearch)
        )
        shareButton = UIBarButtonItem(
            image: UIImage(systemName: "square.and.arrow.up"),
            style: .plain,
            target: self,
            action: #selector(shareCurrentPage)
        )
        let settingsButton = UIBarButtonItem(
            image: UIImage(systemName: "gearshape"),
            style: .plain,
            target: self,
            action: #selector(presentSettings)
        )

        backButton.accessibilityLabel = "Назад"
        forwardButton.accessibilityLabel = "Вперёд"
        homeButton.accessibilityLabel = "На главную"
        searchButton.accessibilityLabel = "Поиск"
        shareButton.accessibilityLabel = "Поделиться"
        settingsButton.accessibilityLabel = "Настройки"

        toolbar.items = [
            backButton,
            forwardButton,
            makeFlexibleSpace(),
            homeButton,
            searchButton,
            makeFlexibleSpace(),
            shareButton,
            settingsButton
        ]
    }

    private func makeFlexibleSpace() -> UIBarButtonItem {
        return UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
    }

    private func layoutInterface() {
        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.bottomAnchor.constraint(equalTo: toolbar.topAnchor),

            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            progressView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progressView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            progressView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            progressView.heightAnchor.constraint(equalToConstant: 2.0)
        ])
    }

    private func observeWebView() {
        progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
            self?.updateProgress(webView.estimatedProgress)
        }
        canGoBackObservation = webView.observe(\.canGoBack, options: [.new]) { [weak self] _, _ in
            self?.updateNavigationButtons()
        }
        canGoForwardObservation = webView.observe(\.canGoForward, options: [.new]) { [weak self] _, _ in
            self?.updateNavigationButtons()
        }
    }

    private func updateProgress(_ value: Double) {
        progressView.progress = Float(value)
        progressView.isHidden = !(value > 0.0 && value < 1.0)
    }

    private func updateNavigationButtons() {
        guard let webView = webView else { return }
        backButton.isEnabled = webView.canGoBack
        forwardButton.isEnabled = webView.canGoForward
    }

    // MARK: - Settings / scripts

    private func applySettings() {
        applyUserScripts()
        applyUserAgent()
        webView.reload()
    }

    private func applyUserScripts() {
        guard let configuration = webViewConfiguration else { return }
        let contentController = configuration.userContentController
        contentController.removeAllUserScripts()

        contentController.addUserScript(
            WKUserScript(
                source: WebScripts.consentDismiss,
                injectionTime: .atDocumentEnd,
                forMainFrameOnly: true
            )
        )
        if settings.backgroundPlayback {
            contentController.addUserScript(
                WKUserScript(
                    source: WebScripts.keepAlive,
                    injectionTime: .atDocumentStart,
                    forMainFrameOnly: true
                )
            )
        }
        if settings.skipAds {
            contentController.addUserScript(
                WKUserScript(
                    source: WebScripts.adBlock,
                    injectionTime: .atDocumentEnd,
                    forMainFrameOnly: true
                )
            )
        }
    }

    private func applyUserAgent() {
        webView.customUserAgent = settings.desktopMode ? Constants.desktopUserAgent : nil
    }

    // MARK: - Navigation

    private func loadHome() {
        load(url: BrowserViewController.homeURL)
    }

    private func load(url: URL) {
        webView.load(URLRequest(url: url))
    }

    @objc private func goBack() {
        guard webView.canGoBack else { return }
        webView.goBack()
    }

    @objc private func goForward() {
        guard webView.canGoForward else { return }
        webView.goForward()
    }

    @objc private func goHome() {
        loadHome()
    }

    @objc private func handleRefresh() {
        webView.reload()
    }

    // MARK: - Actions

    @objc private func presentSearch() {
        let alert = UIAlertController(title: "Поиск на YouTube", message: nil, preferredStyle: .alert)
        alert.addTextField { textField in
            textField.placeholder = "Что найти?"
            textField.autocapitalizationType = .none
            textField.autocorrectionType = .no
            textField.returnKeyType = .search
        }
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alert.addAction(UIAlertAction(title: "Найти", style: .default) { [weak self, weak alert] _ in
            guard let self = self,
                  let entered = alert?.textFields?.first?.text else { return }
            let text = entered.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return }
            let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            if let url = URL(string: Constants.searchURLString + encoded) {
                self.load(url: url)
            }
        })
        present(alert, animated: true)
    }

    @objc private func shareCurrentPage() {
        let url = webView.url ?? BrowserViewController.homeURL
        let activityController = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let popover = activityController.popoverPresentationController {
            popover.barButtonItem = shareButton
        }
        present(activityController, animated: true)
    }

    @objc private func presentSettings() {
        let controller = SettingsViewController()
        controller.onSettingsChanged = { [weak self] in
            DispatchQueue.main.async {
                self?.applySettings()
            }
        }
        let navigationController = UINavigationController(rootViewController: controller)
        present(navigationController, animated: true)
    }
}

// MARK: - WKNavigationDelegate

extension BrowserViewController: WKNavigationDelegate {

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        let scheme = (url.scheme ?? "").lowercased()

        if !["http", "https", "about", "data", "blob", "javascript"].contains(scheme) {
            decisionHandler(.cancel)
            if scheme == "youtube" || scheme == "vnd.youtube" {
                if let target = BrowserViewController.webURL(fromYouTubeURL: url) {
                    load(url: target)
                } else {
                    loadHome()
                }
            } else {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
            return
        }

        // window.open() / target="_blank" links arrive without a target frame.
        if navigationAction.targetFrame == nil {
            decisionHandler(.cancel)
            load(url: url)
            return
        }

        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        updateProgress(0.05)
        updateNavigationButtons()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        updateProgress(1.0)
        updateNavigationButtons()
        webView.scrollView.refreshControl?.endRefreshing()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        finishLoading(with: error)
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        finishLoading(with: error)
    }

    private func finishLoading(with error: Error) {
        progressView.isHidden = true
        webView.scrollView.refreshControl?.endRefreshing()
        updateNavigationButtons()

        let nsError = error as NSError
        if nsError.code == NSURLErrorCancelled {
            return
        }
        showErrorAlert(error)
    }

    private func showErrorAlert(_ error: Error) {
        // Delegate callbacks can fire in the middle of a transition; present on
        // the next run loop and only when the view is actually on screen.
        DispatchQueue.main.async { [weak self] in
            guard let self = self,
                  self.view.window != nil,
                  self.presentedViewController == nil else { return }
            let alert = UIAlertController(
                title: "Не удалось загрузить страницу",
                message: error.localizedDescription,
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "Повторить", style: .default) { [weak self] _ in
                self?.webView.reload()
            })
            alert.addAction(UIAlertAction(title: "Открыть в Safari", style: .default) { [weak self] _ in
                guard let self = self, let url = self.webView.url else { return }
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            })
            alert.addAction(UIAlertAction(title: "Закрыть", style: .cancel))
            self.present(alert, animated: true)
        }
    }

    /// Maps `youtube://` / `vnd.youtube:` links back to regular https URLs so
    /// that taps on "open in the app" buttons stay inside this app.
    private static func webURL(fromYouTubeURL url: URL) -> URL? {
        let absolute = url.absoluteString

        if let range = absolute.range(of: "vnd.youtube:") {
            let identifier = String(absolute[range.upperBound...])
            let validCharacters = CharacterSet(
                charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-"
            )
            if !identifier.isEmpty,
               identifier.rangeOfCharacter(from: validCharacters.inverted) == nil {
                return URL(string: "https://m.youtube.com/watch?v=\(identifier)")
            }
        }

        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let identifier = components.queryItems?.first(where: { $0.name == "v" })?.value,
           identifier.count == 11 {
            return URL(string: "https://m.youtube.com/watch?v=\(identifier)")
        }

        return nil
    }
}

// MARK: - WKUIDelegate

extension BrowserViewController: WKUIDelegate {

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = navigationAction.request.url {
            load(url: url)
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        guard presentedViewController == nil else {
            completionHandler()
            return
        }
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        guard presentedViewController == nil else {
            completionHandler(false)
            return
        }
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        present(alert, animated: true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        guard presentedViewController == nil else {
            completionHandler(nil)
            return
        }
        let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        alert.addTextField { textField in
            textField.text = defaultText
        }
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak alert] _ in
            completionHandler(alert?.textFields?.first?.text)
        })
        present(alert, animated: true)
    }
}
