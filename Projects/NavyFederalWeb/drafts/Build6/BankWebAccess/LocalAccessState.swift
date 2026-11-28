import Foundation

// Local privacy gate only. Never a bank authentication mechanism.
struct LocalAccessState {
    private(set) var enabled: Bool
    private(set) var locked: Bool
    private(set) var active = false
    private(set) var autoPrompt: Bool
    private(set) var request: Int?
    private var serial = 0
    init(enabled: Bool) {
        self.enabled = enabled
        locked = enabled
        autoPrompt = enabled
    }
    mutating func becomeActive() { active = true }
    mutating func resignActive() { active = false }
    mutating func enterBackground() {
        active = false
        request = nil
        locked = enabled
        autoPrompt = enabled
    }
    mutating func beginAuthentication() -> Int? {
        guard active, request == nil else { return nil }
        serial += 1
        request = serial
        autoPrompt = false
        return serial
    }
    mutating func finishAuthentication(_ token: Int, success: Bool) -> Bool {
        guard request == token else { return false }
        request = nil
        if success { locked = false }
        return success
    }
    mutating func updatePreference(_ value: Bool) {
        enabled = value
        locked = false
        autoPrompt = false
        request = nil
    }
    var mayUseWebsite: Bool { active && !locked }
}

enum LockPreference {
    static let key = "BankWebAccess.localDeviceLock.v1"
    static func read(_ defaults: UserDefaults) -> Bool {
        defaults.object(forKey: key) as? Bool ?? false
    }
    @discardableResult static func write(_ value: Bool, to defaults: UserDefaults) -> Bool {
        defaults.set(value, forKey: key)
        return read(defaults) == value
    }
}
