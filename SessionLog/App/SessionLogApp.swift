import SwiftData
import SwiftUI

@main
struct SessionLogApp: App {
    let modelContainer: ModelContainer

    init() {
        do {
            let schema = Schema(versionedSchema: SessionLogSchemaV3.self)
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            self.modelContainer = try ModelContainer(
                for: schema,
                migrationPlan: SessionLogMigrationPlan.self,
                configurations: [configuration]
            )
        } catch {
            // Never silently wipe user data on migration error.
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(modelContainer)
    }
}
