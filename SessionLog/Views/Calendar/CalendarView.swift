import SwiftData
import SwiftUI

struct CalendarView: View {
    @Query(sort: \SessionEntry.timestamp, order: .reverse) private var entries: [SessionEntry]
    @Bindable var settings: AppSettingsStore
    var liveSession: LiveSessionManager?
    var persistence: PersistenceService = PersistenceService()

    @State private var displayedMonth: Date = CalendarService.startOfMonth(for: Date())
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var showLogForSelectedDate = false

    private var calendar: Calendar {
        settings.calendar
    }

    private var groupedEntries: [Date: [SessionEntry]] {
        CalendarService.entriesGroupedByDay(from: entries, calendar: calendar)
    }

    private var monthDays: [CalendarDay] {
        CalendarService.monthDays(for: displayedMonth, grouped: groupedEntries, calendar: calendar)
    }

    private var selectedDayEntries: [SessionEntry] {
        CalendarService.entries(on: selectedDate, from: groupedEntries, calendar: calendar)
    }

    private var monthlySummary: MonthlySummary {
        CalendarService.monthlySummary(for: displayedMonth, from: entries, calendar: calendar)
    }

    private var monthTitle: String {
        displayedMonth.formatted(.dateTime.month(.wide).year())
    }

    private var defaultDateForNewEntry: Date {
        let now = Date()
        let timeComps = calendar.dateComponents([.hour, .minute], from: now)
        return calendar.date(
            bySettingHour: timeComps.hour ?? 12,
            minute: timeComps.minute ?? 0,
            second: 0,
            of: selectedDate
        ) ?? selectedDate
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    monthHeaderCard
                    monthlySummaryCard
                    selectedDaySection
                }
                .padding(AppTheme.screenPadding)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Calendar")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showLogForSelectedDate = true
                    } label: {
                        Image(systemName: "plus")
                            .accessibilityLabel("Log session on selected date")
                    }
                }
            }
            .sheet(isPresented: $showLogForSelectedDate) {
                LogSessionView(
                    initialDate: defaultDateForNewEntry,
                    liveSession: liveSession,
                    persistence: persistence,
                    isPresentedModally: true
                )
            }
        }
    }

    private var monthHeaderCard: some View {
        CardView {
            VStack(spacing: 14) {
                HStack {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            displayedMonth = CalendarService.shiftMonth(from: displayedMonth, by: -1, calendar: calendar)
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 32, height: 32)
                            .background(AppTheme.surfaceElevated, in: Circle())
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .accessibilityLabel("Previous month")

                    Spacer()

                    Text(monthTitle)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    Spacer()

                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            displayedMonth = CalendarService.shiftMonth(from: displayedMonth, by: 1, calendar: calendar)
                        }
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 32, height: 32)
                            .background(AppTheme.surfaceElevated, in: Circle())
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .accessibilityLabel("Next month")
                }

                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(Array(CalendarService.weekdaySymbols(calendar: calendar).enumerated()), id: \.offset) { _, symbol in
                        Text(symbol)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppTheme.textTertiary)
                            .frame(maxWidth: .infinity)
                    }

                    ForEach(monthDays) { day in
                        dayCell(day)
                    }
                }
            }
        }
    }

    private func dayCell(_ day: CalendarDay) -> some View {
        let isSelected = calendar.isDate(day.date, inSameDayAs: selectedDate)
        let isToday = calendar.isDateInToday(day.date)

        return Button {
            selectedDate = day.date
            if !day.isInDisplayedMonth {
                displayedMonth = CalendarService.startOfMonth(for: day.date, calendar: calendar)
            }
        } label: {
            VStack(spacing: 3) {
                Text("\(day.dayNumber)")
                    .font(.subheadline.weight(isSelected || isToday ? .semibold : .regular).monospacedDigit())
                    .foregroundStyle(
                        isSelected
                        ? Color.white
                        : (day.isInDisplayedMonth ? AppTheme.textPrimary : AppTheme.textTertiary)
                    )

                Circle()
                    .fill(day.sessionCount > 0 ? (isSelected ? Color.white : AppTheme.accent) : Color.clear)
                    .frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? AppTheme.accent : (isToday ? AppTheme.surfaceElevated : Color.clear))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isToday && !isSelected ? AppTheme.accent.opacity(0.6) : Color.clear, lineWidth: 1)
            )
        }
        .accessibilityLabel("\(day.date.formatted(date: .abbreviated, time: .omitted)), \(day.sessionCount) sessions")
    }

    private var monthlySummaryCard: some View {
        HStack(spacing: 12) {
            StatCard(
                title: "This Month",
                value: "\(monthlySummary.sessionCount)",
                systemImage: "calendar",
                accent: AppTheme.accent
            )
            StatCard(
                title: "Active Days",
                value: "\(monthlySummary.activeDays)",
                systemImage: "checkmark.circle",
                accent: AppTheme.secondaryAccent
            )
        }
    }

    private var selectedDaySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(selectedDate.formatted(date: .complete, time: .omitted))
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Button("Add") {
                    showLogForSelectedDate = true
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.accent)
            }

            if selectedDayEntries.isEmpty {
                CardView {
                    HStack(spacing: 10) {
                        Image(systemName: "moon.zzz")
                            .foregroundStyle(AppTheme.textTertiary)
                        Text("No sessions recorded on this date.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                ForEach(selectedDayEntries) { entry in
                    NavigationLink {
                        SessionDetailView(entry: entry, persistence: persistence)
                    } label: {
                        CardView {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(entry.effectiveStartDate, style: .time)
                                        .font(.headline.monospacedDigit())
                                        .foregroundStyle(AppTheme.textPrimary)
                                    if let end = entry.sessionEndDate {
                                        Text("– \(end.formatted(date: .omitted, time: .shortened))")
                                            .font(.subheadline.monospacedDigit())
                                            .foregroundStyle(AppTheme.textSecondary)
                                    }
                                    Spacer()
                                    Text("\(entry.subjectiveIntensity)/10")
                                        .font(.caption.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(AppTheme.accent)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(AppTheme.accentMuted, in: Capsule())
                                }

                                if let duration = entry.formattedDuration {
                                    Label(duration, systemImage: "clock")
                                        .font(.caption)
                                        .foregroundStyle(AppTheme.textSecondary)
                                }

                                if !entry.symptoms.isEmpty {
                                    FlowLayout(spacing: 6) {
                                        ForEach(entry.symptoms.prefix(4)) { symptom in
                                            SymptomBadge(symptom: symptom, compact: true)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
