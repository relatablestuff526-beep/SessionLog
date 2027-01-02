import Foundation
import UIKit

enum ReportKind: String, CaseIterable, Identifiable {
    case sessions = "Historical Sessions"
    case journal = "Personal Journal"
    case wellness = "Wellness Summary"
    case symptoms = "Symptom Summary"
    case breaks = "Break History"
    case calendar = "Calendar Summary"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .sessions: return "clock.arrow.circlepath"
        case .journal: return "book.pages"
        case .wellness: return "heart.text.square"
        case .symptoms: return "waveform.path.ecg"
        case .breaks: return "pause.circle"
        case .calendar: return "calendar"
        }
    }
}

enum ReportOutputFormat: String, CaseIterable, Identifiable {
    case pdf = "PDF"
    case csv = "CSV"
    case json = "JSON"

    var id: String { rawValue }
    var fileExtension: String { rawValue.lowercased() }
}

struct ReportPayload {
    let title: String
    let subtitle: String
    let lines: [String]
    let csv: String
    let jsonData: Data
}

/// Generates neutral, self-reported PDF, CSV, and JSON reports with plain-text previews.
enum ReportGeneratorService {
    private static let disclaimer = "Notice: Self-reported retrospective personal journal records only. Not medical measurements, diagnoses, or clinical recommendations."

