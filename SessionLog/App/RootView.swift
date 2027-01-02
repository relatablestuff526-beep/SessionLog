import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case home
    case history
    case hub
    case insights
    case settings
}

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    let persistence: PersistenceService
    @State private var selectedTab: AppTab = .home
    @State private var lockManager = PrivacyLockManager()
    @State private var liveSession: LiveSessionManager
    @State private var settings = AppSettingsStore()
    @State private var showPrivacyVeil = false

    init(persistence: PersistenceService = PersistenceService()) {
        self.persistence = persistence
        _liveSession = State(initialValue: LiveSessionManager(persistence: persistence))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                DashboardView(
                    lockManager: lockManager,
                    liveSession: liveSession,
                    settings: settings,
                    persistence: persistence,
                    onOpenSettings: { selectedTab = .settings },
                    onOpenInsights: { selectedTab = .insights },
                    onOpenHistory: { selectedTab = .history }
                )
                .safeAreaInset(edge: .bottom) { bannerSpacer }
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)

                HistoryView(
                    liveSession: liveSession,
                    persistence: persistence
                )
                .safeAreaInset(edge: .bottom) { bannerSpacer }
                .tabItem { Label("History", systemImage: "clock.arrow.circlepath") }
                .tag(AppTab.history)

                PlatformHubView(
                    settings: settings,
                    liveSession: liveSession,
                    persistence: persistence
                )
                .safeAreaInset(edge: .bottom) { bannerSpacer }
                .tabItem { Label("Tools", systemImage: "square.grid.2x2") }
                .tag(AppTab.hub)

                AnalyticsView()
                    .safeAreaInset(edge: .bottom) { bannerSpacer }
                    .tabItem { Label("Insights", systemImage: "chart.bar") }
                    .tag(AppTab.insights)

                SettingsView(
                    settings: settings,
                    lockManager: lockManager,
                    liveSession: liveSession,
                    persistence: persistence
                )
                .safeAreaInset(edge: .bottom) { bannerSpacer }
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .tag(AppTab.settings)
            }
            .tint(settings.accentColor)
            .preferredColorScheme(settings.appearanceMode.colorScheme)

            if liveSession.hasActiveOrPausedSession && !lockManager.shouldShowLockScreen {
                ActiveSessionBanner(
                    liveSession: liveSession,
                    showTenths: settings.stopwatchShowTenths
                )
                .padding(.bottom, 52)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if showPrivacyVeil && settings.hideSensitiveContent && !lockManager.shouldShowLockScreen {
                ZStack {
                    AppTheme.background.ignoresSafeArea()
                    VStack(spacing: 10) {
                        Image(systemName: "eye.slash.fill")
                            .font(.largeTitle)
                            .foregroundStyle(settings.accentColor)
                        Text("SessionLog")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                }
                .transition(.opacity)
            }

            if lockManager.shouldShowLockScreen {
                LockOverlayView(lockManager: lockManager, settings: settings)
                    .transition(.opacity)
            }
        }
        .animation(settings.reducedAnimations ? nil : .easeInOut(duration: 0.2), value: lockManager.shouldShowLockScreen)
        .animation(settings.reducedAnimations ? nil : .easeInOut(duration: 0.2), value: liveSession.hasActiveOrPausedSession)
        .fullScreenCover(
            isPresented: $liveSession.isPresentingActiveSession,
            onDismiss: {
                liveSession.presentPendingSummaryIfNeeded()
            }
        ) {
            ActiveSessionView(
                liveSession: liveSession,
                showTenths: settings.stopwatchShowTenths
            )
        }
        .sheet(isPresented: $liveSession.isPresentingSummary, onDismiss: {
            liveSession.dismissSummary()
        }) {
            if let entry = liveSession.lastCompletedEntry {
                SessionSummaryView(
                    entry: entry,
                    persistence: persistence
                ) {
                    selectedTab = .history
                }
            }
        }
        .alert(
            "Unable to Save",
            isPresented: Binding(
                get: { persistence.lastErrorMessage != nil },
                set: { if !$0 { persistence.clearError() } }
            )
        ) {
            Button("OK", role: .cancel) {
                persistence.clearError()
            }
        } message: {
            Text(persistence.lastErrorMessage ?? "An unexpected storage error occurred.")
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
            case .inactive:
                persistence.saveIfNeeded(modelContext, action: "save pending changes")
                if settings.hideSensitiveContent {
                    showPrivacyVeil = true
                }
            case .background:
                persistence.saveIfNeeded(modelContext, action: "save before backgrounding")
                lockManager.handleBackgrounded(timeout: settings.autoLockTimeout)
                if settings.hideSensitiveContent {
                    showPrivacyVeil = true
                }
            case .active:
                showPrivacyVeil = false
                lockManager.handleForegrounded(timeout: settings.autoLockTimeout)
                liveSession.recalculateForForeground()
            default:
                break
            }
        }
    }

    @ViewBuilder
    private var bannerSpacer: some View {
        if liveSession.hasActiveOrPausedSession && !lockManager.shouldShowLockScreen {
            Color.clear.frame(height: 48)
        }
    }
}
