import SwiftData
import SwiftUI

struct SessionSummaryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let entry: SessionEntry
    var onDone: (() -> Void)?

    @State private var subjectiveIntensity: Int
    @State private var selectedSymptoms: Set<Symptom>
    @State private var exposureNotes: String
    @State private var additionalNotes: String
    @State private var hitCount: Int
    @State private var blinkerCount: Int

    init(entry: SessionEntry, onDone: (() -> Void)? = nil) {
        self.entry = entry
        self.onDone = onDone
        _subjectiveIntensity = State(initialValue: entry.subjectiveIntensity)
        _selectedSymptoms = State(initialValue: Set(entry.symptoms))
        _exposureNotes = State(initialValue: entry.exposureNotes ?? "")
        _additionalNotes = State(initialValue: entry.additionalNotes ?? "")
        _hitCount = State(initialValue: max(0, entry.hitCount ?? 0))
        _blinkerCount = State(initialValue: max(0, entry.blinkerCount ?? 0))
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
        let trimmedExposure = exposureNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.exposureNotes = trimmedExposure.isEmpty ? nil : trimmedExposure
        let trimmedNotes = additionalNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.additionalNotes = trimmedNotes.isEmpty ? nil : trimmedNotes
        entry.updatedAt = Date()
        try? modelContext.save()

        onDone?()
        dismiss()
    }
}
