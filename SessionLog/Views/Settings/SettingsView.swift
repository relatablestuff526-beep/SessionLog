import SwiftUI

struct SettingsView: View {
    @Bindable var settings: AppSettingsStore
    @Bindable var lockManager: PrivacyLockManager
    var liveSession: LiveSessionManager?
    var persistence: PersistenceService = PersistenceService()

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "6.0.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "6"
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Appearance & Accessibility") {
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

                    Picker("Dashboard Layout", selection: $settings.dashboardLayout) {
                        ForEach(DashboardLayoutStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }

                    Picker("Display Density", selection: $settings.displayDensity) {
                        ForEach(DisplayDensity.allCases) { density in
                            Text(density.rawValue).tag(density)
                        }
                    }

                    Toggle("Low-Stimulation Mode", isOn: $settings.lowStimulationMode)
                        .tint(settings.accentColor)

                    Toggle("Reduced Animations", isOn: $settings.reducedAnimations)
                        .tint(settings.accentColor)
                }
                .listRowBackground(AppTheme.surface)

                Section("Privacy, Reports & Safety") {
                    NavigationLink {
                        PrivacySettingsView(
                            lockManager: lockManager,
                            settings: settings,
                            liveSession: liveSession,
                            persistence: persistence
                        )
                    } label: {
                        Label("Privacy Vault", systemImage: "lock.shield")
                    }

                    NavigationLink {
                        ReportGeneratorView(persistence: persistence)
                    } label: {
                        Label("Report Generator", systemImage: "doc.richtext")
                    }

                    NavigationLink {
                        SafetyInfoView(settings: settings)
                    } label: {
                        Label("Safety Center", systemImage: "cross.case")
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
                        Text("Native Apple Frameworks")
                            .font(.subheadline)
                        Text("Built strictly with SwiftUI, SwiftData, Swift Charts, CryptoKit, AVFoundation, AppIntents, and LocalAuthentication. Zero third-party dependencies or tracking SDKs.")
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
