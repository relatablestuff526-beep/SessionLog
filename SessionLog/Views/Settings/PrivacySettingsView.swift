import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct PrivacySettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    @Query private var timelineEvents: [TimelineEvent]
    @Query(sort: \BackupMetadata.createdAt, order: .reverse) private var backups: [BackupMetadata]

    @Bindable var lockManager: PrivacyLockManager
    @Bindable var settings: AppSettingsStore
    var liveSession: LiveSessionManager?
    var persistence: PersistenceService = PersistenceService()

    @State private var exportURL: URL?
    @State private var showShareSheet = false
    @State private var showImportPicker = false
    @State private var showEncryptedExportSheet = false
    @State private var showEncryptedImportSheet = false
    @State private var encryptedPassphrase = ""
    @State private var pendingEncryptedData: Data?
    @State private var statusMessage: String?
    @State private var errorMessage: String?
    @State private var showDeleteAllConfirmation = false

    init(
        lockManager: PrivacyLockManager,
        settings: AppSettingsStore = AppSettingsStore(),
        liveSession: LiveSessionManager? = nil,
        persistence: PersistenceService = PersistenceService()
    ) {
        self.lockManager = lockManager
        self.settings = settings
        self.liveSession = liveSession
        self.persistence = persistence
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Local-Only Privacy Vault", systemImage: "lock.fill")
                        .font(.headline)
                        .foregroundStyle(settings.accentColor)
                    Text("All records remain on this device in SwiftData. Zero advertising SDKs, zero third-party tracking, zero external data transmission, and zero sensitive details in logs.")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("Note: SwiftData stores are not automatically application-level encrypted. Use Encrypted Backup (.slbackup) for AES-256-GCM passphrase-protected exports.")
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
                    Text("\(entries.count)").monospacedDigit().foregroundStyle(AppTheme.textSecondary)
                }
                HStack {
                    Text("Timeline Events")
                    Spacer()
                    Text("\(timelineEvents.count)").monospacedDigit().foregroundStyle(AppTheme.textSecondary)
                }
                HStack {
                    Text("Local Store Size")
                    Spacer()
                    Text(persistence.formattedStoreSize()).monospacedDigit().foregroundStyle(AppTheme.textSecondary)
                }
                if let savedAt = persistence.lastSavedAt {
                    HStack {
                        Text("Last Verified Save")
                        Spacer()
                        Text(savedAt, style: .time).monospacedDigit().foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }
            .listRowBackground(AppTheme.surface)

            Section("Access & Screen Protection") {
                Toggle(isOn: $lockManager.isLockEnabled) {
                    Label("Face ID / Passcode Lock", systemImage: "faceid")
                }
                .tint(settings.accentColor)

                if lockManager.isLockEnabled {
                    Picker("Auto-Lock", selection: $settings.autoLockTimeout) {
                        ForEach(AutoLockTimeout.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                }

                Toggle(isOn: $settings.hideSensitiveContent) {
                    Label("Hide Content in App Switcher", systemImage: "eye.slash")
                }
                .tint(settings.accentColor)
            }
            .listRowBackground(AppTheme.surface)

            Section("Encrypted Backup & Export") {
                Button {
                    encryptedPassphrase = ""
                    showEncryptedExportSheet = true
                } label: {
                    Label("Export Encrypted Backup (.slbackup)", systemImage: "lock.doc")
                        .foregroundStyle(settings.accentColor)
                }
                .disabled(entries.isEmpty)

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
                    Label("Import Backup (JSON or Encrypted)", systemImage: "square.and.arrow.down")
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

            if !backups.isEmpty {
                Section("Recent Exports") {
                    ForEach(backups.prefix(5)) { meta in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(meta.fileName)
                                    .font(.caption.weight(.medium))
                                Text("\(meta.format) • \(meta.isEncrypted ? "Encrypted" : "Plain") • \(meta.entryCount) items")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            Spacer()
                            Text(meta.createdAt, style: .date)
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textTertiary)
                        }
                    }
                }
                .listRowBackground(AppTheme.surface)
            }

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
        .navigationTitle("Privacy Vault")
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
                ActivityShareSheet(items: [exportURL])
            }
        }
        .sheet(isPresented: $showEncryptedExportSheet) {
            passphraseSheet(
                title: "Encrypt Backup",
                buttonTitle: "Create Encrypted File"
            ) { passphrase in
                performEncryptedExport(passphrase: passphrase)
            }
        }
        .sheet(isPresented: $showEncryptedImportSheet) {
            passphraseSheet(
                title: "Decrypt Backup",
                buttonTitle: "Decrypt & Import"
            ) { passphrase in
                performEncryptedImport(passphrase: passphrase)
            }
        }
        .fileImporter(
            isPresented: $showImportPicker,
            allowedContentTypes: [.json, .data],
            allowsMultipleSelection: false
        ) { result in
            handleImport(result)
        }
    }

    private func passphraseSheet(title: String, buttonTitle: String, onConfirm: @escaping (String) -> Void) -> some View {
        NavigationStack {
            Form {
                Section("Passphrase") {
                    SecureField("Enter passphrase", text: $encryptedPassphrase)
                }
                .listRowBackground(AppTheme.surface)
                Section {
                    Button(buttonTitle) {
                        let pass = encryptedPassphrase
                        encryptedPassphrase = ""
                        showEncryptedExportSheet = false
                        showEncryptedImportSheet = false
                        onConfirm(pass)
                    }
                    .disabled(encryptedPassphrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .listRowBackground(AppTheme.surface)
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        encryptedPassphrase = ""
                        showEncryptedExportSheet = false
                        showEncryptedImportSheet = false
                    }
                }
            }
        }
    }

    private func prepareExport(format: ExportFormat) {
        errorMessage = nil
        statusMessage = nil
        do {
            let url = try ExportService.makeExportFile(from: entries, format: format)
            let meta = BackupMetadata(format: format.rawValue, isEncrypted: false, entryCount: entries.count, fileName: url.lastPathComponent)
            modelContext.insert(meta)
            persistence.save(modelContext, action: "record export metadata")
            exportURL = url
            showShareSheet = true
        } catch {
            errorMessage = "Could not create export file: \(error.localizedDescription)"
        }
    }

    private func performEncryptedExport(passphrase: String) {
        errorMessage = nil
        statusMessage = nil
        do {
            let url = try CryptoBackupService.makeEncryptedFile(from: entries, passphrase: passphrase)
            let meta = BackupMetadata(format: "AES-GCM", isEncrypted: true, entryCount: entries.count, fileName: url.lastPathComponent)
            modelContext.insert(meta)
            persistence.save(modelContext, action: "record encrypted backup")
            exportURL = url
            showShareSheet = true
        } catch {
            errorMessage = error.localizedDescription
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
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                if (try? JSONDecoder().decode(EncryptedBackupEnvelope.self, from: data)) != nil {
                    pendingEncryptedData = data
                    encryptedPassphrase = ""
                    showEncryptedImportSheet = true
                    return
                }
                let summary = try ExportService.importJSON(from: data, into: modelContext)
                persistence.lastSavedAt = Date()
                statusMessage = "Imported \(summary.importedCount) entries (\(summary.skippedDuplicateCount) duplicates skipped)."
            } catch {
                errorMessage = "Could not import backup: \(error.localizedDescription)"
            }
        }
    }

    private func performEncryptedImport(passphrase: String) {
        guard let data = pendingEncryptedData else { return }
        pendingEncryptedData = nil
        do {
            let plaintext = try CryptoBackupService.decrypt(envelopeData: data, passphrase: passphrase)
            let summary = try ExportService.importJSON(from: plaintext, into: modelContext)
            persistence.lastSavedAt = Date()
            statusMessage = "Decrypted & imported \(summary.importedCount) entries (\(summary.skippedDuplicateCount) duplicates skipped)."
        } catch {
            errorMessage = error.localizedDescription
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
