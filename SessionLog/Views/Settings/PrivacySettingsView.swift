import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct PrivacySettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    @Query private var timelineEvents: [TimelineEvent]
    @Bindable var lockManager: PrivacyLockManager
    var liveSession: LiveSessionManager?
    var persistence: PersistenceService = PersistenceService()

    @State private var exportURL: URL?
    @State private var showShareSheet = false
    @State private var showImportPicker = false
    @State private var statusMessage: String?
    @State private var errorMessage: String?
    @State private var showDeleteAllConfirmation = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Local-Only Storage", systemImage: "lock.fill")
                        .font(.headline)
                        .foregroundStyle(AppTheme.accent)
                    Text("All journal records remain on this device in SwiftData. SessionLog has no advertising, no tracking analytics, no external data transmission, and no automatic cloud uploads.")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("Note: SwiftData stores are not automatically application-level encrypted. Depending on your iOS settings, system-level device backups (such as encrypted iCloud or Finder backups) may include local app data.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textTertiary)
                }
                .padding(.vertical, 4)
            }
            .listRowBackground(AppTheme.surface)

            Section("Storage Health") {
                HStack {
                    Text("Saved Sessions")
                    Spacer()
                    Text("\(entries.count)")
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.textSecondary)
                }
                HStack {
                    Text("Timeline Events")
                    Spacer()
                    Text("\(timelineEvents.count)")
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.textSecondary)
                }
                HStack {
                    Text("Local Store Size")
                    Spacer()
                    Text(persistence.formattedStoreSize())
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.textSecondary)
                }
                if let savedAt = persistence.lastSavedAt {
                    HStack {
                        Text("Last Verified Save")
                        Spacer()
                        Text(savedAt, style: .time)
                            .monospacedDigit()
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }
            .listRowBackground(AppTheme.surface)

            Section("Access Lock") {
                Toggle(isOn: $lockManager.isLockEnabled) {
                    Label("Face ID / Passcode Lock", systemImage: "faceid")
                }
                .tint(AppTheme.accent)
            }
            .listRowBackground(AppTheme.surface)

            Section("Backup & Export") {
                Button {
                    prepareExport(format: .json)
                } label: {
                    Label("Export as JSON", systemImage: "doc.text")
                        .foregroundStyle(AppTheme.textPrimary)
                }
                .disabled(entries.isEmpty)

                Button {
                    prepareExport(format: .csv)
                } label: {
                    Label("Export as CSV", systemImage: "tablecells")
                        .foregroundStyle(AppTheme.textPrimary)
                }
                .disabled(entries.isEmpty)

                Button {
                    showImportPicker = true
                } label: {
                    Label("Import JSON Backup", systemImage: "square.and.arrow.down")
                        .foregroundStyle(AppTheme.secondaryAccent)
                }

                if let statusMessage {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.caution)
                }
            }
            .listRowBackground(AppTheme.surface)

            Section("Data Management") {
                Button(role: .destructive) {
                    showDeleteAllConfirmation = true
                } label: {
                    Label("Delete All Records", systemImage: "trash")
                        .foregroundStyle(AppTheme.destructive)
                }
                .disabled(entries.isEmpty)
            }
            .listRowBackground(AppTheme.surface)
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Privacy Center")
        .navigationBarTitleDisplayMode(.large)
        .confirmationDialog(
            "Delete all journal entries?",
            isPresented: $showDeleteAllConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete All \(entries.count) Entries", role: .destructive) {
                deleteAllRecords()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes all session records and timelines from this device. This action cannot be undone.")
        }
        .sheet(isPresented: $showShareSheet) {
            if let exportURL {
                ShareSheet(items: [exportURL])
            }
        }
        .fileImporter(
            isPresented: $showImportPicker,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            handleImport(result)
        }
    }

    private func prepareExport(format: ExportFormat) {
        errorMessage = nil
        statusMessage = nil
        do {
            exportURL = try ExportService.makeExportFile(from: entries, format: format)
            showShareSheet = true
        } catch {
            errorMessage = "Could not create export file: \(error.localizedDescription)"
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        errorMessage = nil
        statusMessage = nil
        switch result {
        case .failure(let error):
            errorMessage = "Import cancelled: \(error.localizedDescription)"
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let data = try Data(contentsOf: url)
                let summary = try ExportService.importJSON(from: data, into: modelContext)
                persistence.lastSavedAt = Date()
                if summary.skippedDuplicateCount > 0 {
                    statusMessage = "Imported \(summary.importedCount) entries (\(summary.skippedDuplicateCount) duplicates skipped)."
                } else {
                    statusMessage = "Imported \(summary.importedCount) entries."
                }
            } catch {
                errorMessage = "Could not import backup: \(error.localizedDescription)"
            }
        }
    }

    private func deleteAllRecords() {
        errorMessage = nil
        liveSession?.resetAfterDataWipe()
        for entry in entries {
            modelContext.delete(entry)
        }
        if persistence.save(modelContext, action: "delete all records") {
            statusMessage = "All records have been deleted."
        } else {
            errorMessage = persistence.lastErrorMessage
        }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
