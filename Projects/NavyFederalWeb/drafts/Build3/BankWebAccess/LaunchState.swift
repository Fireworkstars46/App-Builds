// Production launch decision; no banking data is used.
struct LaunchState {
    private(set) var didLaunch = false
    mutating func shouldOpenOnAppearance(canPresent: Bool) -> Bool {
        guard canPresent && !didLaunch else { return false }
        didLaunch = true
        return true
    }
}
