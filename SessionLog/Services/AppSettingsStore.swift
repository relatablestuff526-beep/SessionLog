import Foundation
import Observation
import SwiftUI

enum DashboardLayoutStyle: String, CaseIterable, Identifiable {
    case standard = "Standard"
    case compact = "Compact"
    case focus = "Focus"

    var id: String { rawValue }
}

enum DisplayDensity: String, CaseIterable, Identifiable {
    case comfortable = "Comfortable"
    case compact = "Compact"

    var id: String { rawValue }
}

enum AutoLockTimeout: String, CaseIterable, Identifiable {
    case immediate = "Immediately"
    case oneMinute = "After 1 minute"
    case fiveMinutes = "After 5 minutes"
    case never = "Manual only"

    var id: String { rawValue }

    var seconds: TimeInterval? {
        switch self {
        case .immediate: return 0
        case .oneMinute: return 60
        case .fiveMinutes: return 300
        case .never: return nil
        }
    }
}

enum DashboardWidgetKind: String, CaseIterable, Codable, Identifiable {
    case sessionAction = "session_action"
    case overviewMetrics = "overview_metrics"
    case breakStatus = "break_status"
    case wellnessOverview = "wellness_overview"
    case quickUtilities = "quick_utilities"
    case weeklyChart = "weekly_chart"
    case calendarPreview = "calendar_preview"
    case recentActivity = "recent_activity"
    case symptomObservations = "symptom_observations"
    case privacyStatus = "privacy_status"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sessionAction: return "Live Session Control"
        case .overviewMetrics: return "Tracking Summary"
        case .breakStatus: return "Break Tracker"
        case .wellnessOverview: return "Wellness Overview"
        case .quickUtilities: return "Quick Utilities"
        case .weeklyChart: return "7-Day Overview"
        case .calendarPreview: return "Calendar Preview"
        case .recentActivity: return "Recent Activity"
        case .symptomObservations: return "Symptom Observations"
        case .privacyStatus: return "Privacy Status"
        }
    }

    var systemImage: String {
        switch self {
        case .sessionAction: return "play.circle"
        case .overviewMetrics: return "book.closed"
        case .breakStatus: return "pause.circle"
        case .wellnessOverview: return "heart.text.square"
        case .quickUtilities: return "sparkles"
        case .weeklyChart: return "chart.bar"
        case .calendarPreview: return "calendar"
        case .recentActivity: return "clock.arrow.circlepath"
        case .symptomObservations: return "waveform.path.ecg"
        case .privacyStatus: return "lock.shield"
        }
    }
}

/// Persists all v6.0 user preferences, dashboard layout/widget order, privacy options, and emergency card.
@Observable
final class AppSettingsStore {
    private enum Keys {
        static let appearance = "sessionlog.appearanceMode"
        static let accent = "sessionlog.accentPreset"
        static let haptics = "sessionlog.hapticsEnabled"
        static let stopwatchTenths = "sessionlog.stopwatchShowTenths"
        static let weekStart = "sessionlog.weekStartOption"
        static let dashboardLayout = "sessionlog.dashboardLayout"
        static let displayDensity = "sessionlog.displayDensity"
        static let widgetOrder = "sessionlog.widgetOrder"
        static let hiddenWidgets = "sessionlog.hiddenWidgets"
        static let lowStimulation = "sessionlog.lowStimulationMode"
        static let reducedAnimations = "sessionlog.reducedAnimations"
        static let hideSensitiveContent = "sessionlog.hideSensitiveContent"
        static let autoLockTimeout = "sessionlog.autoLockTimeout"
        static let savedSearches = "sessionlog.savedSearches"
        static let trustedContactName = "sessionlog.trustedContactName"
        static let trustedContactPhone = "sessionlog.trustedContactPhone"
        static let emergencyAllergies = "sessionlog.emergencyAllergies"
        static let emergencyMedications = "sessionlog.emergencyMedications"
        static let emergencyNotes = "sessionlog.emergencyNotes"
    }

    private let defaults: UserDefaults

    var appearanceMode: AppearanceMode {
        didSet { defaults.set(appearanceMode.rawValue, forKey: Keys.appearance) }
    }

    var accentPreset: AccentPreset {
        didSet { defaults.set(accentPreset.rawValue, forKey: Keys.accent) }
    }

    var hapticsEnabled: Bool {
        didSet { defaults.set(hapticsEnabled, forKey: Keys.haptics) }
    }

    var stopwatchShowTenths: Bool {
        didSet { defaults.set(stopwatchShowTenths, forKey: Keys.stopwatchTenths) }
    }

    var weekStartOption: WeekStartOption {
        didSet { defaults.set(weekStartOption.rawValue, forKey: Keys.weekStart) }
    }

    var dashboardLayout: DashboardLayoutStyle {
        didSet { defaults.set(dashboardLayout.rawValue, forKey: Keys.dashboardLayout) }
    }

    var displayDensity: DisplayDensity {
        didSet { defaults.set(displayDensity.rawValue, forKey: Keys.displayDensity) }
    }

    var widgetOrder: [DashboardWidgetKind] {
        didSet {
            let raw = widgetOrder.map(\.rawValue)
            defaults.set(raw, forKey: Keys.widgetOrder)
        }
    }

    var hiddenWidgets: Set<DashboardWidgetKind> {
        didSet {
            let raw = hiddenWidgets.map(\.rawValue)
            defaults.set(raw, forKey: Keys.hiddenWidgets)
        }
    }

