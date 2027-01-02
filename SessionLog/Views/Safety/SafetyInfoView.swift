import SwiftUI

struct SafetyInfoView: View {
    @Environment(\.openURL) private var openURL
    var settings: AppSettingsStore = AppSettingsStore()
    var isUnauthenticatedAccess: Bool = false

    @State private var showEditEmergencyCard = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                emergencyShortcutsCard
                trustedContactAndCardSection

                CardView {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Harm-Reduction Information", systemImage: "cross.case")
                            .font(.headline)
                            .foregroundStyle(AppTheme.secondaryAccent)

                        Text("SessionLog is a neutral personal journal and educational tool. It cannot diagnose, treat, or safely manage a medical emergency. Logging symptoms is never a substitute for medical care.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }

                safetyPointCard(
                    icon: "exclamationmark.triangle",
                    title: "Emergency Warning Signs",
                    body: "Seek urgent medical attention for severe chest pain or discomfort, difficulty breathing, fainting, persistent rapid heartbeat, seizures, or severe confusion/hallucinations."
                )

                safetyPointCard(
                    icon: "heart.text.square",
                    title: "Effects on Body and Mind",
                    body: "Cannabis can affect heart rate, blood pressure, coordination, judgment, and anxiety. Individual responses vary widely and can change over time."
                )

                safetyPointCard(
                    icon: "pills",
                    title: "Medication Interactions & Substance Mixing",
                    body: "Combining cannabis with alcohol, sedatives, stimulants/caffeine, blood thinners, or other prescription medications can produce unpredictable effects. Consult a pharmacist or clinician."
                )
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Safety Center")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showEditEmergencyCard) {
            EmergencyCardEditorSheet(settings: settings)
        }
    }

    private var emergencyShortcutsCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Label("Urgent Assistance", systemImage: "phone.badge.plus")
                    .font(.headline)
                    .foregroundStyle(AppTheme.caution)

                Text("If you or someone near you is experiencing severe symptoms, contact emergency services immediately.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)

                HStack(spacing: 10) {
                    Button {
                        if let url = URL(string: "tel://911") { openURL(url) }
                    } label: {
                        Label("Call 911", systemImage: "phone.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AppTheme.destructive, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                            .foregroundStyle(Color.white)
                    }

                    Button {
                        if let url = URL(string: "tel://18002221222") { openURL(url) }
                    } label: {
                        Label("Poison Control", systemImage: "cross.vial")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AppTheme.cautionMuted, in: RoundedRectangle(cornerRadius: AppTheme.smallCornerRadius, style: .continuous))
                            .foregroundStyle(AppTheme.caution)
                    }
                }

                Text("US Poison Control: 1-800-222-1222 (24/7, free, confidential). Outside the US, contact your local emergency number.")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textTertiary)
            }
        }
    }

    private var trustedContactAndCardSection: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Trusted Contact & Emergency Card", systemImage: "person.text.rectangle")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    if !isUnauthenticatedAccess {
                        Button("Edit") {
                            showEditEmergencyCard = true
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.accent)
                    }
                }

                if !settings.trustedContactPhone.isEmpty {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(settings.trustedContactName.isEmpty ? "Trusted Contact / Adult" : settings.trustedContactName)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(settings.trustedContactPhone)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        Spacer()
                        Button {
                            let digits = settings.trustedContactPhone.filter { $0.isNumber || $0 == "+" }
                            if let url = URL(string: "tel://\(digits)") { openURL(url) }
                        } label: {
                            Label("Call", systemImage: "phone.fill")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(AppTheme.accentMuted, in: Capsule())
                                .foregroundStyle(AppTheme.accent)
                        }
                    }
                } else {
                    Text("Add a trusted contact or trusted adult and optional emergency info (allergies, medications) for quick access.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                if !settings.emergencyAllergies.isEmpty || !settings.emergencyMedications.isEmpty || !settings.emergencyNotes.isEmpty {
                    Divider().overlay(AppTheme.separator)
                    if !settings.emergencyAllergies.isEmpty {
                        infoLine(label: "Allergies", value: settings.emergencyAllergies)
                    }
                    if !settings.emergencyMedications.isEmpty {
                        infoLine(label: "Medications", value: settings.emergencyMedications)
                    }
                    if !settings.emergencyNotes.isEmpty {
                        infoLine(label: "Notes", value: settings.emergencyNotes)
                    }
                }
            }
        }
    }

    private func infoLine(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textTertiary)
            Text(value)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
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

private struct EmergencyCardEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var settings: AppSettingsStore

    var body: some View {
        NavigationStack {
            Form {
                Section("Trusted Contact / Adult") {
                    TextField("Name", text: $settings.trustedContactName)
                    TextField("Phone number", text: $settings.trustedContactPhone)
                        .keyboardType(.phonePad)
                }
                .listRowBackground(AppTheme.surface)

                Section("Emergency Information Card") {
                    TextField("Allergies (optional)", text: $settings.emergencyAllergies, axis: .vertical)
                    TextField("Current medications (optional)", text: $settings.emergencyMedications, axis: .vertical)
                    TextField("Additional notes for responders (optional)", text: $settings.emergencyNotes, axis: .vertical)
                }
                .listRowBackground(AppTheme.surface)
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Emergency Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
