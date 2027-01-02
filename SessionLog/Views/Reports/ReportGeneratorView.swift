import SwiftData
import SwiftUI

struct ReportGeneratorView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var sessions: [SessionEntry]
    @Query(sort: \JournalNote.timestamp, order: .reverse) private var notes: [JournalNote]
    @Query(sort: \SymptomEntry.timestamp, order: .reverse) private var symptoms: [SymptomEntry]
    @Query(sort: \BreakRecord.startDate, order: .reverse) private var breaks: [BreakRecord]
    @Query(sort: \WellnessEntry.timestamp, order: .reverse) private var wellness: [WellnessEntry]
    @Query(sort: \SleepEntry.date, order: .reverse) private var sleep: [SleepEntry]
    var persistence: PersistenceService = PersistenceService()

    @State private var selectedKind: ReportKind = .sessions
    @State private var selectedFormat: ReportOutputFormat = .pdf
    @State private var showPrivacyWarning = false
    @State private var exportURL: URL?
    @State private var showShare = false
    @State private var errorMessage: String?

    private var previewPayload: ReportPayload? {
        try? ReportGeneratorService.buildPayload(
            kind: selectedKind,
            sessions: sessions,
            notes: notes,
            symptoms: symptoms,
            breaks: breaks,
            wellness: wellness,
            sleep: sleep
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Report Type")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        Picker("Report Type", selection: $selectedKind) {
                            ForEach(ReportKind.allCases) { kind in
                                Text(kind.rawValue).tag(kind)
                            }
                        }
                        .pickerStyle(.menu)

                        Picker("Format", selection: $selectedFormat) {
                            ForEach(ReportOutputFormat.allCases) { format in
                                Text(format.rawValue).tag(format)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }

                if let payload = previewPayload {
                    CardView {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("PREVIEW")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(AppTheme.textTertiary)
                            Text(payload.title)
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(payload.subtitle)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                            Divider().overlay(AppTheme.separator)
                            ForEach(Array(payload.lines.prefix(12).enumerated()), id: \.offset) { _, line in
                                Text(line)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            if payload.lines.count > 12 {
                                Text("… and \(payload.lines.count - 12) more lines")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textTertiary)
                            }
                        }
                    }
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.caution)
                }

                Button {
                    showPrivacyWarning = true
                } label: {
                    Label("Export \(selectedFormat.rawValue) Report", systemImage: "square.and.arrow.up")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                        .foregroundStyle(Color.white)
                }
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Report Generator")
        .confirmationDialog(
            "Privacy Notice Before Sharing",
            isPresented: $showPrivacyWarning,
            titleVisibility: .visible
        ) {
            Button("Continue & Export \(selectedFormat.rawValue)") {
                generateAndShare()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Exported reports contain unencrypted personal journal records. Only share them with trusted destinations.")
        }
        .sheet(isPresented: $showShare) {
            if let exportURL {
                ActivityShareSheet(items: [exportURL])
            }
        }
    }

    private func generateAndShare() {
        errorMessage = nil
        do {
            let payload = try ReportGeneratorService.buildPayload(
                kind: selectedKind,
                sessions: sessions,
                notes: notes,
                symptoms: symptoms,
                breaks: breaks,
                wellness: wellness,
                sleep: sleep
            )
            let url = try ReportGeneratorService.exportFile(payload: payload, format: selectedFormat)
            let meta = BackupMetadata(
                format: selectedFormat.rawValue,
                isEncrypted: false,
                entryCount: payload.lines.count,
                fileName: url.lastPathComponent
            )
            modelContext.insert(meta)
            persistence.save(modelContext, action: "log report export")
            exportURL = url
            showShare = true
        } catch {
            errorMessage = "Could not generate report: \(error.localizedDescription)"
        }
    }
}
