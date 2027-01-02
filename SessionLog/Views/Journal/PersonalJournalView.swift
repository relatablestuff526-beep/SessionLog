import SwiftData
import SwiftUI

struct PersonalJournalView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \JournalNote.timestamp, order: .reverse) private var notes: [JournalNote]
    var persistence: PersistenceService = PersistenceService()

    @State private var searchText = ""
    @State private var selectedCategory = "All"
    @State private var showNewSheet = false
    @State private var editingNote: JournalNote?
    @State private var pdfURL: URL?
    @State private var showSharePDF = false

    private var categories: [String] {
        var set = Set(JournalNote.defaultCategories)
        notes.forEach { set.insert($0.category) }
        return ["All"] + set.sorted()
    }

    private var filteredNotes: [JournalNote] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return notes
            .filter { note in
                let catOK = selectedCategory == "All" || note.category == selectedCategory
                let queryOK = q.isEmpty ||
                    note.title.lowercased().contains(q) ||
                    note.body.lowercased().contains(q) ||
                    (note.tagsCSV?.lowercased().contains(q) == true)
                return catOK && queryOK
            }
            .sorted { lhs, rhs in
                if lhs.isPinned != rhs.isPinned { return lhs.isPinned }
                return lhs.timestamp > rhs.timestamp
            }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categories, id: \.self) { cat in
                            Button {
                                selectedCategory = cat
                            } label: {
                                Text(cat)
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(selectedCategory == cat ? AppTheme.accentMuted : AppTheme.surface)
                                    )
                                    .foregroundStyle(selectedCategory == cat ? AppTheme.accent : AppTheme.textSecondary)
                            }
                        }
                    }
                }

                if filteredNotes.isEmpty {
                    CardView {
                        Text("No journal entries yet. Tap + to write a reflection, wellbeing note, or personal observation.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                } else {
                    ForEach(filteredNotes) { note in
                        CardView {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    if note.isPinned {
                                        Image(systemName: "pin.fill")
                                            .font(.caption2)
                                            .foregroundStyle(AppTheme.accent)
                                    }
                                    Text(note.category.uppercased())
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(AppTheme.secondaryAccent)
                                    Spacer()
                                    Text(note.timestamp.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption2)
                                        .foregroundStyle(AppTheme.textTertiary)
                                }

                                if !note.title.isEmpty {
                                    Text(note.title)
                                        .font(.headline)
                                        .foregroundStyle(AppTheme.textPrimary)
                                }

                                Text(note.body)
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.textSecondary)

                                if !note.tags.isEmpty {
                                    FlowLayout(spacing: 6) {
                                        ForEach(note.tags, id: \.self) { tag in
                                            Text(tag)
                                                .font(.caption2)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 3)
                                                .background(AppTheme.secondaryAccentMuted, in: Capsule())
                                                .foregroundStyle(AppTheme.secondaryAccent)
                                        }
                                    }
                                }

                                HStack(spacing: 14) {
                                    Button(note.isPinned ? "Unpin" : "Pin") {
                                        note.isPinned.toggle()
                                        note.updatedAt = Date()
                                        persistence.save(modelContext, action: "pin journal note")
                                    }
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.secondaryAccent)

                                    Button("Edit") {
                                        editingNote = note
                                    }
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.accent)

                                    if !note.revisions.isEmpty {
                                        Text("\(note.revisions.count) rev")
                                            .font(.caption2)
                                            .foregroundStyle(AppTheme.textTertiary)
                                    }

                                    Spacer()

                                    Button("Delete", role: .destructive) {
                                        modelContext.delete(note)
                                        persistence.save(modelContext, action: "delete journal note")
                                    }
                                    .font(.caption)
                                }
                                .padding(.top, 4)
                            }
                        }
                    }
                }
            }
            .padding(AppTheme.screenPadding)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Personal Journal")
        .searchable(text: $searchText, prompt: "Search journal notes or tags")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    if !notes.isEmpty {
                        Button {
                            exportJournalPDF()
                        } label: {
                            Image(systemName: "doc.richtext")
                                .accessibilityLabel("Export journal as PDF")
                        }
                    }
                    Button {
                        showNewSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .accessibilityLabel("New journal entry")
                    }
                }
            }
        }
        .sheet(isPresented: $showNewSheet) {
            JournalEditorSheet(persistence: persistence)
        }
        .sheet(item: $editingNote) { note in
            JournalEditorSheet(existing: note, persistence: persistence)
        }
        .sheet(isPresented: $showSharePDF) {
            if let pdfURL {
                ActivityShareSheet(items: [pdfURL])
            }
        }
    }

    private func exportJournalPDF() {
        if let payload = try? ReportGeneratorService.buildPayload(
            kind: .journal,
            sessions: [],
            notes: notes,
            symptoms: [],
            breaks: [],
            wellness: [],
            sleep: []
        ),
           let url = try? ReportGeneratorService.exportFile(payload: payload, format: .pdf) {
            pdfURL = url
            showSharePDF = true
        }
    }
}

private struct JournalEditorSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var existing: JournalNote?
    var persistence: PersistenceService

    @State private var title: String
    @State private var bodyText: String
    @State private var category: String
    @State private var tagsInput: String
    @State private var isPinned: Bool

    init(existing: JournalNote? = nil, persistence: PersistenceService) {
        self.existing = existing
        self.persistence = persistence
        _title = State(initialValue: existing?.title ?? "")
        _bodyText = State(initialValue: existing?.body ?? "")
        _category = State(initialValue: existing?.category ?? "Reflection")
        _tagsInput = State(initialValue: existing?.tags.joined(separator: ", ") ?? "")
        _isPinned = State(initialValue: existing?.isPinned ?? false)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Entry") {
                    TextField("Title", text: $title)
                    Picker("Category", selection: $category) {
                        ForEach(JournalNote.defaultCategories, id: \.self) { cat in
                            Text(cat).tag(cat)
                        }
                    }
                    Toggle("Pin to Top", isOn: $isPinned)
                        .tint(AppTheme.accent)
                    TextField("Tags (comma-separated)", text: $tagsInput)
                }
                .listRowBackground(AppTheme.surface)

                Section("Journal Body") {
                    TextField("Write your thoughts…", text: $bodyText, axis: .vertical)
                        .lineLimit(6...14)
                }
                .listRowBackground(AppTheme.surface)

                if let existing, !existing.revisions.isEmpty {
                    Section("Revision History (\(existing.revisions.count))") {
                        ForEach(existing.revisions.reversed()) { rev in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(rev.timestamp.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textTertiary)
                                Text(rev.title)
                                    .font(.caption.weight(.semibold))
                                Text(rev.body)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                    .lineLimit(3)
                            }
                        }
                    }
                    .listRowBackground(AppTheme.surface)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle(existing == nil ? "New Journal Entry" : "Edit Journal Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let tags = SessionEntry.decodeTags(tagsInput)
                        if let existing {
                            existing.recordRevisionBeforeUpdate(newTitle: title, newBody: bodyText)
                            existing.category = category
                            existing.isPinned = isPinned
                            existing.tags = tags
                        } else {
                            let note = JournalNote(
                                title: title,
                                body: bodyText,
                                category: category,
                                tags: tags,
                                isPinned: isPinned
                            )
                            modelContext.insert(note)
                        }
                        persistence.save(modelContext, action: "save journal note")
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
