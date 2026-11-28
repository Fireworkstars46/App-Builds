import Foundation

enum BankWebsite {
    static let home = URL(string: "https://www.navyfederal.org/")!
    static func isAllowed(_ url: URL?) -> Bool {
        guard let url, let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme?.lowercased() == "https", parts.user == nil, parts.password == nil,
              parts.port == nil || parts.port == 443,
              let host = parts.host?.lowercased() else { return false }
        return host == "navyfederal.org" || host.hasSuffix(".navyfederal.org")
    }
    static func isExternalHTTPS(_ url: URL?) -> Bool {
        guard let url, let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme?.lowercased() == "https", parts.user == nil, parts.password == nil,
              let host = parts.host, !host.isEmpty else { return false }
        return !isAllowed(url)
    }
}
