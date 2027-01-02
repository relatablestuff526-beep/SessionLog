import SwiftUI

struct LockOverlayView: View {
    @Bindable var lockManager: PrivacyLockManager
    var settings: AppSettingsStore = AppSettingsStore()
    @State private var showEmergencySafety = false

    var body: some View {
        ZStack {
            AppTheme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Spacer()

                Image(systemName: "lock.shield")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(settings.accentColor)
                    .accessibilityHidden(true)

                VStack(spacing: 6) {
                    Text("SessionLog is Locked")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("Authenticate to access your private on-device journal.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }

                if let message = lockManager.lastErrorMessage {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.caution)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Button {
                    Task {
                        await lockManager.unlock()
                    }
                } label: {
                    Label("Unlock Journal", systemImage: "faceid")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(settings.accentColor, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                        .foregroundStyle(Color.white)
                }
                .padding(.horizontal, 32)
                .accessibilityHint("Prompts for Face ID or device passcode")

                Spacer()

                Button {
                    showEmergencySafety = true
                } label: {
                    Label("Emergency & Safety Information", systemImage: "cross.case.fill")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.caution)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(AppTheme.cautionMuted, in: Capsule())
                }
                .padding(.bottom, 24)
                .accessibilityHint("Opens emergency contacts and safety guidance without unlocking")
            }
            .padding()
        }
        .sheet(isPresented: $showEmergencySafety) {
            NavigationStack {
                SafetyInfoView(settings: settings, isUnauthenticatedAccess: true)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { showEmergencySafety = false }
                        }
                    }
            }
        }
    }
}
