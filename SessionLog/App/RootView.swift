import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case home
    case history
    case calendar
    case insights
    case settings
}

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: AppTab = .home
    @State private var lockManager = PrivacyLockManager()
    @State private var liveSession = LiveSessionManager()
    @State private var settings = AppSettingsStore()

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                DashboardView(
                    lockManager: lockManager,
                    liveSession: liveSession,
                    settings: settings,
                    onOpenSettings: { selectedTab = .settings },
                    onOpenInsights: { selectedTab = .insights },
                    onOpenHistory: { selectedTab = .history }
                )
                .tabItem {
                    Label("Home", systemImage: "house")
                }
                .tag(AppTab.home)

                HistoryView()
                    .tabItem {
                        Label("History", systemImage: "clock.arrow.circlepath")
                    }
                    .tag(AppTab.history)

                CalendarView(settings: settings)
                    .tabItem {
                        Label("Calendar", systemImage: "calendar")
                    }
                    .tag(AppTab.calendar)

                AnalyticsView()
                    .tabItem {
                        Label("Insights", systemImage: "chart.bar")
                    }
                    .tag(AppTab.insights)

                SettingsView(settings: settings, lockManager: lockManager)
                    .tabItem {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .tag(AppTab.settings)
            }
            .tint(settings.accentColor)
            .preferredColorScheme(settings.appearanceMode.colorScheme)

            if liveSession.hasActiveOrPausedSession && !lockManager.shouldShowLockScreen {
                ActiveSessionBanner(
                    liveSession: liveSession,
                    showTenths: settings.stopwatchShowTenths
                )
                .padding(.bottom, 56)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if lockManager.shouldShowLockScreen {
                LockOverlayView(lockManager: lockManager)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: lockManager.shouldShowLockScreen)
        .animation(.easeInOut(duration: 0.2), value: liveSession.hasActiveOrPausedSession)
        .fullScreenCover(isPresented: $liveSession.isPresentingActiveSession) {
            ActiveSessionView(liveSession: liveSession)
        }
        .sheet(isPresented: $liveSession.isPresentingSummary, onDismiss: {
            liveSession.dismissSummary()
        }) {
            if let entry = liveSession.lastCompletedEntry {
                SessionSummaryView(entry: entry) {
                    selectedTab = .history
                }
            }
        }
        .onAppear {
            liveSession.hapticsEnabled = settings.hapticsEnabled
            liveSession.restoreActiveSession(in: modelContext)
        }
        .onChange(of: settings.hapticsEnabled) { _, newValue in
            liveSession.hapticsEnabled = newValue
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                lockManager.lockIfEnabled()
            case .active:
                liveSession.recalculateForForeground()
            default:
                break
            }
        }
    }
}
