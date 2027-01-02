import SwiftData
import SwiftUI

@main
struct SessionLogApp: App {
    let modelContainer: ModelContainer
    let persistenceService: PersistenceService

    init() {
        let service = PersistenceService()
        self.persistenceService = service
        do {
            let result = try PersistenceService.makeModelContainer()
            self.modelContainer = result.container
            service.configure(storeURL: result.storeURL)
        } catch {
            // Never silently delete user data on store initialization errors.
            PersistenceService.logger.fault("Persistent store failed to open: \(error.localizedDescription, privacy: .public)")
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(persistence: persistenceService)
        }
        .modelContainer(modelContainer)
    }
}
