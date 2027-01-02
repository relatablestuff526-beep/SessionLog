import SwiftData
import SwiftUI

struct SessionSummaryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let entry: SessionEntry
    var persistence: PersistenceService = PersistenceService()
    var onDone: (() -> Void)?

    @State private var subjectiveIntensity: Int
    @State private var selectedSymptoms: Set<Symptom>
    @State private var exposureNotes: String
    @State private var additionalNotes: String
    @State private var hitCount: Int
    @State private var blinkerCount: Int
    @State private var selectedTags: Set<String>
    @State private var saveError: String?

    init(
        entry: SessionEntry,
        persistence: PersistenceService = PersistenceService(),
        onDone: (() -> Void)? = nil
    ) {
        self.entry = entry
        self.persistence = persistence
        self.onDone = onDone
        _subjectiveIntensity = State(initialValue: entry.subjectiveIntensity)
        _selectedSymptoms = State(initialValue: Set(entry.symptoms))
        _exposureNotes = State(initialValue: entry.exposureNotes ?? "")
        _additionalNotes = State(initialValue: entry.additionalNotes ?? "")
        _hitCount = State(initialValue: max(0, entry.hitCount ?? 0))
        _blinkerCount = State(initialValue: max(0, entry.blinkerCount ?? 0))
        _selectedTags = State(initialValue: Set(entry.tags))
    }

    private var hasSevereSymptoms: Bool {
        selectedSymptoms.contains(where: \.isSevere)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Session Summary") {
                    summaryRow(
                        title: "Start",
                        value: entry.effectiveStartDate.formatted(date: .abbreviated, time: .shortened)
                    )
                    if let endDate = entry.sessionEndDate {
                        summaryRow(
                            title: "End",
                            value: endDate.formatted(date: .abbreviated, time: .shortened)
                        )
                    }
                    summaryRow(
                        title: "Total Elapsed",
                        value: SessionEntry.formatElapsedDuration(entry.elapsedDuration)
                    )
                    if entry.accumulatedPausedDuration >= 1 {
                        summaryRow(
                            title: "Total Paused",
                            value: SessionEntry.formatElapsedDuration(entry.accumulatedPausedDuration)
                        )
                    }
                    Stepper("Hits: \(hitCount)", value: $hitCount, in: 0...500)
                    Stepper("Blinkers: \(blinkerCount)", value: $blinkerCount, in: 0...500)
                }
                .listRowBackground(AppTheme.surface)

                Section("Subjective Intensity") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Subjective Rating")
                            Spacer()
                            Text("\(subjectiveIntensity) / 10")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(AppTheme.accent)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(subjectiveIntensity) },
                                set: { subjectiveIntensity = Int($0.rounded()) }
                            ),
                            in: 1...10,
                            step: 1
                        )
                        .tint(AppTheme.accent)
                        Text("Self-reported subjective experience only, not a measurement.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(AppTheme.surface)

                Section("Context Tags (Optional)") {
                    FlowLayout(spacing: 8) {
                        ForEach(SessionEntry.suggestedTags, id: \.self) { tag in
                            let active = selectedTags.contains(tag)
                            Button {
                                if active {
                                    selectedTags.remove(tag)
                                } else {
                                    selectedTags.insert(tag)
                                }
                            } label: {
                                Text(tag)
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(active ? AppTheme.accentMuted : AppTheme.surfaceElevated)
                                    )
                                    .foregroundStyle(active ? AppTheme.accent : AppTheme.textSecondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(AppTheme.surface)

                Section {
                    ForEach(Symptom.allCases) { symptom in
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                selectedSymptoms = Symptom.toggle(symptom, in: selectedSymptoms)
                            }
                        } label: {
                            HStack {
                                Image(systemName: symptom.systemImage)
                                    .foregroundStyle(symptom.isSevere ? AppTheme.caution : AppTheme.secondaryAccent)
                                    .frame(width: 24)
                                Text(symptom.displayName)
                                    .foregroundStyle(AppTheme.textPrimary)
                                Spacer()
                                if selectedSymptoms.contains(symptom) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(AppTheme.accent)
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundStyle(AppTheme.textTertiary)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Symptoms Checklist")
                } footer: {
                    if hasSevereSymptoms {
                        Text("Some selected symptoms should not be dismissed. Consider seeking appropriate medical guidance if you feel unwell. Logging symptoms is not a substitute for medical care.")
                            .foregroundStyle(AppTheme.caution)
                    }
                }
                .listRowBackground(AppTheme.surface)

                Section("Personal Notes") {
                    TextField("Optional exposure notes", text: $exposureNotes, axis: .vertical)
                        .lineLimit(2...4)
                    TextField("Optional overall experience notes", text: $additionalNotes, axis: .vertical)
                        .lineLimit(3...6)
                }
                .listRowBackground(AppTheme.surface)
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Session Complete")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveSummary()
                    }
                    .fontWeight(.semibold)
                }
            }
            .alert(
                "Could Not Save Summary",
                isPresented: Binding(
                    get: { saveError != nil },
                    set: { if !$0 { saveError = nil } }
                )
            ) {
                Button("OK", role: .cancel) { saveError = nil }
            } message: {
                Text(saveError ?? "")
            }
        }
        .preferredColorScheme(.dark)
    }

    private func summaryRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.medium).monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
        }
    }

    private func saveSummary() {
        entry.hitCount = max(0, hitCount)
        entry.blinkerCount = max(0, blinkerCount)
        entry.subjectiveIntensity = max(1, min(10, subjectiveIntensity))
        entry.symptoms = Symptom.allCases.filter { selectedSymptoms.contains($0) }
        entry.tags = selectedTags.sorted()
        let trimmedExposure = exposureNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.exposureNotes = trimmedExposure.isEmpty ? nil : trimmedExposure
        let trimmedNotes = additionalNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.additionalNotes = trimmedNotes.isEmpty ? nil : trimmedNotes
        entry.updatedAt = Date()

        guard persistence.save(modelContext, action: "save session summary") else {
            saveError = persistence.lastErrorMessage ?? "Failed to save session summary."
            return
        }

        onDone?()
        dismiss()
    }
}
