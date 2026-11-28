import SwiftUI
import UIKit
import WebKit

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
        let strip = UIStackView(arrangedSubviews: [identity])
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
        openOnce()
    }

    private func openOnce() {
        guard !opened else { return }
        opened = true
        browser.load(URLRequest(url: BankWebsite.home))
    }
    @objc private func openInSafari() {
        UIApplication.shared.open(BankWebsite.home)
    }
    @objc private func retryWebsite() {
        recovery.isHidden = true
        if BankWebsite.isAllowed(browser.url) { browser.reload() }
        else { browser.load(URLRequest(url: BankWebsite.home)) }
    }
    private func failure(_ message: String) {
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
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        guard (error as NSError).code != NSURLErrorCancelled else { return }
        identity.text = "Unofficial web access • Connection failed"
        failure("Unable to load website. Retry or use Open in Safari below.")
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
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
