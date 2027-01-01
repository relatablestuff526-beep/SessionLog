import Foundation
import Observation
import SwiftUI

/// Persists user preferences for appearance, accent color, haptics, stopwatch, and calendar.
@Observable
final class AppSettingsStore {
    private enum Keys {
        static let appearance = "sessionlog.appearanceMode"
        static let accent = "sessionlog.accentPreset"
        static let haptics = "sessionlog.hapticsEnabled"
        static let stopwatchTenths = "sessionlog.stopwatchShowTenths"
        static let weekStart = "sessionlog.weekStartOption"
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

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.appearanceMode = AppearanceMode(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .dark
        self.accentPreset = AccentPreset(rawValue: defaults.string(forKey: Keys.accent) ?? "") ?? .violet
        if defaults.object(forKey: Keys.haptics) == nil {
            self.hapticsEnabled = true
        } else {
            self.hapticsEnabled = defaults.bool(forKey: Keys.haptics)
        }
        self.stopwatchShowTenths = defaults.bool(forKey: Keys.stopwatchTenths)
        self.weekStartOption = WeekStartOption(rawValue: defaults.string(forKey: Keys.weekStart) ?? "") ?? .system
    }

    var accentColor: Color {
        accentPreset.color
    }

    var calendar: Calendar {
        weekStartOption.configuredCalendar()
    }
}
