import Foundation

enum AnalyticsTimeRange: String, CaseIterable, Identifiable {
    case sevenDays = "7D"
    case thirtyDays = "30D"
    case ninetyDays = "90D"
    case allTime = "All"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sevenDays: return "7 Days"
        case .thirtyDays: return "30 Days"
        case .ninetyDays: return "90 Days"
        case .allTime: return "All Time"
        }
    }

    func filter(_ entries: [SessionEntry], now: Date = Date(), calendar: Calendar = .current) -> [SessionEntry] {
        switch self {
        case .sevenDays:
            guard let cutoff = calendar.date(byAdding: .day, value: -7, to: now) else { return entries }
            return entries.filter { $0.timestamp >= cutoff }
        case .thirtyDays:
            guard let cutoff = calendar.date(byAdding: .day, value: -30, to: now) else { return entries }
            return entries.filter { $0.timestamp >= cutoff }
        case .ninetyDays:
            guard let cutoff = calendar.date(byAdding: .day, value: -90, to: now) else { return entries }
            return entries.filter { $0.timestamp >= cutoff }
        case .allTime:
            return entries
        }
    }
}

struct WeeklyBucket: Identifiable, Equatable {
    let weekStart: Date
    let label: String
    let count: Int
    var totalMinutes: Int = 0
    var averageIntensity: Double = 0

    var id: Date { weekStart }
}

struct MonthlyBucket: Identifiable, Equatable {
    let monthStart: Date
    let label: String
    let count: Int
    let totalMinutes: Int
    let averageIntensity: Double

    var id: Date { monthStart }
}

struct SymptomFrequency: Identifiable, Equatable {
    let symptom: Symptom
    let count: Int

    var id: Symptom { symptom }
}

struct SymptomCoOccurrence: Identifiable, Equatable {
    let first: Symptom
    let second: Symptom
    let count: Int

    var id: String { "\(first.rawValue)|\(second.rawValue)" }
    var displayLabel: String { "\(first.displayName) + \(second.displayName)" }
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

struct TimeOfDayBucket: Identifiable, Equatable {
    let label: String
    let order: Int
    let count: Int

    var id: String { label }
}

/// Pure, informational analytics calculations over completed local session entries.
enum AnalyticsService {
    static func completedEntries(from entries: [SessionEntry]) -> [SessionEntry] {
        entries.filter { $0.sessionStatus == .completed }
    }

    static func sessionsToday(from entries: [SessionEntry], now: Date = Date(), calendar: Calendar = .current) -> Int {
        completedEntries(from: entries).filter { calendar.isDate($0.timestamp, inSameDayAs: now) }.count
    }

    static func totalJournalDurationSeconds(from entries: [SessionEntry]) -> TimeInterval {
        completedEntries(from: entries).reduce(0) { $0 + $1.effectiveDurationSeconds }
    }

    static func averageDurationMinutes(from entries: [SessionEntry]) -> Double? {
        let durations = completedEntries(from: entries).compactMap(\.effectiveDurationMinutes)
        guard !durations.isEmpty else { return nil }
        return Double(durations.reduce(0, +)) / Double(durations.count)
    }

    static func averageIntensity(from entries: [SessionEntry]) -> Double? {
        let completed = completedEntries(from: entries)
        guard !completed.isEmpty else { return nil }
        let sum = completed.reduce(0) { $0 + $1.subjectiveIntensity }
        return Double(sum) / Double(completed.count)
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
            let matching = completed.filter { $0.timestamp >= weekStart && $0.timestamp < weekEnd }
            let minutes = matching.compactMap(\.effectiveDurationMinutes).reduce(0, +)
            let avgIntensity = matching.isEmpty
                ? 0
                : Double(matching.reduce(0) { $0 + $1.subjectiveIntensity }) / Double(matching.count)
            buckets.append(
                WeeklyBucket(
                    weekStart: weekStart,
                    label: formatter.string(from: weekStart),
                    count: matching.count,
                    totalMinutes: minutes,
                    averageIntensity: avgIntensity
                )
            )
        }
        return buckets
    }

    static func monthlySessionCounts(
        from entries: [SessionEntry],
        monthsBack: Int = 6,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [MonthlyBucket] {
        guard monthsBack > 0 else { return [] }
        let completed = completedEntries(from: entries)

        let comps = calendar.dateComponents([.year, .month], from: now)
        let currentMonthStart = calendar.date(from: comps) ?? calendar.startOfDay(for: now)
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.dateFormat = "MMM"

        var buckets: [MonthlyBucket] = []
        for offset in stride(from: monthsBack - 1, through: 0, by: -1) {
            guard let monthStart = calendar.date(byAdding: .month, value: -offset, to: currentMonthStart),
                  let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) else {
                continue
            }
            let matching = completed.filter { $0.timestamp >= monthStart && $0.timestamp < monthEnd }
            let minutes = matching.compactMap(\.effectiveDurationMinutes).reduce(0, +)
            let avgIntensity = matching.isEmpty
                ? 0
                : Double(matching.reduce(0) { $0 + $1.subjectiveIntensity }) / Double(matching.count)
            buckets.append(
                MonthlyBucket(
                    monthStart: monthStart,
                    label: formatter.string(from: monthStart),
                    count: matching.count,
                    totalMinutes: minutes,
                    averageIntensity: avgIntensity
                )
            )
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

    /// Computes descriptive pairs of symptoms recorded together in the same session.
    /// Does not imply causation.
    static func symptomCoOccurrences(from entries: [SessionEntry], limit: Int = 6) -> [SymptomCoOccurrence] {
        var pairCounts: [String: (Symptom, Symptom, Int)] = [:]
        for entry in completedEntries(from: entries) {
            let active = entry.symptoms.filter { $0 != .noneNoticed }.sorted { $0.rawValue < $1.rawValue }
            guard active.count >= 2 else { continue }
            for i in 0..<(active.count - 1) {
                for j in (i + 1)..<active.count {
                    let key = "\(active[i].rawValue)|\(active[j].rawValue)"
                    let existing = pairCounts[key]?.2 ?? 0
                    pairCounts[key] = (active[i], active[j], existing + 1)
                }
            }
        }
        return pairCounts.values
            .map { SymptomCoOccurrence(first: $0.0, second: $0.1, count: $0.2) }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return lhs.displayLabel < rhs.displayLabel
            }
            .prefix(limit)
            .map { $0 }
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

    static func timeOfDayBreakdown(from entries: [SessionEntry], calendar: Calendar = .current) -> [TimeOfDayBucket] {
        var morning = 0
        var afternoon = 0
        var evening = 0
        var lateNight = 0

        for entry in completedEntries(from: entries) {
            let hour = calendar.component(.hour, from: entry.effectiveStartDate)
            switch hour {
            case 5..<12: morning += 1
            case 12..<17: afternoon += 1
            case 17..<22: evening += 1
            default: lateNight += 1
            }
        }

        return [
            TimeOfDayBucket(label: "Morning", order: 0, count: morning),
            TimeOfDayBucket(label: "Afternoon", order: 1, count: afternoon),
            TimeOfDayBucket(label: "Evening", order: 2, count: evening),
            TimeOfDayBucket(label: "Late Night", order: 3, count: lateNight)
        ]
    }

    private static func startOfWeek(for date: Date, calendar: Calendar) -> Date {
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }
}
