import Foundation
var passes = 0
func check(_ name: String, _ value: Bool) {
    guard value else { fatalError("FAIL: \(name)") }
    print("PASS: \(name)")
    passes += 1
}
func allowed(_ s: String) -> Bool { BankWebsite.isAllowed(URL(string: s)) }
check("official homepage", BankWebsite.isAllowed(BankWebsite.home))
check("official login subdomain", allowed("https://digitalomni.navyfederal.org/"))
check("official links subdomain", allowed("https://links.navyfederal.org/"))
check("root host", allowed("https://navyfederal.org/"))
check("HTTPS standard port", allowed("https://www.navyfederal.org:443/"))
check("HTTP blocked", !allowed("http://navyfederal.org/"))
check("lookalike suffix blocked", !allowed("https://notnavyfederal.org/"))
check("lookalike prefix blocked", !allowed("https://navyfederal.org.example.com/"))
check("userinfo blocked", !allowed("https://evil@navyfederal.org/"))
check("nonstandard port blocked", !allowed("https://navyfederal.org:8080/"))
check("file blocked", !allowed("file:///tmp/index.html"))
check("external HTTPS recognized", BankWebsite.isExternalHTTPS(URL(string:"https://example.com/")))
check("official host not external", !BankWebsite.isExternalHTTPS(BankWebsite.home))
check("external HTTP not opened", !BankWebsite.isExternalHTTPS(URL(string:"http://example.com/")))
print("Version 1.0 Build 4: \(passes) PASS, 0 FAIL")
