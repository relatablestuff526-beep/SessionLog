import SwiftUI

struct LockOverlayView: View {
    @Bindable var lockManager: PrivacyLockManager

    var body: some View {
        ZStack {
            AppTheme.background
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(AppTheme.accent)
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
                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                        .foregroundStyle(Color.white)
                }
                .padding(.horizontal, 32)
                .accessibilityHint("Prompts for Face ID or device passcode")
            }
            .padding()
        }
    }
}
