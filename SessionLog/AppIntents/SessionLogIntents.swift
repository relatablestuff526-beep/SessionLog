import AppIntents
import Foundation
import SwiftData

/// Privacy-preserving Shortcuts / App Intents for SessionLog 6.0.
/// Never exposes sensitive journal notes or introduces consumption reminders.
struct LogHydrationIntent: AppIntent {
    static var title: LocalizedStringResource = "Log Hydration Check-In"
    static var description = IntentDescription("Records a quick water intake check-in in SessionLog Wellness Center.")

    @Parameter(title: "Cups of Water", default: 1)
    var cups: Int

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let clamped = max(1, min(16, cups))
        let result = try PersistenceService.makeModelContainer()
        let context = ModelContext(result.container)
        let entry = WellnessEntry(mood: "Check-in", stressLevel: 5, hydrationCups: clamped)
        context.insert(entry)
        try context.save()
        return .result(dialog: "Logged \(clamped) \(clamped == 1 ? "cup" : "cups") of water in SessionLog.")
    }
}

struct OpenSafetyCenterIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Safety Center"
    static var description = IntentDescription("Opens SessionLog's harm-reduction and emergency safety information.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        return .result()
    }
}

struct SessionLogShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogHydrationIntent(),
            phrases: ["Log water in \(.applicationName)", "Hydration check-in in \(.applicationName)"],
            shortTitle: "Log Hydration",
            systemImageName: "drop.fill"
        )
        AppShortcut(
            intent: OpenSafetyCenterIntent(),
            phrases: ["Open Safety Center in \(.applicationName)"],
            shortTitle: "Safety Center",
            systemImageName: "cross.case"
        )
    }
}
