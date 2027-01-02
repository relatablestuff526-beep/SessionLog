import SwiftData
import SwiftUI

struct LogSessionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: SessionFormViewModel
    @State private var alertMessage: String?

    var liveSession: LiveSessionManager?
    var persistence: PersistenceService = PersistenceService()
    var isPresentedModally: Bool = true
    var onSaved: (() -> Void)?

    init(
        entryToEdit: SessionEntry? = nil,
        initialDate: Date? = nil,
        liveSession: LiveSessionManager? = nil,
        persistence: PersistenceService = PersistenceService(),
        isPresentedModally: Bool = true,
        onSaved: (() -> Void)? = nil
    ) {
        _viewModel = State(initialValue: SessionFormViewModel(entry: entryToEdit, initialDate: initialDate))
        self.liveSession = liveSession
        self.persistence = persistence
        self.isPresentedModally = isPresentedModally
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Form {
                if !viewModel.isEditing, let liveSession {
                    Section {
                        Button {
                            liveSession.startSession(in: modelContext)
                            if isPresentedModally {
                                dismiss()
                            }
                        } label: {
                            HStack {
                                Image(systemName: liveSession.hasActiveOrPausedSession ? "record.circle" : "play.circle.fill")
                                    .foregroundStyle(AppTheme.accent)
                                    .font(.title3)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(liveSession.hasActiveOrPausedSession ? "View Active Session" : "Start Live Session")
                                        .font(.headline)
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text(liveSession.hasActiveOrPausedSession ? "Return to your live stopwatch & counters" : "Track elapsed time, hits, and blinkers live")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textTertiary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listRowBackground(AppTheme.surfaceElevated)
                }

                if let error = viewModel.validationError {
                    Section {
                        Label(error, systemImage: "exclamationmark.circle")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.caution)
                    }
                    .listRowBackground(AppTheme.cautionMuted)
                }

                Section("Session Information") {
                    DatePicker("Date & Time", selection: $viewModel.timestamp)

                    HStack {
                        Text("Duration (minutes)")
                        Spacer()
                        TextField("Optional", text: $viewModel.durationText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 100)
                    }

                    HStack {
                        Text("Number of hits")
                        Spacer()
                        TextField("Optional", text: $viewModel.hitCountText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 100)
                    }

                    HStack {
                        Text("Number of blinkers")
                        Spacer()
                        TextField("Optional", text: $viewModel.blinkerCountText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 100)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Subjective Intensity")
                            Spacer()
                            Text("\(viewModel.subjectiveIntensity) / 10")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(AppTheme.accent)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(viewModel.subjectiveIntensity) },
                                set: { viewModel.subjectiveIntensity = Int($0.rounded()) }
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
                            let selected = viewModel.selectedTags.contains { $0.caseInsensitiveCompare(tag) == .orderedSame }
                            Button {
                                viewModel.toggleTag(tag)
                            } label: {
                                Text(tag)
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(selected ? AppTheme.accentMuted : AppTheme.surfaceElevated)
                                    )
                                    .foregroundStyle(selected ? AppTheme.accent : AppTheme.textSecondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)

                    HStack {
                        TextField("Custom tags (comma-separated)", text: $viewModel.customTagInput)
                            .submitLabel(.done)
                            .onSubmit {
                                viewModel.addCustomTagsFromInput()
                            }
                        if !viewModel.customTagInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Button("Add") {
                                viewModel.addCustomTagsFromInput()
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.accent)
                        }
                    }

                    if !viewModel.allOrderedTags.isEmpty {
                        Text("Selected: \(viewModel.allOrderedTags.joined(separator: ", "))")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
                .listRowBackground(AppTheme.surface)

                Section {
                    TextField(
                        "Optional retrospective description",
                        text: $viewModel.exposureNotes,
                        axis: .vertical
                    )
                    .lineLimit(3...6)
                } header: {
                    Text("Exposure Notes")
                } footer: {
                    Text("Optional free-text notes about context or exposure.")
                }
                .listRowBackground(AppTheme.surface)

                Section {
                    ForEach(Symptom.allCases) { symptom in
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                viewModel.toggleSymptom(symptom)
                            }
                        } label: {
                            HStack {
                                Image(systemName: symptom.systemImage)
                                    .foregroundStyle(symptom.isSevere ? AppTheme.caution : AppTheme.secondaryAccent)
                                    .frame(width: 24)
                                Text(symptom.displayName)
                                    .foregroundStyle(AppTheme.textPrimary)
                                Spacer()
                                if viewModel.selectedSymptoms.contains(symptom) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(AppTheme.accent)
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundStyle(AppTheme.textTertiary)
                                }
                            }
                        }
                        .accessibilityLabel(symptom.displayName)
                        .accessibilityAddTraits(viewModel.selectedSymptoms.contains(symptom) ? .isSelected : [])
                    }
                } header: {
                    Text("Symptoms Checklist")
                } footer: {
                    if viewModel.hasSevereSymptoms {
                        Text("Some selected symptoms (such as racing heart, chest discomfort, shortness of breath, or confusion) should not be dismissed. Consider seeking appropriate medical guidance if you feel unwell. Logging symptoms is not a substitute for medical care.")
                            .foregroundStyle(AppTheme.caution)
                    } else {
                        Text("Select all symptoms noticed retrospectively, or choose \"No symptoms noticed\".")
                    }
                }
                .listRowBackground(AppTheme.surface)

                Section("Before Session (Optional)") {
                    TextField("Mood before session", text: $viewModel.preMood)
                    Toggle("Record stress level", isOn: $viewModel.includePreStress)
                        .tint(AppTheme.accent)
                    if viewModel.includePreStress {
                        Stepper("Stress level: \(viewModel.preStressLevel)/10", value: $viewModel.preStressLevel, in: 1...10)
                    }
                    TextField("General wellbeing notes", text: $viewModel.preWellbeingNotes, axis: .vertical)
                        .lineLimit(2...4)
                }
                .listRowBackground(AppTheme.surface)

                Section("After Session (Optional)") {
                    TextField("Mood after session", text: $viewModel.postMood)
                    TextField("Subjective experience", text: $viewModel.postExperience, axis: .vertical)
                        .lineLimit(2...4)
                    TextField("Personal observations", text: $viewModel.postObservations, axis: .vertical)
                        .lineLimit(2...4)
                }
                .listRowBackground(AppTheme.surface)

                Section("Additional Context (Optional)") {
                    TextField("Environment", text: $viewModel.environment)
                    TextField("General activity", text: $viewModel.generalActivity)
                }
                .listRowBackground(AppTheme.surface)

                Section("Additional Notes") {
                    TextField(
                        "Optional overall experience description",
                        text: $viewModel.additionalNotes,
                        axis: .vertical
                    )
                    .lineLimit(3...8)
                }
                .listRowBackground(AppTheme.surface)
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle(viewModel.isEditing ? "Edit Entry" : "Log Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if viewModel.isEditing || isPresentedModally {
                            dismiss()
                        } else {
                            viewModel.reset()
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                    .fontWeight(.semibold)
                }
            }
            .alert(
                "Could Not Save Entry",
                isPresented: Binding(
                    get: { alertMessage != nil },
                    set: { if !$0 { alertMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private func save() {
        let wasEditing = viewModel.isEditing
        guard let entry = viewModel.applyChanges() else {
            alertMessage = viewModel.validationError ?? "Please check your entered values."
            return
        }

        if !wasEditing {
            modelContext.insert(entry)
        }

        guard persistence.save(modelContext, action: wasEditing ? "update session" : "save session") else {
            alertMessage = persistence.lastErrorMessage ?? "An unexpected error prevented saving your session."
            return
        }

        if wasEditing {
            dismiss()
        } else {
            viewModel.reset()
            onSaved?()
            if isPresentedModally {
                dismiss()
            }
        }
    }
}