    static func buildPayload(
        kind: ReportKind,
        sessions: [SessionEntry],
        notes: [JournalNote],
        symptoms: [SymptomEntry],
        breaks: [BreakRecord],
        wellness: [WellnessEntry],
        sleep: [SleepEntry]
    ) throws -> ReportPayload {
        let generatedDate = Date().formatted(date: .abbreviated, time: .shortened)
        let subtitle = "Generated \(generatedDate) • SessionLog 6.0"

        switch kind {
        case .sessions:
            let completed = AnalyticsService.completedEntries(from: sessions).sorted { $0.timestamp > $1.timestamp }
            var lines = ["Total completed sessions: \(completed.count)"]
            for entry in completed {
                let dur = entry.formattedDuration ?? "—"
                let hits = entry.hitCount.map(String.init) ?? "—"
                lines.append("• \(entry.timestamp.formatted(date: .abbreviated, time: .shortened)) | Intensity \(entry.subjectiveIntensity)/10 | Duration \(dur) | Hits \(hits)")
            }
            lines.append("")
            lines.append(disclaimer)
            let csv = ExportService.makeCSV(from: completed)
            let json = try ExportService.makeJSON(from: completed)
            return ReportPayload(title: kind.rawValue, subtitle: subtitle, lines: lines, csv: csv, jsonData: json)

        case .journal:
            let sorted = notes.sorted { $0.timestamp > $1.timestamp }
            var lines = ["Total journal notes: \(sorted.count)"]
            var csvLines = ["id,timestamp,category,title,tags,pinned,body"]
            var jsonItems: [[String: String]] = []
            for note in sorted {
                lines.append("• [\(note.category)] \(note.title) (\(note.timestamp.formatted(date: .abbreviated, time: .shortened)))")
                lines.append("  \(note.body)")
                csvLines.append([
                    note.id.uuidString,
                    ISO8601DateFormatter().string(from: note.timestamp),
                    escape(note.category),
                    escape(note.title),
                    escape(note.tags.joined(separator: "; ")),
                    note.isPinned ? "true" : "false",
                    escape(note.body)
                ].joined(separator: ","))
                jsonItems.append([
                    "id": note.id.uuidString,
                    "timestamp": ISO8601DateFormatter().string(from: note.timestamp),
                    "category": note.category,
                    "title": note.title,
                    "body": note.body
                ])
            }
            lines.append("")
            lines.append(disclaimer)
            let json = try JSONSerialization.data(withJSONObject: jsonItems, options: [.prettyPrinted, .sortedKeys])
            return ReportPayload(title: kind.rawValue, subtitle: subtitle, lines: lines, csv: csvLines.joined(separator: "\n"), jsonData: json)

        case .wellness:
            let sortedW = wellness.sorted { $0.timestamp > $1.timestamp }
            let sortedS = sleep.sorted { $0.date > $1.date }
            var lines = ["Wellness check-ins: \(sortedW.count) | Sleep records: \(sortedS.count)"]
            var csvLines = ["type,date,mood_or_quality,stress_or_hours,hydration_cups,notes"]
            var jsonItems: [[String: String]] = []
            for w in sortedW {
                lines.append("• Check-in \(w.timestamp.formatted(date: .abbreviated, time: .shortened)) | Mood: \(w.mood) | Stress: \(w.stressLevel)/10 | Hydration: \(w.hydrationCups) cups")
                csvLines.append(["wellness", ISO8601DateFormatter().string(from: w.timestamp), escape(w.mood), "\(w.stressLevel)", "\(w.hydrationCups)", escape(w.notes ?? "")].joined(separator: ","))
                jsonItems.append(["type": "wellness", "mood": w.mood, "stress": "\(w.stressLevel)", "hydrationCups": "\(w.hydrationCups)"])
            }
            for s in sortedS {
                lines.append("• Sleep \(s.date.formatted(date: .abbreviated, time: .omitted)) | \(String(format: "%.1f", s.durationHours)) hrs | Quality \(s.qualityRating)/5")
                csvLines.append(["sleep", ISO8601DateFormatter().string(from: s.date), "\(s.qualityRating)", String(format: "%.1f", s.durationHours), "", escape(s.notes ?? "")].joined(separator: ","))
                jsonItems.append(["type": "sleep", "hours": String(format: "%.1f", s.durationHours), "quality": "\(s.qualityRating)"])
            }
            lines.append("")
            lines.append(disclaimer)
            let json = try JSONSerialization.data(withJSONObject: jsonItems, options: [.prettyPrinted, .sortedKeys])
            return ReportPayload(title: kind.rawValue, subtitle: subtitle, lines: lines, csv: csvLines.joined(separator: "\n"), jsonData: json)

        case .symptoms:
            let sorted = symptoms.sorted { $0.timestamp > $1.timestamp }
            var lines = ["Standalone symptom entries: \(sorted.count)"]
            var csvLines = ["id,timestamp,symptom,severity,duration_minutes,notes"]
            var jsonItems: [[String: String]] = []
            for s in sorted {
                let dur = s.durationMinutes.map { "\($0) min" } ?? "—"
                lines.append("• \(s.timestamp.formatted(date: .abbreviated, time: .shortened)) | \(s.displayName) | Severity \(s.severity)/10 | Duration \(dur)")
                csvLines.append([s.id.uuidString, ISO8601DateFormatter().string(from: s.timestamp), escape(s.displayName), "\(s.severity)", s.durationMinutes.map(String.init) ?? "", escape(s.notes ?? "")].joined(separator: ","))
                jsonItems.append(["id": s.id.uuidString, "symptom": s.displayName, "severity": "\(s.severity)", "notes": s.notes ?? ""])
            }
            lines.append("")
            lines.append(disclaimer)
            let json = try JSONSerialization.data(withJSONObject: jsonItems, options: [.prettyPrinted, .sortedKeys])
            return ReportPayload(title: kind.rawValue, subtitle: subtitle, lines: lines, csv: csvLines.joined(separator: "\n"), jsonData: json)

        case .breaks:
            let sorted = breaks.sorted { $0.startDate > $1.startDate }
            var lines = ["Recorded breaks: \(sorted.count)"]
            var csvLines = ["id,start_date,end_date,duration,reasons,mood,sleep,reflections"]
            var jsonItems: [[String: String]] = []
            for b in sorted {
                let status = b.isActive ? "Ongoing" : (b.endDate?.formatted(date: .abbreviated, time: .omitted) ?? "")
                lines.append("• Started \(b.startDate.formatted(date: .abbreviated, time: .omitted)) → \(status) (\(b.formattedDuration()))")
                if let r = b.reasons { lines.append("  Reasons: \(r)") }
                csvLines.append([b.id.uuidString, ISO8601DateFormatter().string(from: b.startDate), b.endDate.map { ISO8601DateFormatter().string(from: $0) } ?? "", b.formattedDuration(), escape(b.reasons ?? ""), escape(b.moodObservation ?? ""), escape(b.sleepObservation ?? ""), escape(b.reflections ?? "")].joined(separator: ","))
                jsonItems.append(["id": b.id.uuidString, "duration": b.formattedDuration(), "reasons": b.reasons ?? ""])
            }
            lines.append("")
            lines.append(disclaimer)
            let json = try JSONSerialization.data(withJSONObject: jsonItems, options: [.prettyPrinted, .sortedKeys])
            return ReportPayload(title: kind.rawValue, subtitle: subtitle, lines: lines, csv: csvLines.joined(separator: "\n"), jsonData: json)

        case .calendar:
            let summary = CalendarService.monthlySummary(for: Date(), from: sessions)
            let lines = [
                "Current month completed sessions: \(summary.sessionCount)",
                "Active logging days: \(summary.activeDays)",
                "Total recorded duration: \(SessionEntry.formatElapsedDuration(summary.totalDurationSeconds))",
                "",
                disclaimer
            ]
            let csv = "sessions,active_days,total_duration_seconds\n\(summary.sessionCount),\(summary.activeDays),\(Int(summary.totalDurationSeconds))"
            let json = try JSONSerialization.data(withJSONObject: [
                "sessions": summary.sessionCount,
                "activeDays": summary.activeDays,
                "totalDurationSeconds": Int(summary.totalDurationSeconds)
            ], options: [.prettyPrinted, .sortedKeys])
            return ReportPayload(title: kind.rawValue, subtitle: subtitle, lines: lines, csv: csv, jsonData: json)
        }
    }

