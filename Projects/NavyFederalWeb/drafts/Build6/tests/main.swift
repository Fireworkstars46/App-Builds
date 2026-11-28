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
var local = LocalAccessState(enabled: false)
check("optional local lock off initially", !local.enabled && !local.locked)
local.becomeActive()
check("unlocked foreground permits use", local.mayUseWebsite)
local.resignActive()
check("inactive blocks use", !local.mayUseWebsite)
local.enterBackground()
check("disabled lock does not relock", !local.locked)
var locked = LocalAccessState(enabled: true)
check("enabled cold start is locked", locked.locked && locked.autoPrompt)
check("background cannot start authentication", locked.beginAuthentication() == nil)
locked.becomeActive()
let first = locked.beginAuthentication()!
check("one request at a time", locked.beginAuthentication() == nil)
check("automatic prompt consumed", !locked.autoPrompt)
check("failed auth cannot unlock", !locked.finishAuthentication(first, success: false) && locked.locked)
let second = locked.beginAuthentication()!
locked.resignActive()
check("system auth prompt inactive does not cancel pending", locked.request == second)
check("successful local auth unlocks", locked.finishAuthentication(second, success: true) && !locked.locked)
check("privacy inactive despite unlock", !locked.mayUseWebsite)
locked.becomeActive()
check("return after successful auth permits use", locked.mayUseWebsite)
locked.enterBackground()
check("background relocks and arms auto prompt", locked.locked && locked.autoPrompt)
locked.becomeActive()
let third = locked.beginAuthentication()!
locked.enterBackground()
check("stale callback after background cannot unlock", !locked.finishAuthentication(third, success: true) && locked.locked)
locked.becomeActive()
let fourth = locked.beginAuthentication()!
check("fresh request differs", fourth != third)
check("fresh auth unlocks", locked.finishAuthentication(fourth, success: true) && locked.mayUseWebsite)
locked.updatePreference(false)
locked.enterBackground()
check("disabled lock stays disabled", !locked.locked && !locked.autoPrompt)
let suite = "BankWebAccess.test." + UUID().uuidString
let defaults = UserDefaults(suiteName: suite)!
check("missing preference is false", !LockPreference.read(defaults))
check("enable preference writes", LockPreference.write(true, to: defaults))
check("enabled preference reloads", LockPreference.read(UserDefaults(suiteName: suite)!))
check("disable preference writes", LockPreference.write(false, to: defaults))
check("disabled preference reloads", !LockPreference.read(UserDefaults(suiteName: suite)!))
defaults.removePersistentDomain(forName: suite)
print("Version 1.0 Build 6: \(passes) PASS, 0 FAIL")
