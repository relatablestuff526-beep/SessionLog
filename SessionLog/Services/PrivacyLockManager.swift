import Foundation
import LocalAuthentication
import Observation

/// Manages optional on-device Face ID / passcode locking state and automatic lock timeout.
@Observable
final class PrivacyLockManager {
    private static let enabledKey = "sessionlog.privacyLockEnabled"

    private let defaults: UserDefaults
    private let authenticator: (String) async -> Result<Bool, Error>

    private var backgroundedAt: Date?

    var isLockEnabled: Bool {
        didSet {
            defaults.set(isLockEnabled, forKey: Self.enabledKey)
            if !isLockEnabled {
                isUnlocked = true
                lastErrorMessage = nil
                backgroundedAt = nil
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

    func handleBackgrounded(timeout: AutoLockTimeout, now: Date = Date()) {
        guard isLockEnabled else { return }
        backgroundedAt = now
        if timeout == .immediate {
            isUnlocked = false
            lastErrorMessage = nil
        }
    }

    func handleForegrounded(timeout: AutoLockTimeout, now: Date = Date()) {
        guard isLockEnabled, isUnlocked, let bg = backgroundedAt, let threshold = timeout.seconds else {
            return
        }
        if now.timeIntervalSince(bg) >= threshold {
            isUnlocked = false
            lastErrorMessage = nil
        }
        backgroundedAt = nil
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
            if authenticated { backgroundedAt = nil }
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
