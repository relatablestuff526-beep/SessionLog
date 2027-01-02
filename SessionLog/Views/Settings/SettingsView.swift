import SwiftUI

struct SettingsView: View {
    @Bindable var settings: AppSettingsStore
    @Bindable var lockManager: PrivacyLockManager
    var liveSession: LiveSessionManager?
    var persistence: PersistenceService = PersistenceService()

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "3.1"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "4"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Appearance") {
                    Picker("Theme", selection: $settings.appearanceMode) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }

                    Picker("Accent Color", selection: $settings.accentPreset) {
                        ForEach(AccentPreset.allCases) { preset in
                            Text(preset.displayName).tag(preset)
                        }
                    }
                }
                .listRowBackground(AppTheme.surface)

                Section("Privacy & Safety") {
                    NavigationLink {
                        PrivacySettingsView(
                            lockManager: lockManager,
                            liveSession: liveSession,
                            persistence: persistence
                        )
                    } label: {
                        Label("Privacy Center", systemImage: "lock.shield")
                    }

                    NavigationLink {
                        SafetyInfoView()
                    } label: {
                        Label("Safety & Harm Reduction", systemImage: "cross.case")
                    }
                }
                .listRowBackground(AppTheme.surface)

                Section("Preferences") {
                    Toggle("Haptic Feedback", isOn: $settings.hapticsEnabled)
                        .tint(settings.accentColor)

                    Toggle("Show Tenths on Stopwatch", isOn: $settings.stopwatchShowTenths)
                        .tint(settings.accentColor)

                    Picker("Week Starts On", selection: $settings.weekStartOption) {
                        ForEach(WeekStartOption.allCases) { option in
                            Text(option.displayName).tag(option)
                        }
                    }
                }
                .listRowBackground(AppTheme.surface)

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("\(appVersion) (\(buildNumber))")
                            .foregroundStyle(AppTheme.textSecondary)
                            .monospacedDigit()
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Dependencies")
                            .font(.subheadline)
                        Text("Built strictly with native Apple frameworks (SwiftUI, SwiftData, Swift Charts, LocalAuthentication). Zero third-party dependencies.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .padding(.vertical, 2)
                }
                .listRowBackground(AppTheme.surface)
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Settings")
        }
    }
}
