import SwiftUI
import UIKit
import WebKit
import LocalAuthentication

struct ContentView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> BankBrowser { BankBrowser() }
    func updateUIViewController(_ controller: BankBrowser, context: Context) {}
}

final class BankBrowser: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private let identity = UILabel()
    private let status = UILabel()
    private let retry = UIButton(type: .system)
    private let safari = UIButton(type: .system)
    private let recovery = UIStackView()
    private var browser: WKWebView!
    private var opened = false
    private let options = UIButton(type: .system)
    private let refreshControl = UIRefreshControl()
    private let lockView = UIView()
    private let lockMessage = UILabel()
    private let unlockButton = UIButton(type: .system)
    private let privacyCover = UIView()
    private var authContext: LAContext?
    private var local = LocalAccessState(enabled: LockPreference.read(.standard))
    private var exportGeneration = 0
    private var exporting = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        // WebKit alone manages website data; no credential access or interception.
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        browser = WKWebView(frame: .zero, configuration: configuration)
        browser.navigationDelegate = self
        browser.uiDelegate = self
        browser.allowsBackForwardNavigationGestures = true

        identity.font = .preferredFont(forTextStyle: .caption2)
        identity.adjustsFontForContentSizeCategory = true
        identity.textColor = .label
        identity.numberOfLines = 0
        identity.textAlignment = .center
        identity.text = "Unofficial web access • Loading navyfederal.org"
        safari.setTitle("Open in Safari", for: .normal)
        safari.titleLabel?.font = .preferredFont(forTextStyle: .body)
        safari.accessibilityLabel = "Open official Navy Federal website in Safari"
        safari.addTarget(self, action: #selector(openInSafari), for: .touchUpInside)
        options.setTitle("⋯", for: .normal)
        options.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        options.accessibilityLabel = "Unofficial web access options"
        options.addTarget(self, action: #selector(showOptions), for: .touchUpInside)
        options.setContentHuggingPriority(.required, for: .horizontal)
        let strip = UIStackView(arrangedSubviews: [identity, options])
        strip.axis = .horizontal
        strip.alignment = .center
        strip.spacing = 8
        strip.isLayoutMarginsRelativeArrangement = true
        strip.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8)
        strip.backgroundColor = .secondarySystemBackground

        status.textAlignment = .center
        status.numberOfLines = 0
        status.font = .preferredFont(forTextStyle: .body)
        retry.setTitle("Retry website", for: .normal)
        retry.addTarget(self, action: #selector(retryWebsite), for: .touchUpInside)
        recovery.axis = .vertical
        recovery.alignment = .fill
        recovery.spacing = 14
        recovery.addArrangedSubview(status)
        recovery.addArrangedSubview(retry)
        recovery.addArrangedSubview(safari)
        recovery.backgroundColor = .systemBackground
        recovery.isHidden = true

        for child: UIView in [strip, browser!, recovery] {
            child.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(child)
        }
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            strip.topAnchor.constraint(equalTo: safe.topAnchor),
            strip.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            strip.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            browser.topAnchor.constraint(equalTo: strip.bottomAnchor),
            browser.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            browser.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            browser.bottomAnchor.constraint(equalTo: safe.bottomAnchor),
            recovery.centerXAnchor.constraint(equalTo: browser.centerXAnchor),
            recovery.centerYAnchor.constraint(equalTo: browser.centerYAnchor),
            recovery.widthAnchor.constraint(equalTo: browser.widthAnchor, multiplier: 0.9)
        ])
        configurePrivacy()
        refreshControl.addTarget(self, action: #selector(pullToRefresh), for: .valueChanged)
        browser.scrollView.refreshControl = refreshControl
        updateLockView()
        if !local.locked { openOnce() }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if UIApplication.shared.applicationState == .active { becameActive() }
    }

    private func configurePrivacy() {
        lockView.backgroundColor = .systemBackground
        lockView.translatesAutoresizingMaskIntoConstraints = false
        lockView.accessibilityViewIsModal = true
        lockMessage.font = .preferredFont(forTextStyle: .body)
        lockMessage.adjustsFontForContentSizeCategory = true
        lockMessage.numberOfLines = 0
        lockMessage.textAlignment = .center
        lockMessage.text = "Unofficial web access is locked. This unlocks only this app, not your bank account."
        unlockButton.setTitle("Unlock this app", for: .normal)
        unlockButton.addTarget(self, action: #selector(unlockNow), for: .touchUpInside)
        let stack = UIStackView(arrangedSubviews: [lockMessage, unlockButton])
        stack.axis = .vertical
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        lockView.addSubview(stack)
        view.addSubview(lockView)
        NSLayoutConstraint.activate([
            lockView.topAnchor.constraint(equalTo: view.topAnchor),
            lockView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            lockView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            lockView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.centerXAnchor.constraint(equalTo: lockView.safeAreaLayoutGuide.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: lockView.safeAreaLayoutGuide.centerYAnchor),
            stack.widthAnchor.constraint(equalTo: lockView.safeAreaLayoutGuide.widthAnchor, multiplier: 0.85)
        ])
        privacyCover.backgroundColor = .systemBackground
        privacyCover.isAccessibilityElement = true
        privacyCover.accessibilityLabel = "Private website content hidden"
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(resignedActive), name: UIApplication.willResignActiveNotification, object: nil)
        center.addObserver(self, selector: #selector(enteredBackground), name: UIApplication.didEnterBackgroundNotification, object: nil)
        center.addObserver(self, selector: #selector(becameActive), name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    private func updateLockView() {
        lockView.isHidden = !local.locked
        browser.accessibilityElementsHidden = local.locked
        if local.locked { view.bringSubviewToFront(lockView) }
        unlockButton.isEnabled = local.request == nil
    }

    @objc private func resignedActive() {
        local.resignActive()
        if let window = view.window {
            privacyCover.frame = window.bounds
            privacyCover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            window.addSubview(privacyCover)
        }
    }

    @objc private func enteredBackground() {
        local.enterBackground()
        authContext?.invalidate()
        authContext = nil
        exportGeneration += 1
        exporting = false
        if presentedViewController != nil { dismiss(animated: false) }
        UIPrintInteractionController.shared.dismiss(animated: false)
        updateLockView()
    }

    @objc private func becameActive() {
        local.becomeActive()
        updateLockView()
        privacyCover.removeFromSuperview()
        if local.locked && local.autoPrompt && view.window != nil { authenticate(enabling: false) }
        else if !local.locked { openOnce() }
    }

    @objc private func unlockNow() { authenticate(enabling: false) }

    private func authenticate(enabling: Bool) {
        guard view.window != nil, (enabling ? !local.locked && !local.enabled : local.locked),
              let token = local.beginAuthentication() else { return }
        let context = LAContext()
        context.localizedCancelTitle = "Cancel"
        authContext = context
        updateLockView()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            authContext = nil
            _ = local.finishAuthentication(token, success: false)
            updateLockView()
            if local.locked {
                lockMessage.text = "Unofficial web access is locked. Set a device passcode in iOS Settings, then try again."
            } else {
                notify("Set a device passcode or enroll Touch ID / Face ID before enabling the local app lock.")
            }
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthentication,
                               localizedReason: enabling ? "Enable the unofficial web access app's local lock." : "Unlock unofficial web access. This does not sign in to your bank.") { [weak self, weak context] success, _ in
            DispatchQueue.main.async {
                guard let self, let context, self.authContext === context else { return }
                self.authContext = nil
                let accepted = self.local.finishAuthentication(token, success: success)
                if accepted && enabling {
                    if LockPreference.write(true, to: .standard) { self.local.updatePreference(true) }
                    else { self.notify("Could not save the app lock preference.") }
                }
                self.updateLockView()
                if accepted && !self.local.locked {
                    self.lockMessage.text = "Unofficial web access is locked. This unlocks only this app, not your bank account."
                    if self.local.active { self.openOnce() }
                } else if self.local.locked {
                    self.lockMessage.text = "App remains locked. Try again with Touch ID, Face ID or your device passcode."
                }
            }
        }
    }

    @objc private func showOptions() {
        guard local.mayUseWebsite, presentedViewController == nil else { return }
        let menu = UIAlertController(title: "Unofficial web access", message: "Version 1.0 • Build 6", preferredStyle: .actionSheet)
        menu.addAction(UIAlertAction(title: local.enabled ? "Turn off local app lock" : "Enable Touch ID / Face ID app lock", style: .default) { [weak self] _ in
            guard let self, self.local.mayUseWebsite else { return }
            if self.local.enabled {
                if LockPreference.write(false, to: .standard) { self.local.updatePreference(false); self.updateLockView() }
                else { self.notify("Could not save the app lock preference.") }
            } else { DispatchQueue.main.async { self.authenticate(enabling: true) } }
        })
        menu.addAction(UIAlertAction(title: "Refresh page", style: .default) { [weak self] _ in self?.pullToRefresh() })
        menu.addAction(UIAlertAction(title: "Share current page as PDF", style: .default) { [weak self] _ in
            DispatchQueue.main.async { self?.confirmDocument(printing: false) }
        })
        menu.addAction(UIAlertAction(title: "Print current page", style: .default) { [weak self] _ in
            DispatchQueue.main.async { self?.confirmDocument(printing: true) }
        })
        menu.addAction(UIAlertAction(title: "Open official site in Safari", style: .default) { [weak self] _ in self?.openInSafari() })
        menu.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        menu.popoverPresentationController?.sourceView = options
        menu.popoverPresentationController?.sourceRect = options.bounds
        present(menu, animated: true)
    }

    @objc private func pullToRefresh() {
        guard local.mayUseWebsite, !browser.isLoading else { refreshControl.endRefreshing(); return }
        retryWebsite()
    }

    private func notify(_ message: String) {
        guard local.mayUseWebsite, presentedViewController == nil else { return }
        let alert = UIAlertController(title: "Unofficial web access", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func confirmDocument(printing: Bool) {
        guard local.mayUseWebsite, BankWebsite.isAllowed(browser.url), !browser.isLoading,
              recovery.isHidden, !exporting else { return }
        let alert = UIAlertController(title: printing ? "Print this page?" : "Share this page as PDF?",
            message: "Only continue if this page is appropriate to export. It may contain private account information. This is a copy of the displayed page, not an original bank statement.",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Continue", style: .default) { [weak self] _ in
            DispatchQueue.main.async { self?.exportPage(printing: printing) }
        })
        present(alert, animated: true)
    }

    private func exportPage(printing: Bool) {
        guard local.mayUseWebsite, BankWebsite.isAllowed(browser.url), recovery.isHidden,
              !browser.isLoading, !exporting, presentedViewController == nil else { return }
        exporting = true
        exportGeneration += 1
        let token = exportGeneration
        browser.createPDF(configuration: WKPDFConfiguration()) { [weak self] result in
            DispatchQueue.main.async {
                guard let self, self.exportGeneration == token else { return }
                self.exporting = false
                guard self.local.mayUseWebsite, self.presentedViewController == nil else { return }
                guard case .success(let data) = result, !data.isEmpty else {
                    self.notify("Could not create a PDF of this page. Use the bank website or Safari for original statements.")
                    return
                }
                if printing {
                    let controller = UIPrintInteractionController.shared
                    let info = UIPrintInfo(dictionary: nil)
                    info.jobName = "Website page"
                    controller.printInfo = info
                    controller.printingItem = data
                    controller.present(animated: true) { controller, _, _ in controller.printingItem = nil }
                } else {
                    // User-confirmed local PDF only; no app-managed file or automatic upload.
                    let share = UIActivityViewController(activityItems: [data], applicationActivities: nil)
                    share.popoverPresentationController?.sourceView = self.options
                    share.popoverPresentationController?.sourceRect = self.options.bounds
                    self.present(share, animated: true)
                }
            }
        }
    }

    private func openOnce() {
        guard !opened else { return }
        opened = true
        browser.load(URLRequest(url: BankWebsite.home))
    }
    @objc private func openInSafari() {
        guard local.mayUseWebsite else { return }
        UIApplication.shared.open(BankWebsite.home)
    }
    @objc private func retryWebsite() {
        guard local.mayUseWebsite else { refreshControl.endRefreshing(); return }
        recovery.isHidden = true
        if BankWebsite.isAllowed(browser.url) { browser.reload() }
        else { browser.load(URLRequest(url: BankWebsite.home)) }
    }
    private func failure(_ message: String) {
        refreshControl.endRefreshing()
        status.text = message
        recovery.isHidden = false
    }
    // No foreground reload, no session keepalive, and default system TLS validation.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let url = action.request.url
        if BankWebsite.isAllowed(url) {
            if action.targetFrame == nil {
                decisionHandler(.cancel)
                if action.navigationType == .linkActivated, action.request.httpMethod == "GET" {
                    webView.load(action.request)
                } else { failure("This page needs a separate browser window. Use Open in Safari below.") }
            } else { decisionHandler(.allow) }
            return
        }
        if action.targetFrame?.isMainFrame == false, url?.absoluteString == "about:blank" {
            decisionHandler(.allow)
            return
        }
        decisionHandler(.cancel)
        if action.navigationType == .linkActivated, BankWebsite.isExternalHTTPS(url),
           action.request.httpMethod == "GET", let url {
            UIApplication.shared.open(url)
        } else if action.targetFrame?.isMainFrame != false {
            failure("An outside website was blocked. Use Safari if a banking feature requires it.")
        }
    }
    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if BankWebsite.isAllowed(response.response.url) { decisionHandler(.allow) }
        else {
            decisionHandler(.cancel)
            if response.isForMainFrame { failure("An outside website was blocked. Use Open in Safari below.") }
        }
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        identity.text = "Unofficial web access • Loading"
        recovery.isHidden = true
    }
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        if BankWebsite.isAllowed(webView.url), let host = webView.url?.host {
            identity.text = "Unofficial • " + host
        } else {
            webView.stopLoading()
            identity.text = "Unofficial web access • Unverified page"
            failure("Website could not be verified. Use Open in Safari below.")
        }
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        refreshControl.endRefreshing()
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        refreshControl.endRefreshing()
        guard (error as NSError).code != NSURLErrorCancelled else { return }
        identity.text = "Unofficial web access • Connection failed"
        failure("Unable to load website. Retry or use Open in Safari below.")
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        refreshControl.endRefreshing()
        guard (error as NSError).code != NSURLErrorCancelled else { return }
        failure("Website did not finish loading. Retry or use Open in Safari below.")
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        identity.text = "Unofficial web access • Page closed"
        failure("The website process closed. Retry to reconnect.")
    }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        return nil
    }
}