    var lowStimulationMode: Bool {
        didSet { defaults.set(lowStimulationMode, forKey: Keys.lowStimulation) }
    }

    var reducedAnimations: Bool {
        didSet { defaults.set(reducedAnimations, forKey: Keys.reducedAnimations) }
    }

    var hideSensitiveContent: Bool {
        didSet { defaults.set(hideSensitiveContent, forKey: Keys.hideSensitiveContent) }
    }

    var autoLockTimeout: AutoLockTimeout {
        didSet { defaults.set(autoLockTimeout.rawValue, forKey: Keys.autoLockTimeout) }
    }

    var savedSearches: [String] {
        didSet { defaults.set(savedSearches, forKey: Keys.savedSearches) }
    }

    // Emergency card & trusted contact (stored locally for Safety Center access)
    var trustedContactName: String {
        didSet { defaults.set(trustedContactName, forKey: Keys.trustedContactName) }
    }

    var trustedContactPhone: String {
        didSet { defaults.set(trustedContactPhone, forKey: Keys.trustedContactPhone) }
    }

    var emergencyAllergies: String {
        didSet { defaults.set(emergencyAllergies, forKey: Keys.emergencyAllergies) }
    }

    var emergencyMedications: String {
        didSet { defaults.set(emergencyMedications, forKey: Keys.emergencyMedications) }
    }

    var emergencyNotes: String {
        didSet { defaults.set(emergencyNotes, forKey: Keys.emergencyNotes) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.appearanceMode = AppearanceMode(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .dark
        self.accentPreset = AccentPreset(rawValue: defaults.string(forKey: Keys.accent) ?? "") ?? .violet
        self.hapticsEnabled = defaults.object(forKey: Keys.haptics) == nil ? true : defaults.bool(forKey: Keys.haptics)
        self.stopwatchShowTenths = defaults.bool(forKey: Keys.stopwatchTenths)
        self.weekStartOption = WeekStartOption(rawValue: defaults.string(forKey: Keys.weekStart) ?? "") ?? .system
        self.dashboardLayout = DashboardLayoutStyle(rawValue: defaults.string(forKey: Keys.dashboardLayout) ?? "") ?? .standard
        self.displayDensity = DisplayDensity(rawValue: defaults.string(forKey: Keys.displayDensity) ?? "") ?? .comfortable
        self.lowStimulationMode = defaults.bool(forKey: Keys.lowStimulation)
        self.reducedAnimations = defaults.bool(forKey: Keys.reducedAnimations)
        self.hideSensitiveContent = defaults.bool(forKey: Keys.hideSensitiveContent)
        self.autoLockTimeout = AutoLockTimeout(rawValue: defaults.string(forKey: Keys.autoLockTimeout) ?? "") ?? .immediate
        self.savedSearches = defaults.stringArray(forKey: Keys.savedSearches) ?? []
        self.trustedContactName = defaults.string(forKey: Keys.trustedContactName) ?? ""
        self.trustedContactPhone = defaults.string(forKey: Keys.trustedContactPhone) ?? ""
        self.emergencyAllergies = defaults.string(forKey: Keys.emergencyAllergies) ?? ""
        self.emergencyMedications = defaults.string(forKey: Keys.emergencyMedications) ?? ""
        self.emergencyNotes = defaults.string(forKey: Keys.emergencyNotes) ?? ""

        if let storedOrder = defaults.stringArray(forKey: Keys.widgetOrder) {
            var parsed = storedOrder.compactMap(DashboardWidgetKind.init(rawValue:))
            for kind in DashboardWidgetKind.allCases where !parsed.contains(kind) {
                parsed.append(kind)
            }
            self.widgetOrder = parsed
        } else {
            self.widgetOrder = DashboardWidgetKind.allCases
        }

        if let storedHidden = defaults.stringArray(forKey: Keys.hiddenWidgets) {
            self.hiddenWidgets = Set(storedHidden.compactMap(DashboardWidgetKind.init(rawValue:)))
        } else {
            self.hiddenWidgets = []
        }
    }

    var accentColor: Color {
        lowStimulationMode ? Color.gray : accentPreset.color
    }

    var calendar: Calendar {
        weekStartOption.configuredCalendar()
    }

    var visibleWidgets: [DashboardWidgetKind] {
        let base = widgetOrder.filter { !hiddenWidgets.contains($0) }
        switch dashboardLayout {
        case .standard:
            return base
        case .compact:
            return base
        case .focus:
            let focusSet: Set<DashboardWidgetKind> = [.sessionAction, .quickUtilities, .wellnessOverview, .privacyStatus]
            return base.filter { focusSet.contains($0) }
        }
    }

    func toggleWidget(_ kind: DashboardWidgetKind) {
        if hiddenWidgets.contains(kind) {
            hiddenWidgets.remove(kind)
        } else {
            hiddenWidgets.insert(kind)
        }
    }

    func moveWidgets(from source: IndexSet, to destination: Int) {
        widgetOrder.move(fromOffsets: source, toOffset: destination)
    }

    func addSavedSearch(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        savedSearches.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        savedSearches.insert(trimmed, at: 0)
        if savedSearches.count > 12 {
            savedSearches = Array(savedSearches.prefix(12))
        }
    }

    func removeSavedSearch(_ query: String) {
        savedSearches.removeAll { $0 == query }
    }
}
