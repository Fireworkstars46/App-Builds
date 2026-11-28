import SwiftUI
import UIKit
import SafariServices

// Apple's secure browser owns the web content, login and security indicators.
private enum OfficialWebsite {
    static let url = URL(string: "https://www.navyfederal.org/")!
}

struct ContentView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> BrowserHost {
        BrowserHost()
    }
    func updateUIViewController(_ controller: BrowserHost, context: Context) {}
}

final class BrowserHost: UIViewController, SFSafariViewControllerDelegate {
    private var launchState = LaunchState()
    private let closedView = UIHostingController(rootView: ClosedWebsiteView())

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        closedView.rootView = ClosedWebsiteView(
            reopen: { [weak self] in self?.openWebsite(animated: true) },
            openSafari: { UIApplication.shared.open(OfficialWebsite.url) }
        )
        addChild(closedView)
        let content = closedView.view!
        content.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: view.topAnchor),
            content.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            content.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        closedView.didMove(toParent: self)
        content.isHidden = true
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if launchState.shouldOpenOnAppearance(canPresent: presentedViewController == nil) {
            openWebsite(animated: false)
        } else if presentedViewController == nil {
            closedView.view.isHidden = false
        }
    }

    private func openWebsite(animated: Bool) {
        guard presentedViewController == nil, view.window != nil else { return }
        let config = SFSafariViewController.Configuration()
        config.barCollapsingEnabled = true
        config.entersReaderIfAvailable = false
        let browser = SFSafariViewController(url: OfficialWebsite.url, configuration: config)
        browser.dismissButtonStyle = .done
        browser.delegate = self
        // Present modally as documented by Apple; do not embed or alter browser chrome.
        present(browser, animated: animated) { [weak self] in
            self?.closedView.view.isHidden = false
        }
    }

    func safariViewControllerDidFinish(_ controller: SFSafariViewController) {
        closedView.view.isHidden = false
    }
}

// This recovery view is shown only after the user closes the browser.
// There is no launcher step during a normal cold launch.
private struct ClosedWebsiteView: View {
    var reopen: () -> Void = {}
    var openSafari: () -> Void = {}
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Website closed").font(.title2.bold())
                Text("Unofficial personal-use website access").font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Reopen website", action: reopen)
                    .buttonStyle(.borderedProminent)
                Button("Open in Safari instead", action: openSafari)
                    .buttonStyle(.bordered)
                Text("navyfederal.org").font(.footnote.monospaced())
                Text("Not affiliated with Navy Federal Credit Union. Verify the website address before signing in.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }
}
