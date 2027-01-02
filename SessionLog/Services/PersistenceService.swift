import Foundation
import Observation
import OSLog
import SwiftData

/// Centralizes SwiftData container initialization, explicit saves, error reporting,
/// and non-destructive storage health diagnostics.
@Observable
final class PersistenceService {
    static let logger = Logger(subsystem: "com.sessionlog.app", category: "Persistence")

    var lastSavedAt: Date?
    var lastErrorMessage: String?
    private(set) var storeURL: URL?

    /// Creates the persistent SwiftData `ModelContainer`, ensuring `Library/Application Support`
    /// exists beforehand and allowing automatic lightweight migration from v1.0/v2.0/v3.0 stores.
    static func makeModelContainer(
        inMemory: Bool = false,
        customURL: URL? = nil
    ) throws -> (container: ModelContainer, storeURL: URL?) {
        let schema = Schema([SessionEntry.self, TimelineEvent.self])

        if inMemory {
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            let container = try ModelContainer(for: schema, configurations: [config])
            return (container, nil)
        }

        let resolvedURL: URL
        if let customURL {
            let parent = customURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
            resolvedURL = customURL
        } else {
            let appSupport = try FileManager.default.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            // Keep default.store so existing v1.0/v2.0/v3.0 user records remain intact.
            resolvedURL = appSupport.appendingPathComponent("default.store")
        }

        let config = ModelConfiguration(schema: schema, url: resolvedURL)
        let container = try ModelContainer(for: schema, configurations: [config])
        logger.info("Opened SwiftData store at \(resolvedURL.path, privacy: .private)")
        return (container, resolvedURL)
    }

    func configure(storeURL: URL?) {
        self.storeURL = storeURL
    }

    /// Explicitly saves pending changes in `context`, logging and recording any error
    /// instead of silently discarding it.
    @discardableResult
    func save(_ context: ModelContext, action: String = "save") -> Bool {
        do {
            try context.save()
            lastSavedAt = Date()
            lastErrorMessage = nil
            return true
        } catch {
            let message = "Failed to \(action): \(error.localizedDescription)"
            Self.logger.error("\(message, privacy: .public)")
            lastErrorMessage = message
            return false
        }
    }

    func saveIfNeeded(_ context: ModelContext, action: String = "background save") {
        guard context.hasChanges else { return }
        save(context, action: action)
    }

    func clearError() {
        lastErrorMessage = nil
    }

    func formattedStoreSize() -> String {
        guard let url = storeURL else { return "In-memory" }
        let paths = [
            url.path,
            url.path + "-wal",
            url.path + "-shm"
        ]
        var totalBytes: Int64 = 0
        for path in paths {
            if let attrs = try? FileManager.default.attributesOfItem(atPath: path),
               let size = attrs[.size] as? Int64 {
                totalBytes += size
            }
        }
        guard totalBytes > 0 else { return "Not yet written" }
        return ByteCountFormatter.string(fromByteCount: totalBytes, countStyle: .file)
    }
}
