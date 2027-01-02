import SwiftData
import SwiftUI
import UIKit

struct ComfortToolkitView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Bindable var settings: AppSettingsStore
    var persistence: PersistenceService = PersistenceService()

    @State private var soundService = AmbientSoundService()
    @State private var isBreathingActive = false
    @State private var breathingStart = Date()
    @State private var groundingChecked: Set<Int> = []
    @State private var timerMinutes = 5
    @State private var timerRemaining: Int = 300
    @State private var isTimerRunning = false
    @State private var promptIndex = 0
    @State private var promptResponse = ""
    @State private var savedPromptBanner = false
    @State private var screenBrightness: Double = Double(UIScreen.main.brightness)

    private let groundingSteps: [(count: Int, prompt: String)] = [
        (5, "Notice 5 things you can see around you"),
        (4, "Notice 4 things you can physically feel"),
        (3, "Notice 3 distinct sounds you can hear"),
        (2, "Notice 2 scents or subtle smells"),
        (1, "Notice 1 steady, neutral thing about this moment")
    ]

    private let reflectionPrompts: [String] = [
        "What physical sensations feel most noticeable right now?",
        "What environment or activity has felt most grounding today?",
        "What is one small, practical thing that would make the next hour calmer?",
        "How has your rest and hydration been over the past 24 hours?"
    ]

    private var animationsReduced: Bool {
        systemReduceMotion || settings.reducedAnimations || settings.lowStimulationMode
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                breathingCard
                groundingCard
                ambientSoundCard
                concentrationTimerCard
                comfortDisplayCard
                reflectionPromptCard
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Comfort Toolkit")
        .onDisappear {
            soundService.stop()
        }
    }

    private var breathingCard: some View {
        CardView {
            VStack(spacing: 14) {
                HStack {
                    Text("Guided Box Breathing (4-4-4-4)")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Button(isBreathingActive ? "Stop" : "Start") {
                        isBreathingActive.toggle()
                        breathingStart = Date()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
                }

                TimelineView(.periodic(from: .now, by: animationsReduced ? 1.0 : 0.1)) { context in
                    let elapsed = isBreathingActive ? context.date.timeIntervalSince(breathingStart) : 0
                    let cycle = elapsed.truncatingRemainder(dividingBy: 16)
                    let phase: (label: String, scale: CGFloat) = {
                        guard isBreathingActive else { return ("Ready", 0.65) }
                        switch cycle {
                        case 0..<4: return ("Inhale", 0.65 + CGFloat(cycle / 4.0) * 0.35)
                        case 4..<8: return ("Hold", 1.0)
                        case 8..<12: return ("Exhale", 1.0 - CGFloat((cycle - 8) / 4.0) * 0.35)
                        default: return ("Rest", 0.65)
                        }
                    }()

                    VStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(AppTheme.secondaryAccentMuted)
                                .frame(width: 110, height: 110)
                                .scaleEffect(animationsReduced ? 0.85 : phase.scale)
                            Text(phase.label)
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        .frame(height: 120)
                    }
                }
            }
        }
    }

    private var groundingCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("5-4-3-2-1 Grounding")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    if !groundingChecked.isEmpty {
                        Button("Reset") { groundingChecked.removeAll() }
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryAccent)
                    }
                }

                ForEach(groundingSteps, id: \.count) { step in
                    Button {
                        if groundingChecked.contains(step.count) {
                            groundingChecked.remove(step.count)
                        } else {
                            groundingChecked.insert(step.count)
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: groundingChecked.contains(step.count) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(groundingChecked.contains(step.count) ? AppTheme.accent : AppTheme.textTertiary)
                            Text(step.prompt)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textSecondary)
                                .multilineTextAlignment(.leading)
                        }
                    }
                }
            }
        }
    }

    private var ambientSoundCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Calming Sound (Synthesized)")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                Picker("Sound", selection: Binding(
                    get: { soundService.mode },
                    set: { soundService.setMode($0) }
                )) {
                    ForEach(AmbientSoundMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                if soundService.mode != .off {
                    HStack {
                        Image(systemName: "speaker.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textTertiary)
                        Slider(value: $soundService.volume, in: 0.05...0.8)
                            .tint(AppTheme.secondaryAccent)
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }
            }
        }
    }

    private var concentrationTimerCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Concentration Timer")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Text(SessionEntry.formatElapsedDuration(TimeInterval(timerRemaining)))
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .foregroundStyle(AppTheme.accent)
                }

                Stepper("Length: \(timerMinutes) min", value: $timerMinutes, in: 1...60)
                    .disabled(isTimerRunning)
                    .onChange(of: timerMinutes) { _, newVal in
                        timerRemaining = newVal * 60
                    }

                HStack(spacing: 10) {
                    Button(isTimerRunning ? "Pause" : "Start") {
                        isTimerRunning.toggle()
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                    .foregroundStyle(Color.white)

                    Button("Reset") {
                        isTimerRunning = false
                        timerRemaining = timerMinutes * 60
                    }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                    .foregroundStyle(AppTheme.textPrimary)
                }
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            guard isTimerRunning else { return }
            if timerRemaining > 0 {
                timerRemaining -= 1
            } else {
                isTimerRunning = false
            }
        }
    }

    private var comfortDisplayCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Low-Stimulation Controls")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                Toggle("Low-Stimulation Mode", isOn: $settings.lowStimulationMode)
                    .tint(AppTheme.accent)
                Toggle("Reduced Animations", isOn: $settings.reducedAnimations)
                    .tint(AppTheme.accent)

                HStack {
                    Image(systemName: "sun.min")
                        .foregroundStyle(AppTheme.textTertiary)
                    Slider(value: $screenBrightness, in: 0.1...1.0)
                        .tint(AppTheme.secondaryAccent)
                        .onChange(of: screenBrightness) { _, newVal in
                            UIScreen.main.brightness = CGFloat(newVal)
                        }
                    Image(systemName: "sun.max")
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }
        }
    }

    private var reflectionPromptCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Reflection Prompt")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Button("Next") {
                        promptIndex = (promptIndex + 1) % reflectionPrompts.count
                        savedPromptBanner = false
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.secondaryAccent)
                }

                Text(reflectionPrompts[promptIndex])
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)

                TextField("Write a brief note…", text: $promptResponse, axis: .vertical)
                    .textFieldStyle(.roundedBorder)

                Button {
                    let trimmed = promptResponse.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    let note = JournalNote(
                        title: reflectionPrompts[promptIndex],
                        body: trimmed,
                        category: "Reflection"
                    )
                    modelContext.insert(note)
                    if persistence.save(modelContext, action: "save reflection prompt") {
                        promptResponse = ""
                        savedPromptBanner = true
                    }
                } label: {
                    Text(savedPromptBanner ? "Saved to Journal" : "Save to Personal Journal")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.accent)
                }
                .disabled(promptResponse.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }
}
