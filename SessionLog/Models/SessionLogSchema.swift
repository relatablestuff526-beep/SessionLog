import Foundation
import SwiftData

/// Versioned schema definition for SessionLog 3.0.
/// All newly introduced fields are optional or defaulted so existing v1.0 and v2.0
/// SwiftData stores migrate cleanly without data loss.
enum SessionLogSchemaV3: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(3, 0, 0) }
    static var models: [any PersistentModel.Type] {
        [SessionEntry.self, TimelineEvent.self]
    }
}

/// Non-destructive migration plan for SessionLog.
enum SessionLogMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SessionLogSchemaV3.self]
    }

    static var stages: [MigrationStage] {
        []
    }
}