    static func renderPDF(from payload: ReportPayload) -> Data {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
        let margin: CGFloat = 44
        let contentWidth = pageRect.width - (margin * 2)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        return renderer.pdfData { context in
            context.beginPage()
            var y = margin

            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 20, weight: .semibold),
                .foregroundColor: UIColor.label
            ]
            let subtitleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .regular),
                .foregroundColor: UIColor.secondaryLabel
            ]
            let bodyAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .regular),
                .foregroundColor: UIColor.label
            ]

            let titleRect = CGRect(x: margin, y: y, width: contentWidth, height: 28)
            payload.title.draw(in: titleRect, withAttributes: titleAttrs)
            y += 28

            let subRect = CGRect(x: margin, y: y, width: contentWidth, height: 18)
            payload.subtitle.draw(in: subRect, withAttributes: subtitleAttrs)
            y += 26

            for line in payload.lines {
                let text = line as NSString
                let bounding = text.boundingRect(
                    with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: bodyAttrs,
                    context: nil
                )
                let height = max(16, ceil(bounding.height) + 4)
                if y + height > pageRect.height - margin {
                    context.beginPage()
                    y = margin
                }
                text.draw(in: CGRect(x: margin, y: y, width: contentWidth, height: height), withAttributes: bodyAttrs)
                y += height + 2
            }
        }
    }

    static func exportFile(payload: ReportPayload, format: ReportOutputFormat) throws -> URL {
        let slug = payload.title.lowercased().replacingOccurrences(of: " ", with: "-")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SessionLog-\(slug).\(format.fileExtension)")
        switch format {
        case .pdf:
            try renderPDF(from: payload).write(to: url, options: .atomic)
        case .csv:
            try Data(payload.csv.utf8).write(to: url, options: .atomic)
        case .json:
            try payload.jsonData.write(to: url, options: .atomic)
        }
        return url
    }

    private static func escape(_ value: String) -> String {
        let needsQuotes = value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r")
        guard needsQuotes else { return value }
        return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
}
