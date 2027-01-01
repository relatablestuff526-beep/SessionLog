import SwiftData
import SwiftUI

struct PrivacySettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    @Bindable var lockManager: PrivacyLockManager

    @State private var exportURL: URL?
    @State private var showShareSheet = false
    @State private var exportError: String?
    @State private var showDeleteAllConfirmation = false
    @State private var deleteStatusMessage: String?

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

            Section("Access Lock") {
                Toggle(isOn: $lockManager.isLockEnabled) {
                    Label("Face ID / Passcode Lock", systemImage: "faceid")
                }
                .tint(AppTheme.accent)
            }
            .listRowBackground(AppTheme.surface)

            Section("Export Records") {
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

                if let exportError {
                    Text(exportError)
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

                if let deleteStatusMessage {
                    Text(deleteStatusMessage)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                }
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
    }

    private func prepareExport(format: ExportFormat) {
        exportError = nil
        do {
            exportURL = try ExportService.makeExportFile(from: entries, format: format)
            showShareSheet = true
        } catch {
            exportError = "Could not create export file: \(error.localizedDescription)"
        }
    }

    private func deleteAllRecords() {
        for entry in entries {
            modelContext.delete(entry)
        }
        try? modelContext.save()
        deleteStatusMessage = "All records have been deleted."
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
