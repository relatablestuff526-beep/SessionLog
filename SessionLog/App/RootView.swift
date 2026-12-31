import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case dashboard
    case logSession
    case history
}

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: AppTab = .dashboard
    @State private var lockManager = PrivacyLockManager()
    @State private var liveSession = LiveSessionManager()

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                DashboardView(
                    lockManager: lockManager,
                    liveSession: liveSession,
                    onLogSessionTapped: {
                        selectedTab = .logSession
                    }
                )
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2")
                }
                .tag(AppTab.dashboard)

                LogSessionView(
                    liveSession: liveSession,
                    onSaved: {
                        selectedTab = .history
                    }
                )
                .tabItem {
                    Label("Log Session", systemImage: "plus.circle")
                }
                .tag(AppTab.logSession)

                HistoryView()
                    .tabItem {
                        Label("History", systemImage: "clock.arrow.circlepath")
                    }
                    .tag(AppTab.history)
            }
            .tint(AppTheme.accent)
            .preferredColorScheme(.dark)

            if lockManager.shouldShowLockScreen {
                LockOverlayView(lockManager: lockManager)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: lockManager.shouldShowLockScreen)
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
            liveSession.restoreActiveSession(in: modelContext)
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
