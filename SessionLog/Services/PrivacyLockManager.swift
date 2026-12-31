import Foundation
import LocalAuthentication
import Observation

/// Manages optional on-device Face ID / passcode locking state.
@Observable
final class PrivacyLockManager {
    private static let enabledKey = "sessionlog.privacyLockEnabled"

    private let defaults: UserDefaults
    private let authenticator: (String) async -> Result<Bool, Error>

    var isLockEnabled: Bool {
        didSet {
            defaults.set(isLockEnabled, forKey: Self.enabledKey)
            if !isLockEnabled {
                isUnlocked = true
                lastErrorMessage = nil
            }
        }
    }

    var isUnlocked: Bool
    var lastErrorMessage: String?

    init(
        defaults: UserDefaults = .standard,
        authenticator: @escaping (String) async -> Result<Bool, Error> = PrivacyLockManager.defaultAuthenticate
    ) {
        self.defaults = defaults
        self.authenticator = authenticator
        let storedEnabled = defaults.bool(forKey: Self.enabledKey)
        self.isLockEnabled = storedEnabled
        self.isUnlocked = !storedEnabled
    }

    var shouldShowLockScreen: Bool {
        isLockEnabled && !isUnlocked
    }

    func lockIfEnabled() {
        if isLockEnabled {
            isUnlocked = false
            lastErrorMessage = nil
        }
    }

    @MainActor
    func unlock() async {
        guard isLockEnabled else {
            isUnlocked = true
            return
        }

        let result = await authenticator("Unlock SessionLog to view your private journal.")
        switch result {
        case .success(let authenticated):
            isUnlocked = authenticated
            lastErrorMessage = authenticated ? nil : "Authentication was not completed."
        case .failure(let error):
            isUnlocked = false
            lastErrorMessage = error.localizedDescription
        }
    }

    static func defaultAuthenticate(reason: String) async -> Result<Bool, Error> {
        let context = LAContext()
        var policyError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &policyError) else {
            return .failure(policyError ?? NSError(
                domain: "SessionLog.Auth",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "Device authentication is unavailable."]
            ))
        }

        do {
            let success = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
            return .success(success)
        } catch {
            return .failure(error)
        }
    }
}
