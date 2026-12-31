import SwiftUI

enum AppTab: Hashable {
    case dashboard
    case logSession
    case history
}

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: AppTab = .dashboard
    @State private var lockManager = PrivacyLockManager()

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                DashboardView(lockManager: lockManager) {
                    selectedTab = .logSession
                }
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2")
                }
                .tag(AppTab.dashboard)

                LogSessionView {
                    selectedTab = .history
                }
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
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background {
                lockManager.lockIfEnabled()
            }
        }
    }
}
