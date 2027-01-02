import SwiftUI

/// Cohesive Explore / Toolkit hub connecting Wellness, Breaks, Journal, Symptoms,
/// Knowledge, Safety, Reports, Calendar, and Global Search.
struct PlatformHubView: View {
    @Bindable var settings: AppSettingsStore
    var liveSession: LiveSessionManager
    var persistence: PersistenceService

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    sectionHeader("Journaling & Tracking")
                    VStack(spacing: 10) {
                        hubLink(title: "Personal Journal", subtitle: "Rich entries, categories, pins, revisions & PDF", icon: "book.pages", color: settings.accentColor) {
                            PersonalJournalView(persistence: persistence)
                        }
                        hubLink(title: "Symptom Journal", subtitle: "Timestamped observations, severity & charts", icon: "waveform.path.ecg", color: AppTheme.caution) {
                            SymptomJournalView(persistence: persistence)
                        }
                        hubLink(title: "Break Tracker", subtitle: "Neutral break log, reflections & sleep notes", icon: "pause.circle", color: AppTheme.secondaryAccent) {
                            BreakTrackerView(persistence: persistence)
                        }
                        hubLink(title: "Interactive Calendar", subtitle: "Monthly session calendar & date-targeted logging", icon: "calendar", color: settings.accentColor) {
                            CalendarView(settings: settings, liveSession: liveSession, persistence: persistence)
                        }
                    }

                    sectionHeader("Wellness & Comfort")
                    VStack(spacing: 10) {
                        hubLink(title: "Wellness Center", subtitle: "Mood, stress, sleep journal & hydration", icon: "heart.text.square", color: AppTheme.secondaryAccent) {
                            WellnessCenterView(settings: settings, persistence: persistence)
                        }
                        hubLink(title: "Focus & Comfort Toolkit", subtitle: "Breathing, 5-senses grounding, calm audio & timer", icon: "wind", color: settings.accentColor) {
                            ComfortToolkitView(settings: settings, persistence: persistence)
                        }
                    }

                    sectionHeader("Education & Safety")
                    VStack(spacing: 10) {
                        hubLink(title: "Cannabis Knowledge Center", subtitle: "Searchable neutral encyclopedia with uncertainty notes", icon: "books.vertical", color: AppTheme.secondaryAccent) {
                            KnowledgeCenterView()
                        }
                        hubLink(title: "Safety Center", subtitle: "911, Poison Control, trusted contact & emergency card", icon: "cross.case.fill", color: AppTheme.caution) {
                            SafetyInfoView(settings: settings)
                        }
                    }

                    sectionHeader("Utilities")
                    VStack(spacing: 10) {
                        hubLink(title: "Global Search", subtitle: "Search sessions, notes, symptoms, breaks & articles", icon: "magnifyingglass", color: settings.accentColor) {
                            GlobalSearchView(settings: settings)
                        }
                        hubLink(title: "Report Generator", subtitle: "Preview and export PDF, CSV, and JSON summaries", icon: "doc.richtext", color: AppTheme.secondaryAccent) {
                            ReportGeneratorView(persistence: persistence)
                        }
                    }
                }
                .padding(AppTheme.screenPadding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Tools & Hub")
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.caption2.weight(.semibold))
            .tracking(0.8)
            .foregroundStyle(AppTheme.textTertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 4)
    }

    private func hubLink<Destination: View>(
        title: String,
        subtitle: String,
        icon: String,
        color: Color,
        @ViewBuilder destination: () -> Destination
    ) -> some View {
        NavigationLink(destination: destination) {
            CardView {
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundStyle(color)
                        .frame(width: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }
        }
    }
}
