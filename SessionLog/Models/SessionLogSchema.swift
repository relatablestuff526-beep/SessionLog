import Foundation
import SwiftData

/// Documents the current SwiftData schema version (6.0.0) and all persistent models.
///
/// `PersistenceService.makeModelContainer` opens the store with all models directly
/// so existing v1.0, v2.0, v3.0, and v3.1 `default.store` databases migrate seamlessly
/// via SwiftData automatic lightweight migration without losing existing records.
enum SessionLogSchemaInfo {
    static let currentVersion = Schema.Version(6, 0, 0)
    static let models: [any PersistentModel.Type] = [
        SessionEntry.self,
        TimelineEvent.self,
        SymptomEntry.self,
        JournalNote.self,
        CustomTag.self,
        BreakRecord.self,
        WellnessEntry.self,
        SleepEntry.self,
        UserPreference.self,
        BackupMetadata.self
    ]
}
