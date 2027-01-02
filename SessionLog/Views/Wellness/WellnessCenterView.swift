import SwiftData
import SwiftUI

struct WellnessCenterView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WellnessEntry.timestamp, order: .reverse) private var wellnessEntries: [WellnessEntry]
    @Query(sort: \SleepEntry.date, order: .reverse) private var sleepEntries: [SleepEntry]
    @Bindable var settings: AppSettingsStore
    var persistence: PersistenceService = PersistenceService()

    @State private var mood = "Calm"
    @State private var stressLevel = 4
    @State private var hydrationCups = 1
    @State private var wellbeingNotes = ""

    @State private var sleepHours = 7.5
    @State private var sleepQuality = 3
    @State private var sleepNotes = ""

    private let moodOptions = ["Calm", "Neutral", "Restless", "Tired", "Focused", "Overwhelmed"]

    private var todaysHydration: Int {
        wellnessEntries
            .filter { Calendar.current.isDateInToday($0.timestamp) }
            .reduce(0) { $0 + $1.hydrationCups }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 12) {
                    StatCard(
                        title: "Today's Water",
                        value: "\(todaysHydration) cups",
                        systemImage: "drop.fill",
                        accent: AppTheme.secondaryAccent
                    )
                    StatCard(
                        title: "Check-Ins",
                        value: "\(wellnessEntries.count)",
                        systemImage: "heart.text.square",
                        accent: settings.accentColor
                    )
                }

                NavigationLink {
                    ComfortToolkitView(settings: settings, persistence: persistence)
                } label: {
                    CardView {
                        HStack {
                            Image(systemName: "wind")
                                .font(.title3)
                                .foregroundStyle(AppTheme.secondaryAccent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Focus & Comfort Toolkit")
                                    .font(.headline)
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text("Breathing, grounding, calm audio, low-stimulation mode")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textTertiary)
                        }
                    }
                }

                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Daily Wellness Check-In")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(moodOptions, id: \.self) { option in
                                    Button {
                                        mood = option
                                    } label: {
                                        Text(option)
                                            .font(.caption.weight(.medium))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(
                                                Capsule(style: .continuous)
                                                    .fill(mood == option ? AppTheme.accentMuted : AppTheme.surfaceElevated)
                                            )
                                            .foregroundStyle(mood == option ? AppTheme.accent : AppTheme.textSecondary)
                                    }
                                }
                            }
                        }

                        Stepper("Stress observation: \(stressLevel)/10", value: $stressLevel, in: 1...10)
                            .font(.subheadline)

                        Stepper("Hydration: +\(hydrationCups) \(hydrationCups == 1 ? "cup" : "cups")", value: $hydrationCups, in: 0...12)
                            .font(.subheadline)

                        TextField("Optional wellbeing notes", text: $wellbeingNotes, axis: .vertical)
                            .textFieldStyle(.roundedBorder)

                        Button {
                            let entry = WellnessEntry(
                                mood: mood,
                                stressLevel: stressLevel,
                                hydrationCups: hydrationCups,
                                notes: wellbeingNotes
                            )
                            modelContext.insert(entry)
                            if persistence.save(modelContext, action: "save wellness check-in") {
                                wellbeingNotes = ""
                            }
                        } label: {
                            Text("Save Check-In")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(settings.accentColor, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                                .foregroundStyle(Color.white)
                        }
                    }
                }

                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Sleep Journal")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        HStack {
                            Text("Duration")
                            Spacer()
                            Text("\(String(format: "%.1f", sleepHours)) hrs")
                                .monospacedDigit()
                                .foregroundStyle(AppTheme.secondaryAccent)
                        }
                        Slider(value: $sleepHours, in: 0...16, step: 0.5)
                            .tint(AppTheme.secondaryAccent)

                        Stepper("Restfulness: \(sleepQuality)/5", value: $sleepQuality, in: 1...5)
                            .font(.subheadline)

                        TextField("Optional sleep notes", text: $sleepNotes, axis: .vertical)
                            .textFieldStyle(.roundedBorder)

                        Button {
                            let entry = SleepEntry(
                                durationHours: sleepHours,
                                qualityRating: sleepQuality,
                                notes: sleepNotes
                            )
                            modelContext.insert(entry)
                            if persistence.save(modelContext, action: "save sleep entry") {
                                sleepNotes = ""
                            }
                        } label: {
                            Text("Save Sleep Entry")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(AppTheme.secondaryAccent, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                                .foregroundStyle(Color.white)
                        }
                    }
                }

                if !wellnessEntries.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Recent Wellness History")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        ForEach(wellnessEntries.prefix(6)) { item in
                            CardView {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(item.mood) • Stress \(item.stressLevel)/10")
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(AppTheme.textPrimary)
                                        Text(item.timestamp.formatted(date: .abbreviated, time: .shortened))
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textSecondary)
                                        if let notes = item.notes {
                                            Text(notes)
                                                .font(.caption)
                                                .foregroundStyle(AppTheme.textTertiary)
                                        }
                                    }
                                    Spacer()
                                    if item.hydrationCups > 0 {
                                        Label("\(item.hydrationCups)", systemImage: "drop.fill")
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(AppTheme.secondaryAccent)
                                    }
                                }
                            }
                        }
                    }
                }

                Text("Wellness observations are for personal reflection only and are separate from medical diagnoses.")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textTertiary)
                    .multilineTextAlignment(.center)
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Wellness Center")
    }
}
