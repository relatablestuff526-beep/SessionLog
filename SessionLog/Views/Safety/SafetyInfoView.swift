import SwiftUI

struct SafetyInfoView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                CardView {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Harm-Reduction Information", systemImage: "cross.case")
                            .font(.headline)
                            .foregroundStyle(AppTheme.secondaryAccent)

                        Text("SessionLog is a private, retrospective recordkeeping tool. It does not provide medical advice, diagnoses, or recommendations about substance use.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                safetyPointCard(
                    icon: "heart.text.square",
                    title: "Effects on Body and Mind",
                    body: "Cannabis can affect heart rate, coordination, judgment, and anxiety. Individual responses vary widely and can change over time."
                )

                safetyPointCard(
                    icon: "exclamationmark.triangle",
                    title: "Combining Substances",
                    body: "Combining cannabis with caffeine or other substances may produce unpredictable effects, including heightened heart rate or anxiety."
                )

                safetyPointCard(
                    icon: "waveform.path.ecg",
                    title: "Symptoms Not to Dismiss",
                    body: "A racing heart, chest discomfort, difficulty breathing, fainting, or severe confusion should not be dismissed."
                )

                CardView {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("When to Seek Urgent Care", systemImage: "phone.badge.plus")
                            .font(.headline)
                            .foregroundStyle(AppTheme.caution)

                        Text("Emergency symptoms require urgent medical attention. Logging symptoms in this app is not a substitute for professional medical care or emergency services.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Safety & Harm Reduction")
        .navigationBarTitleDisplayMode(.large)
    }

    private func safetyPointCard(icon: String, title: String, body: String) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                Label(title, systemImage: icon)
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                Text(body)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }
}
