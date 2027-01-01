import Foundation

struct CalendarDay: Identifiable, Equatable {
    let date: Date
    let dayNumber: Int
    let isInDisplayedMonth: Bool
    let sessionCount: Int

    var id: Date { date }
}

struct MonthlySummary: Equatable {
    let sessionCount: Int
    let activeDays: Int
    let totalDurationSeconds: TimeInterval
}

/// Timezone-safe calendar grid and date-grouping helpers.
enum CalendarService {
    static func startOfMonth(for date: Date, calendar: Calendar = .current) -> Date {
        let comps = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: comps) ?? calendar.startOfDay(for: date)
    }

    static func shiftMonth(from date: Date, by delta: Int, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .month, value: delta, to: startOfMonth(for: date, calendar: calendar)) ?? date
    }

    static func entriesGroupedByDay(from entries: [SessionEntry], calendar: Calendar = .current) -> [Date: [SessionEntry]] {
        let completed = AnalyticsService.completedEntries(from: entries)
        return Dictionary(grouping: completed) { entry in
            calendar.startOfDay(for: entry.timestamp)
        }
    }

    static func entries(on day: Date, from grouped: [Date: [SessionEntry]], calendar: Calendar = .current) -> [SessionEntry] {
        let key = calendar.startOfDay(for: day)
        return (grouped[key] ?? []).sorted { $0.timestamp > $1.timestamp }
    }

    static func monthDays(for monthDate: Date, grouped: [Date: [SessionEntry]], calendar: Calendar = .current) -> [CalendarDay] {
        let monthStart = startOfMonth(for: monthDate, calendar: calendar)
        guard let range = calendar.range(of: .day, in: .month, for: monthStart) else { return [] }

        let firstWeekday = calendar.component(.weekday, from: monthStart)
        let leadingEmpty = (firstWeekday - calendar.firstWeekday + 7) % 7

        var days: [CalendarDay] = []

        if leadingEmpty > 0 {
            for offset in stride(from: leadingEmpty, through: 1, by: -1) {
                if let prev = calendar.date(byAdding: .day, value: -offset, to: monthStart) {
                    let key = calendar.startOfDay(for: prev)
                    days.append(CalendarDay(
                        date: key,
                        dayNumber: calendar.component(.day, from: prev),
                        isInDisplayedMonth: false,
                        sessionCount: grouped[key]?.count ?? 0
                    ))
                }
            }
        }

        for day in range {
            if let current = calendar.date(byAdding: .day, value: day - 1, to: monthStart) {
                let key = calendar.startOfDay(for: current)
                days.append(CalendarDay(
                    date: key,
                    dayNumber: day,
                    isInDisplayedMonth: true,
                    sessionCount: grouped[key]?.count ?? 0
                ))
            }
        }

        let remainder = days.count % 7
        if remainder != 0, let lastDate = days.last?.date {
            let trailing = 7 - remainder
            for offset in 1...trailing {
                if let next = calendar.date(byAdding: .day, value: offset, to: lastDate) {
                    let key = calendar.startOfDay(for: next)
                    days.append(CalendarDay(
                        date: key,
                        dayNumber: calendar.component(.day, from: next),
                        isInDisplayedMonth: false,
                        sessionCount: grouped[key]?.count ?? 0
                    ))
                }
            }
        }

        return days
    }

    static func monthlySummary(for monthDate: Date, from entries: [SessionEntry], calendar: Calendar = .current) -> MonthlySummary {
        let monthStart = startOfMonth(for: monthDate, calendar: calendar)
        guard let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) else {
            return MonthlySummary(sessionCount: 0, activeDays: 0, totalDurationSeconds: 0)
        }
        let matching = AnalyticsService.completedEntries(from: entries).filter {
            $0.timestamp >= monthStart && $0.timestamp < monthEnd
        }
        let uniqueDays = Set(matching.map { calendar.startOfDay(for: $0.timestamp) })
        let totalSeconds = matching.reduce(0) { $0 + $1.effectiveDurationSeconds }
        return MonthlySummary(
            sessionCount: matching.count,
            activeDays: uniqueDays.count,
            totalDurationSeconds: totalSeconds
        )
    }

    static func weekdaySymbols(calendar: Calendar = .current) -> [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let start = max(0, calendar.firstWeekday - 1)
        return Array(symbols[start...] + symbols[..<start])
    }
}
