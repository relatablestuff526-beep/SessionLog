import Foundation

enum SearchScope: String, CaseIterable, Identifiable {
    case all = "All"
    case sessions = "Sessions"
    case journal = "Journal"
    case symptoms = "Symptoms"
    case breaks = "Breaks"
    case timeline = "Timeline"
    case knowledge = "Knowledge"

    var id: String { rawValue }
}

struct SearchResultItem: Identifiable, Equatable {
    let id: String
    let scope: SearchScope
    let title: String
    let subtitle: String
    let date: Date?
    let systemImage: String
}

/// Fast unified local search across all SessionLog entities and educational articles.
enum GlobalSearchService {
    static func search(
        query: String,
        scope: SearchScope = .all,
        newestFirst: Bool = true,
        sessions: [SessionEntry],
        notes: [JournalNote],
        symptoms: [SymptomEntry],
        breaks: [BreakRecord],
        articles: [KnowledgeArticle] = KnowledgeRepository.articles
    ) -> [SearchResultItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }

        var results: [SearchResultItem] = []

        if scope == .all || scope == .sessions {
            for s in sessions {
                let haystack = [
                    s.exposureNotes, s.additionalNotes, s.preMood, s.postMood,
                    s.environment, s.generalActivity, s.tagsCSV,
                    s.symptoms.map(\.displayName).joined(separator: " ")
                ].compactMap { $0?.lowercased() }.joined(separator: " ")

                if haystack.contains(q) {
                    results.append(SearchResultItem(
                        id: "session:\(s.id.uuidString)",
                        scope: .sessions,
                        title: "Session • \(s.timestamp.formatted(date: .abbreviated, time: .shortened))",
                        subtitle: "Intensity \(s.subjectiveIntensity)/10 \(s.tags.isEmpty ? "" : "• " + s.tags.joined(separator: ", "))",
                        date: s.timestamp,
                        systemImage: "clock.arrow.circlepath"
                    ))
                }
            }
        }

        if scope == .all || scope == .timeline {
            for s in sessions {
                for event in s.sortedTimelineEvents {
                    let text = "\(event.eventType.displayName) \(event.detail ?? "")".lowercased()
                    if text.contains(q) {
                        results.append(SearchResultItem(
                            id: "timeline:\(event.id.uuidString)",
                            scope: .timeline,
                            title: event.eventType.displayName,
                            subtitle: event.detail ?? event.timestamp.formatted(date: .abbreviated, time: .shortened),
                            date: event.timestamp,
                            systemImage: event.eventType.systemImage
                        ))
                    }
                }
            }
        }

        if scope == .all || scope == .journal {
            for note in notes {
                let haystack = "\(note.title) \(note.body) \(note.category) \(note.tagsCSV ?? "")".lowercased()
                if haystack.contains(q) {
                    results.append(SearchResultItem(
                        id: "journal:\(note.id.uuidString)",
                        scope: .journal,
                        title: note.title.isEmpty ? note.category : note.title,
                        subtitle: String(note.body.prefix(90)),
                        date: note.timestamp,
                        systemImage: "book.pages"
                    ))
                }
            }
        }

        if scope == .all || scope == .symptoms {
            for sym in symptoms {
                let haystack = "\(sym.displayName) \(sym.notes ?? "")".lowercased()
                if haystack.contains(q) {
                    results.append(SearchResultItem(
                        id: "symptom:\(sym.id.uuidString)",
                        scope: .symptoms,
                        title: "\(sym.displayName) (\(sym.severity)/10)",
                        subtitle: sym.notes ?? sym.timestamp.formatted(date: .abbreviated, time: .shortened),
                        date: sym.timestamp,
                        systemImage: "waveform.path.ecg"
                    ))
                }
            }
        }

        if scope == .all || scope == .breaks {
            for b in breaks {
                let haystack = [b.reasons, b.moodObservation, b.sleepObservation, b.reflections, b.notes]
                    .compactMap { $0?.lowercased() }
                    .joined(separator: " ")
                if haystack.contains(q) {
                    results.append(SearchResultItem(
                        id: "break:\(b.id.uuidString)",
                        scope: .breaks,
                        title: "Break • \(b.startDate.formatted(date: .abbreviated, time: .omitted))",
                        subtitle: b.reasons ?? b.formattedDuration(),
                        date: b.startDate,
                        systemImage: "pause.circle"
                    ))
                }
            }
        }

        if scope == .all || scope == .knowledge {
            for article in articles {
                let haystack = "\(article.title) \(article.category) \(article.summary) \(article.body)".lowercased()
                if haystack.contains(q) {
                    results.append(SearchResultItem(
                        id: "knowledge:\(article.id)",
                        scope: .knowledge,
                        title: article.title,
                        subtitle: article.summary,
                        date: nil,
                        systemImage: "book.closed"
                    ))
                }
            }
        }

        return results.sorted { lhs, rhs in
            let lDate = lhs.date ?? .distantPast
            let rDate = rhs.date ?? .distantPast
            return newestFirst ? lDate > rDate : lDate < rDate
        }
    }
}
