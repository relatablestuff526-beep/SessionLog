import SwiftData
import SwiftUI

@main
struct SessionLogApp: App {
    let modelContainer: ModelContainer

    init() {
        do {
            let schema = Schema([SessionEntry.self])
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            self.modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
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
