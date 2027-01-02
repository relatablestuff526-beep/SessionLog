import SwiftData
import SwiftUI

struct SessionDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let entry: SessionEntry
    var persistence: PersistenceService = PersistenceService()

    @State private var showEditSheet = false
    @State private var showDeleteConfirmation = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerCard
                SessionTimelineView(entry: entry)

                if !entry.symptoms.isEmpty {
                    symptomsCard
                }

                if entry.preMood != nil || entry.postMood != nil {
                    moodShiftCard
                }

                if entry.hasEnhancedContext {
                    enhancedContextCard
                }

                if let exposure = entry.exposureNotes {
                    textSectionCard(title: "Exposure Notes", content: exposure)
                }

                if let notes = entry.additionalNotes {
                    textSectionCard(title: "Additional Notes", content: notes)
                }
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Session Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        showEditSheet = true
                    } label: {
                        Label("Edit Entry", systemImage: "pencil")
                    }
                    ShareLink(item: entry.formattedShareSummary()) {
                        Label("Share Summary", systemImage: "square.and.arrow.up")
                    }
                    Divider()
                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Delete Entry", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .accessibilityLabel("Session options")
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            LogSessionView(
                entryToEdit: entry,
                persistence: persistence,
                isPresentedModally: true
            )
        }
        .confirmationDialog(
            "Delete this session entry?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                modelContext.delete(entry)
                if persistence.save(modelContext, action: "delete session") {
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This entry and its timeline will be permanently removed from your device.")
        }
    }

    private var headerCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.timestamp, style: .date)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(entry.effectiveStartDate, style: .time)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(entry.subjectiveIntensity)/10")
                            .font(.title2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(AppTheme.accent)
                        Text("Subjective")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }

                Divider().overlay(AppTheme.separator)

                HStack(spacing: 24) {
                    if let duration = entry.formattedDuration {
                        detailMetric(title: "Duration", value: duration)
                    }
                    if let hits = entry.hitCount {
                        detailMetric(title: "Hits", value: "\(hits)")
                    }
                    if let blinkers = entry.blinkerCount {
                        detailMetric(title: "Blinkers", value: "\(blinkers)")
                    }
                }

                if !entry.tags.isEmpty {
                    FlowLayout(spacing: 6) {
                        ForEach(entry.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(AppTheme.secondaryAccent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(AppTheme.secondaryAccentMuted, in: Capsule())
                        }
                    }
                }
            }
        }
    }

    private var moodShiftCard: some View {
        CardView {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Before")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textTertiary)
                    Text(entry.preMood ?? "—")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                }
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textTertiary)
                    .accessibilityHidden(true)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("After")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textTertiary)
                    Text(entry.postMood ?? "—")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
        }
    }

    private var symptomsCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Recorded Symptoms")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                FlowLayout(spacing: 8) {
                    ForEach(entry.symptoms) { symptom in
                        SymptomBadge(symptom: symptom)
                    }
                }

                if entry.hasSevereSymptoms {
                    Text("If you are experiencing severe symptoms such as chest discomfort, racing heart, shortness of breath, or confusion, consider seeking appropriate medical guidance.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.caution)
                        .padding(.top, 4)
                }
            }
        }
    }

    private var enhancedContextCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Journal Context")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                if let preStress = entry.preStressLevel {
                    contextRow(label: "Before Stress", value: "\(preStress)/10")
                }
                if let preNotes = entry.preWellbeingNotes {
                    contextRow(label: "Wellbeing Notes", value: preNotes)
                }
                if let postExp = entry.postExperience {
                    contextRow(label: "Experience", value: postExp)
                }
                if let postObs = entry.postObservations {
                    contextRow(label: "Observations", value: postObs)
                }
                if let env = entry.environment {
                    contextRow(label: "Environment", value: env)
                }
                if let act = entry.generalActivity {
                    contextRow(label: "Activity", value: act)
                }
            }
        }
    }

    private func textSectionCard(title: String, content: String) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Text(content)
                    .font(.body)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }

    private func contextRow(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundStyle(AppTheme.textTertiary)
            Text(value)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private func detailMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.textTertiary)
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
        }
    }
}

/// Simple horizontal wrapping layout for symptom badges and tags.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth, currentX > 0 {
                currentX = 0
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: currentY + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > bounds.maxX, currentX > bounds.minX {
                currentX = bounds.minX
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: currentX, y: currentY), proposal: .unspecified)
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
