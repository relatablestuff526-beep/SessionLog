import Charts
import SwiftData
import SwiftUI

struct SymptomJournalView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SymptomEntry.timestamp, order: .reverse) private var entries: [SymptomEntry]
    var persistence: PersistenceService = PersistenceService()

    @State private var searchText = ""
    @State private var showAddSheet = false

    private var filtered: [SymptomEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return entries }
        return entries.filter {
            $0.displayName.lowercased().contains(q) || ($0.notes?.lowercased().contains(q) == true)
        }
    }

    private var frequencyData: [(name: String, count: Int)] {
        var counts: [String: Int] = [:]
        for item in entries {
            counts[item.displayName, default: 0] += 1
        }
        return counts.map { ($0.key, $0.value) }.sorted { $0.count > $1.count }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                CardView {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "info.circle")
                            .foregroundStyle(AppTheme.secondaryAccent)
                        Text("Journal observations are self-reported records and are not medical interpretations or diagnoses. Seek urgent care for severe symptoms.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                if !frequencyData.isEmpty {
                    CardView {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Recorded Symptom Frequency")
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                            Chart(frequencyData.prefix(8), id: \.name) { item in
                                BarMark(
                                    x: .value("Count", item.count),
                                    y: .value("Symptom", item.name)
                                )
                                .foregroundStyle(AppTheme.secondaryAccent)
                                .cornerRadius(4)
                            }
                            .frame(height: CGFloat(max(120, min(8, frequencyData.count) * 30)))
                        }
                    }
                }

                if filtered.isEmpty {
                    CardView {
                        Text("No standalone symptom entries recorded yet. Tap + to document a timestamped observation.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                } else {
                    ForEach(filtered) { item in
                        CardView {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(item.displayName)
                                        .font(.headline)
                                        .foregroundStyle(item.isConcerning ? AppTheme.caution : AppTheme.textPrimary)
                                    Spacer()
                                    Text("Severity \(item.severity)/10")
                                        .font(.caption.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(item.isConcerning ? AppTheme.caution : AppTheme.accent)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(item.isConcerning ? AppTheme.cautionMuted : AppTheme.accentMuted, in: Capsule())
                                }
                                HStack(spacing: 12) {
                                    Text(item.timestamp.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textSecondary)
                                    if let dur = item.durationMinutes {
                                        Text("• \(dur) min")
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textTertiary)
                                    }
                                }
                                if let notes = item.notes {
                                    Text(notes)
                                        .font(.subheadline)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                                Button("Delete", role: .destructive) {
                                    modelContext.delete(item)
                                    persistence.save(modelContext, action: "delete symptom entry")
                                }
                                .font(.caption)
                                .padding(.top, 2)
                            }
                        }
                    }
                }
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Symptom Journal")
        .searchable(text: $searchText, prompt: "Search symptoms or notes")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                        .accessibilityLabel("Add symptom observation")
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddSymptomEntrySheet(persistence: persistence)
        }
    }
}

private struct AddSymptomEntrySheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    var persistence: PersistenceService

    @State private var selectedCategory = Symptom.anxiety.rawValue
    @State private var customName = ""
    @State private var severity = 4
    @State private var durationText = ""
    @State private var notes = ""
    @State private var timestamp = Date()

    private let categories: [(raw: String, label: String)] = [
        (Symptom.anxiety.rawValue, "Anxiety"),
        (Symptom.dizziness.rawValue, "Dizziness"),
        (Symptom.racingHeart.rawValue, "Racing heartbeat"),
        (Symptom.nausea.rawValue, "Nausea"),
        (Symptom.coughing.rawValue, "Coughing"),
        (Symptom.dryMouth.rawValue, "Dry mouth"),
        (Symptom.headache.rawValue, "Headache"),
        (Symptom.confusion.rawValue, "Confusion"),
        (Symptom.chestDiscomfort.rawValue, "Chest discomfort"),
        (Symptom.shortnessOfBreath.rawValue, "Shortness of breath"),
        ("fatigue", "Fatigue"),
        ("custom", "Custom symptom")
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Symptom Observation") {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(categories, id: \.raw) { item in
                            Text(item.label).tag(item.raw)
                        }
                    }
                    if selectedCategory == "custom" {
                        TextField("Custom symptom name", text: $customName)
                    }
                    DatePicker("Timestamp", selection: $timestamp)
                    Stepper("Severity: \(severity)/10", value: $severity, in: 1...10)
                    HStack {
                        Text("Duration (min)")
                        Spacer()
                        TextField("Optional", text: $durationText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 90)
                    }
                }
                .listRowBackground(AppTheme.surface)

                Section("Personal Notes") {
                    TextField("Optional context or notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
                .listRowBackground(AppTheme.surface)
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Log Symptom")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let dur = Int(durationText.trimmingCharacters(in: .whitespacesAndNewlines))
                        let entry = SymptomEntry(
                            timestamp: timestamp,
                            categoryRawValue: selectedCategory,
                            customName: selectedCategory == "custom" ? customName : nil,
                            severity: severity,
                            durationMinutes: dur,
                            notes: notes
                        )
                        modelContext.insert(entry)
                        persistence.save(modelContext, action: "save symptom entry")
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
