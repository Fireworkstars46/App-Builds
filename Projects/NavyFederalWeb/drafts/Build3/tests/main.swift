var state = LaunchState()
var passes = 0
func check(_ name: String, _ actual: Bool, _ expected: Bool) {
    guard actual == expected else { fatalError("FAIL: \(name); expected \(expected), got \(actual)") }
    print("PASS: \(name)")
    passes += 1
}
check("initial unavailable presenter defers launch", state.shouldOpenOnAppearance(canPresent: false), false)
check("first visible appearance opens immediately", state.shouldOpenOnAppearance(canPresent: true), true)
check("appearance after closing does not force reopen", state.shouldOpenOnAppearance(canPresent: true), false)
check("duplicate appearances do not open another browser", state.shouldOpenOnAppearance(canPresent: false), false)
var fresh = LaunchState()
check("new cold launch opens immediately", fresh.shouldOpenOnAppearance(canPresent: true), true)
print("Version 1.0 Build 3: \(passes) PASS, 0 FAIL (production launch state, host execution)")
