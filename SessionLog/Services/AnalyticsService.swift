import Foundation

struct WeeklyBucket: Identifiable, Equatable {
    let weekStart: Date
    let label: String
    let count: Int

    var id: Date { weekStart }
}

struct SymptomFrequency: Identifiable, Equatable {
    let symptom: Symptom
    let count: Int

    var id: Symptom { symptom }
}

struct IntensityPoint: Identifiable, Equatable {
    let id: UUID
    let date: Date
    let intensity: Int
}

struct DurationPoint: Identifiable, Equatable {
    let id: UUID
    let date: Date
    let durationMinutes: Int
}

/// Pure, informational analytics calculations over completed local session entries.
enum AnalyticsService {
    static func completedEntries(from entries: [SessionEntry]) -> [SessionEntry] {
        entries.filter { $0.sessionStatus == .completed }
    }

    static func sessionsToday(from entries: [SessionEntry], now: Date = Date(), calendar: Calendar = .current) -> Int {
        completedEntries(from: entries).filter { calendar.isDate($0.timestamp, inSameDayAs: now) }.count
    }

    static func weeklySessionCounts(
        from entries: [SessionEntry],
        weeksBack: Int = 8,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [WeeklyBucket] {
        guard weeksBack > 0 else { return [] }
        let completed = completedEntries(from: entries)

        let currentWeekStart = startOfWeek(for: now, calendar: calendar)
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.dateFormat = "MMM d"

        var buckets: [WeeklyBucket] = []
        for offset in stride(from: weeksBack - 1, through: 0, by: -1) {
            guard let weekStart = calendar.date(byAdding: .weekOfYear, value: -offset, to: currentWeekStart),
                  let weekEnd = calendar.date(byAdding: .weekOfYear, value: 1, to: weekStart) else {
                continue
            }
            let count = completed.filter { $0.timestamp >= weekStart && $0.timestamp < weekEnd }.count
            buckets.append(WeeklyBucket(weekStart: weekStart, label: formatter.string(from: weekStart), count: count))
        }
        return buckets
    }

    static func dailyCountsForCurrentWeek(
        from entries: [SessionEntry],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [(label: String, date: Date, count: Int)] {
        let completed = completedEntries(from: entries)
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.dateFormat = "EEE"

        return (0..<7).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -(6 - offset), to: calendar.startOfDay(for: now)) else {
                return nil
            }
            let count = completed.filter { calendar.isDate($0.timestamp, inSameDayAs: day) }.count
            return (label: formatter.string(from: day), date: day, count: count)
        }
    }

    static func symptomFrequencies(from entries: [SessionEntry], includeNone: Bool = false) -> [SymptomFrequency] {
        var counts: [Symptom: Int] = [:]
        for entry in completedEntries(from: entries) {
            for symptom in entry.symptoms {
                if !includeNone && symptom == .noneNoticed { continue }
                counts[symptom, default: 0] += 1
            }
        }
        return counts
            .map { SymptomFrequency(symptom: $0.key, count: $0.value) }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return lhs.symptom.displayName < rhs.symptom.displayName
            }
    }

    static func intensityHistory(from entries: [SessionEntry]) -> [IntensityPoint] {
        completedEntries(from: entries)
            .sorted { $0.timestamp < $1.timestamp }
            .map { IntensityPoint(id: $0.id, date: $0.timestamp, intensity: $0.subjectiveIntensity) }
    }

    static func durationHistory(from entries: [SessionEntry]) -> [DurationPoint] {
        completedEntries(from: entries)
            .sorted { $0.timestamp < $1.timestamp }
            .compactMap { entry in
                guard let minutes = entry.effectiveDurationMinutes, minutes > 0 else { return nil }
                return DurationPoint(id: entry.id, date: entry.timestamp, durationMinutes: minutes)
            }
    }

    static func recentSymptomObservations(from entries: [SessionEntry], limit: Int = 5) -> [Symptom] {
        var seen: Set<Symptom> = []
        var result: [Symptom] = []
        for entry in completedEntries(from: entries).sorted(by: { $0.timestamp > $1.timestamp }) {
            for symptom in entry.symptoms where symptom != .noneNoticed {
                if seen.insert(symptom).inserted {
                    result.append(symptom)
                    if result.count >= limit { return result }
                }
            }
        }
        return result
    }

    private static func startOfWeek(for date: Date, calendar: Calendar) -> Date {
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }
}
