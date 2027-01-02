import Foundation
import SwiftData

/// Documents the current SwiftData schema version.
///
/// Note: `PersistenceService.makeModelContainer` intentionally opens the store using
/// `Schema([SessionEntry.self, TimelineEvent.self])` without a single-version
/// `SchemaMigrationPlan` so that existing unversioned v1.0/v2.0 stores migrate
/// seamlessly via SwiftData automatic lightweight migration without rejecting older hashes.
enum SessionLogSchemaInfo {
    static let currentVersion = Schema.Version(3, 1, 0)
    static let models: [any PersistentModel.Type] = [SessionEntry.self, TimelineEvent.self]
}
