import SwiftData
import SwiftUI

struct BreakTrackerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BreakRecord.startDate, order: .reverse) private var breaks: [BreakRecord]
    var persistence: PersistenceService = PersistenceService()

    @State private var showStartSheet = false
    @State private var editingBreak: BreakRecord?

    private var activeBreak: BreakRecord? {
        breaks.first(where: \.isActive)
    }

    private var completedBreaks: [BreakRecord] {
        breaks.filter { !$0.isActive }
    }

    private var averageDays: Double? {
        guard !completedBreaks.isEmpty else { return nil }
        let total = completedBreaks.reduce(0.0) { $0 + $1.durationSeconds() }
        return (total / Double(completedBreaks.count)) / 86_400
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let active = activeBreak {
                    activeBreakCard(active)
                } else {
                    CardView {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Personal Break Log")
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                            Text("Record the start and end of personal breaks along with mood, sleep, and reflections. No competitive streaks or pressure notifications.")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textSecondary)

                            Button {
                                showStartSheet = true
                            } label: {
                                Label("Record Break Start", systemImage: "pause.circle.fill")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                                    .foregroundStyle(Color.white)
                            }
                        }
                    }
                }

                HStack(spacing: 12) {
                    StatCard(
                        title: "Recorded Breaks",
                        value: "\(breaks.count)",
                        systemImage: "calendar.badge.clock",
                        accent: AppTheme.accent
                    )
                    StatCard(
                        title: "Avg Duration",
                        value: averageDays.map { String(format: "%.1fd", $0) } ?? "—",
                        systemImage: "clock",
                        accent: AppTheme.secondaryAccent
                    )
                }

                if !completedBreaks.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Break History")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        ForEach(completedBreaks) { record in
                            CardView {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text("\(record.startDate.formatted(date: .abbreviated, time: .omitted)) – \(record.endDate?.formatted(date: .abbreviated, time: .omitted) ?? "")")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(AppTheme.textPrimary)
                                        Spacer()
                                        Text(record.formattedDuration())
                                            .font(.caption.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(AppTheme.secondaryAccent)
                                    }
                                    if let reason = record.reasons {
                                        Text("Reason: \(reason)")
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    if let mood = record.moodObservation {
                                        Text("Mood: \(mood)")
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    if let sleep = record.sleepObservation {
                                        Text("Sleep: \(sleep)")
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    if let reflection = record.reflections {
                                        Text(reflection)
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textTertiary)
                                    }
                                    HStack {
                                        Button("Edit") {
                                            editingBreak = record
                                        }
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(AppTheme.accent)
                                        Spacer()
                                        Button("Delete", role: .destructive) {
                                            modelContext.delete(record)
                                            persistence.save(modelContext, action: "delete break record")
                                        }
                                        .font(.caption)
                                    }
                                    .padding(.top, 4)
                                }
                            }
                        }
                    }
                }
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Break Tracker")
        .sheet(isPresented: $showStartSheet) {
            BreakEditorSheet(persistence: persistence)
        }
        .sheet(item: $editingBreak) { record in
            BreakEditorSheet(existing: record, persistence: persistence)
        }
    }

    private func activeBreakCard(_ record: BreakRecord) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Break In Progress", systemImage: "pause.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryAccent)
                    Spacer()
                    Text(record.formattedDuration())
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .foregroundStyle(AppTheme.accent)
                }

                Text("Started \(record.startDate.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)

                if let reason = record.reasons {
                    Text(reason)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                HStack(spacing: 10) {
                    Button {
                        editingBreak = record
                    } label: {
                        Text("Update Notes")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                            .foregroundStyle(AppTheme.textPrimary)
                    }

                    Button {
                        record.endDate = Date()
                        record.updatedAt = Date()
                        persistence.save(modelContext, action: "end break")
                    } label: {
                        Text("Record End")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                            .foregroundStyle(Color.white)
                    }
                }
            }
        }
    }
}

private struct BreakEditorSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var existing: BreakRecord?
    var persistence: PersistenceService

    @State private var startDate: Date
    @State private var reasons: String
    @State private var moodObservation: String
    @State private var sleepObservation: String
    @State private var reflections: String
    @State private var notes: String

    init(existing: BreakRecord? = nil, persistence: PersistenceService) {
        self.existing = existing
        self.persistence = persistence
        _startDate = State(initialValue: existing?.startDate ?? Date())
        _reasons = State(initialValue: existing?.reasons ?? "")
        _moodObservation = State(initialValue: existing?.moodObservation ?? "")
        _sleepObservation = State(initialValue: existing?.sleepObservation ?? "")
        _reflections = State(initialValue: existing?.reflections ?? "")
        _notes = State(initialValue: existing?.notes ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Break Timing") {
                    DatePicker("Start Date", selection: $startDate)
                }
                .listRowBackground(AppTheme.surface)

                Section("Personal Observations (Optional)") {
                    TextField("Reasons for taking a break", text: $reasons, axis: .vertical)
                    TextField("Mood observations", text: $moodObservation, axis: .vertical)
                    TextField("Sleep observations", text: $sleepObservation, axis: .vertical)
                    TextField("Personal reflections", text: $reflections, axis: .vertical)
                    TextField("Custom notes", text: $notes, axis: .vertical)
                }
                .listRowBackground(AppTheme.surface)
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle(existing == nil ? "Start Break" : "Edit Break")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let existing {
                            existing.startDate = startDate
                            existing.reasons = reasons.isEmpty ? nil : reasons
                            existing.moodObservation = moodObservation.isEmpty ? nil : moodObservation
                            existing.sleepObservation = sleepObservation.isEmpty ? nil : sleepObservation
                            existing.reflections = reflections.isEmpty ? nil : reflections
                            existing.notes = notes.isEmpty ? nil : notes
                            existing.updatedAt = Date()
                        } else {
                            let record = BreakRecord(
                                startDate: startDate,
                                reasons: reasons,
                                moodObservation: moodObservation,
                                sleepObservation: sleepObservation,
                                reflections: reflections,
                                notes: notes
                            )
                            modelContext.insert(record)
                        }
                        persistence.save(modelContext, action: "save break record")
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
