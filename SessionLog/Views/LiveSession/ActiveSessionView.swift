import SwiftData
import SwiftUI

struct ActiveSessionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Bindable var liveSession: LiveSessionManager
    var showTenths: Bool = false

    @State private var showEndConfirmation = false
    @State private var showDiscardConfirmation = false
    @State private var quickNoteText = ""
    @State private var showSymptomPicker = false

    private let quickSymptoms: [Symptom] = [
        .dryMouth, .dizziness, .anxiety, .coughing, .racingHeart, .headache, .nausea, .chestDiscomfort
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        statusHeader
                        stopwatchCenterpiece
                        countersSection
                        quickCheckInSection
                        if !liveSession.activeTimelineEvents.isEmpty {
                            liveTimelinePreview
                        }
                        controlsSection
                    }
                    .padding(AppTheme.screenPadding)
                    .padding(.top, 8)
                }
            }
            .navigationTitle("Live Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Label("Minimize", systemImage: "chevron.down")
                    }
                    .accessibilityLabel("Return to journal while keeping session active")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        showDiscardConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(AppTheme.destructive)
                    }
                    .accessibilityLabel("Discard active session")
                }
            }
            .confirmationDialog(
                "End this session?",
                isPresented: $showEndConfirmation,
                titleVisibility: .visible
            ) {
                Button("End Session") {
                    liveSession.endSession(in: modelContext)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The stopwatch will stop, the session will be saved to History, and you can review details in the summary.")
            }
            .confirmationDialog(
                "Discard this live session?",
                isPresented: $showDiscardConfirmation,
                titleVisibility: .visible
            ) {
                Button("Discard Session", role: .destructive) {
                    liveSession.discardActiveSession(in: modelContext)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This permanently removes the current in-progress session and its timeline.")
            }
        }
        .preferredColorScheme(.dark)
    }

    private var statusHeader: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(liveSession.status == .active ? AppTheme.accent : AppTheme.secondaryAccent)
                    .frame(width: 8, height: 8)
                Text(liveSession.status.displayName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule(style: .continuous)
                    .fill(liveSession.status == .active ? AppTheme.accentMuted : AppTheme.secondaryAccentMuted)
            )
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Session status: \(liveSession.status.displayName)")

            if let startDate = liveSession.startDate {
                Text("Started \(startDate.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private var stopwatchCenterpiece: some View {
        CardView {
            TimelineView(.periodic(from: .now, by: showTenths ? 0.1 : 0.25)) { context in
                let elapsed = liveSession.currentElapsed(at: context.date)
                let paused = liveSession.currentPausedDuration(at: context.date)
                VStack(spacing: 8) {
                    Text("ELAPSED TIME")
                        .font(.caption2.weight(.semibold))
                        .tracking(1.2)
                        .foregroundStyle(AppTheme.textTertiary)

                    Text(SessionEntry.formatElapsedDuration(elapsed, showTenths: showTenths))
                        .font(.system(size: 56, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.textPrimary)
                        .contentTransition(.numericText())
                        .animation(.easeInOut(duration: 0.15), value: Int(elapsed))
                        .accessibilityLabel("Elapsed time \(SessionEntry.formatElapsedDuration(elapsed))")

                    if paused >= 1 {
                        Text("Paused: \(SessionEntry.formatElapsedDuration(paused))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(AppTheme.caution)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            }
        }
    }

    private var countersSection: some View {
        VStack(spacing: 12) {
            counterCard(
                title: "Hit Counter",
                subtitle: "Total recorded hits",
                count: liveSession.hitCount,
                accent: AppTheme.accent,
                incrementAccessibility: "Increment hit count",
                decrementAccessibility: "Decrement hit count",
                onDecrement: {
                    withAnimation(.snappy(duration: 0.18)) {
                        liveSession.decrementHit(in: modelContext)
                    }
                },
                onIncrement: {
                    withAnimation(.snappy(duration: 0.18)) {
                        liveSession.incrementHit(in: modelContext)
                    }
                }
            )

            counterCard(
                title: "Blinker Counter",
                subtitle: "Total recorded blinkers",
                count: liveSession.blinkerCount,
                accent: AppTheme.secondaryAccent,
                incrementAccessibility: "Increment blinker count",
                decrementAccessibility: "Decrement blinker count",
                onDecrement: {
                    withAnimation(.snappy(duration: 0.18)) {
                        liveSession.decrementBlinker(in: modelContext)
                    }
                },
                onIncrement: {
                    withAnimation(.snappy(duration: 0.18)) {
                        liveSession.incrementBlinker(in: modelContext)
                    }
                }
            )

            if liveSession.canUndoCounter {
                Button {
                    withAnimation(.snappy(duration: 0.18)) {
                        _ = liveSession.undoLastCounterChange(in: modelContext)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.uturn.backward")
                        Text("Undo Last Counter Change (\(liveSession.counterHistory.count))")
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryAccent)
                    .padding(.vertical, 6)
                }
                .accessibilityLabel("Undo last hit or blinker counter change")
            }
        }
    }

    private var quickCheckInSection: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Quick Check-In")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showSymptomPicker.toggle()
                        }
                    } label: {
                        Label(showSymptomPicker ? "Hide Symptoms" : "Log Symptom", systemImage: "waveform.path.ecg")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.secondaryAccent)
                    }
                }

                HStack(spacing: 8) {
                    TextField("Add timestamped note…", text: $quickNoteText)
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                                .fill(AppTheme.surfaceElevated)
                        )
                        .foregroundStyle(AppTheme.textPrimary)

                    Button {
                        if liveSession.recordQuickNote(quickNoteText, in: modelContext) {
                            quickNoteText = ""
                        }
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.title2)
                            .foregroundStyle(
                                quickNoteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? AppTheme.textTertiary
                                : AppTheme.accent
                            )
                    }
                    .disabled(quickNoteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Save timestamped quick note")
                }

                if showSymptomPicker {
                    FlowLayout(spacing: 8) {
                        ForEach(quickSymptoms) { symptom in
                            let selected = liveSession.activeEntry?.symptoms.contains(symptom) == true
                            Button {
                                liveSession.recordInSessionSymptom(symptom, in: modelContext)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: symptom.systemImage)
                                        .font(.caption2)
                                    Text(symptom.displayName)
                                        .font(.caption.weight(.medium))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(
                                            selected
                                            ? (symptom.isSevere ? AppTheme.cautionMuted : AppTheme.accentMuted)
                                            : AppTheme.surfaceElevated
                                        )
                                )
                                .foregroundStyle(
                                    selected
                                    ? (symptom.isSevere ? AppTheme.caution : AppTheme.accent)
                                    : AppTheme.textSecondary
                                )
                            }
                            .accessibilityLabel("\(symptom.displayName), \(selected ? "recorded" : "tap to record")")
                        }
                    }
                }
            }
        }
    }

    private var liveTimelinePreview: some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Session Log (\(liveSession.activeTimelineEvents.count))")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textTertiary)

                ForEach(liveSession.activeTimelineEvents.suffix(4).reversed()) { event in
                    HStack {
                        Image(systemName: event.eventType.systemImage)
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryAccent)
                        Text(event.detail ?? event.eventType.displayName)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineLimit(1)
                        Spacer()
                        Text(event.timestamp, style: .time)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }
            }
        }
    }

    private func counterCard(
        title: String,
        subtitle: String,
        count: Int,
        accent: Color,
        incrementAccessibility: String,
        decrementAccessibility: String,
        onDecrement: @escaping () -> Void,
        onIncrement: @escaping () -> Void
    ) -> some View {
        CardView {
            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Text("\(count)")
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(accent)
                        .contentTransition(.numericText())
                        .accessibilityLabel("\(title): \(count)")
                }

                HStack(spacing: 12) {
                    Button(action: onDecrement) {
                        Image(systemName: "minus")
                            .font(.title3.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                                    .fill(AppTheme.surfaceElevated)
                            )
                            .foregroundStyle(count > 0 ? AppTheme.textPrimary : AppTheme.textTertiary)
                    }
                    .disabled(count == 0)
                    .accessibilityLabel(decrementAccessibility)

                    Button(action: onIncrement) {
                        Image(systemName: "plus")
                            .font(.title3.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                                    .fill(accent.opacity(0.22))
                            )
                            .foregroundStyle(accent)
                    }
                    .accessibilityLabel(incrementAccessibility)
                }
            }
        }
    }

    private var controlsSection: some View {
        VStack(spacing: 12) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    if liveSession.status == .active {
                        liveSession.pauseSession(in: modelContext)
                    } else if liveSession.status == .paused {
                        liveSession.resumeSession(in: modelContext)
                    }
                }
            } label: {
                Label(
                    liveSession.status == .active ? "Pause Session" : "Resume Session",
                    systemImage: liveSession.status == .active ? "pause.fill" : "play.fill"
                )
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                        .fill(AppTheme.secondaryAccentMuted)
                )
                .foregroundStyle(AppTheme.secondaryAccent)
            }

            Button {
                showEndConfirmation = true
            } label: {
                Label("End Session", systemImage: "stop.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous)
                            .fill(AppTheme.accent)
                    )
                    .foregroundStyle(Color.white)
            }
        }
        .padding(.top, 4)
    }
}
