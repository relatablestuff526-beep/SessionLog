import Foundation
import Observation
import SwiftData
import UIKit

/// Provides wall-clock and monotonic timestamps for accurate stopwatch calculations.
protocol SessionClockProviding {
    func now() -> Date
    func monotonicNow() -> TimeInterval
}

struct SystemSessionClock: SessionClockProviding {
    func now() -> Date { Date() }
    func monotonicNow() -> TimeInterval { ProcessInfo.processInfo.systemUptime }
}

/// Lightweight persisted snapshot used for fast recovery after app termination.
struct ActiveSessionSnapshot: Codable, Equatable {
    let sessionID: UUID
    let status: SessionStatus
    let startDate: Date
    let pausedAt: Date?
    let accumulatedPausedDuration: TimeInterval
    let hitCount: Int
    let blinkerCount: Int
}

/// Manages the lifecycle, monotonic/wall-clock stopwatch, counters, persisted timeline events,
/// and recovery of the single active live session.
@Observable
final class LiveSessionManager {
    private static let snapshotKey = "sessionlog.activeSessionSnapshot"

    private let defaults: UserDefaults
    private let clock: SessionClockProviding

    private var monotonicRunStart: TimeInterval?
    private var accumulatedActiveBeforeResume: TimeInterval = 0

    private(set) var activeEntry: SessionEntry?
    private(set) var status: SessionStatus = .notStarted
    private(set) var lastCompletedEntry: SessionEntry?

    var isPresentingActiveSession: Bool = false
    var isPresentingSummary: Bool = false
    var hapticsEnabled: Bool = true

    init(
        defaults: UserDefaults = .standard,
        clock: SessionClockProviding = SystemSessionClock()
    ) {
        self.defaults = defaults
        self.clock = clock
    }

    var hasActiveOrPausedSession: Bool {
        status == .active || status == .paused
    }

    var hitCount: Int {
        max(0, activeEntry?.hitCount ?? 0)
    }

    var blinkerCount: Int {
        max(0, activeEntry?.blinkerCount ?? 0)
    }

    var startDate: Date? {
        activeEntry?.sessionStartDate ?? activeEntry?.timestamp
    }

    func currentElapsed(at wallNow: Date? = nil, monotonicNow: TimeInterval? = nil) -> TimeInterval {
        guard let entry = activeEntry, let start = entry.sessionStartDate else {
            return 0
        }

        let nowWall = wallNow ?? clock.now()
        let nowMono = monotonicNow ?? clock.monotonicNow()

        switch status {
        case .notStarted:
            return 0
        case .completed:
            return max(0, entry.elapsedDuration)
        case .paused:
            if let pausedAt = entry.pausedAt {
                return max(0, pausedAt.timeIntervalSince(start) - entry.accumulatedPausedDuration)
            }
            return max(0, entry.elapsedDuration)
        case .active:
            let wallElapsed = max(0, nowWall.timeIntervalSince(start) - entry.accumulatedPausedDuration)
            if let monoStart = monotonicRunStart {
                let monoDelta = nowMono - monoStart
                if monoDelta >= 0 {
                    let monoElapsed = accumulatedActiveBeforeResume + monoDelta
                    if abs(monoElapsed - wallElapsed) < 2.0 {
                        return max(0, monoElapsed)
                    }
                }
            }
            return wallElapsed
        }
    }

    func currentPausedDuration(at wallNow: Date? = nil) -> TimeInterval {
        guard let entry = activeEntry else { return 0 }
        let nowWall = wallNow ?? clock.now()
        if status == .paused, let pausedAt = entry.pausedAt {
            return max(0, entry.accumulatedPausedDuration + max(0, nowWall.timeIntervalSince(pausedAt)))
        }
        return max(0, entry.accumulatedPausedDuration)
    }

    /// Starts a new live session unless one is already active or paused (prevents duplicates).
    @discardableResult
    func startSession(in context: ModelContext) -> SessionEntry {
        if let existing = activeEntry, hasActiveOrPausedSession {
            isPresentingActiveSession = true
            return existing
        }

        if let persisted = fetchInProgressEntry(in: context) {
            adopt(entry: persisted)
            isPresentingActiveSession = true
            return persisted
        }

        let now = clock.now()
        let entry = SessionEntry(
            timestamp: now,
            durationMinutes: nil,
            hitCount: 0,
            blinkerCount: 0,
            subjectiveIntensity: 5,
            symptoms: [],
            createdAt: now,
            updatedAt: now,
            sessionStartDate: now,
            sessionEndDate: nil,
            elapsedDuration: 0,
            sessionStatus: .active,
            pausedAt: nil,
            accumulatedPausedDuration: 0
        )

        context.insert(entry)
        appendTimelineEvent(type: .started, at: now, to: entry, in: context)
        try? context.save()

        activeEntry = entry
        status = .active
        accumulatedActiveBeforeResume = 0
        monotonicRunStart = clock.monotonicNow()
        persistSnapshot(for: entry)
        triggerHaptic(.medium)
        isPresentingActiveSession = true
        return entry
    }

    func pauseSession(in context: ModelContext) {
        guard let entry = activeEntry, status == .active else { return }

        let now = clock.now()
        let elapsed = currentElapsed(at: now, monotonicNow: clock.monotonicNow())

        entry.pausedAt = now
        entry.elapsedDuration = elapsed
        entry.sessionStatus = .paused
        entry.updatedAt = now
        appendTimelineEvent(
            type: .paused,
            at: now,
            detail: "Elapsed \(SessionEntry.formatElapsedDuration(elapsed))",
            to: entry,
            in: context
        )
        try? context.save()

        status = .paused
        accumulatedActiveBeforeResume = elapsed
        monotonicRunStart = nil
        persistSnapshot(for: entry)
        triggerHaptic(.light)
    }

    func resumeSession(in context: ModelContext) {
        guard let entry = activeEntry, status == .paused else { return }

        let now = clock.now()
        var pauseDelta: TimeInterval = 0
        if let pausedAt = entry.pausedAt {
            pauseDelta = max(0, now.timeIntervalSince(pausedAt))
            entry.accumulatedPausedDuration += pauseDelta
        }

        entry.pausedAt = nil
        entry.sessionStatus = .active
        entry.updatedAt = now
        appendTimelineEvent(
            type: .resumed,
            at: now,
            detail: pauseDelta > 0 ? "Paused \(SessionEntry.formatElapsedDuration(pauseDelta))" : nil,
            to: entry,
            in: context
        )
        try? context.save()

        status = .active
        accumulatedActiveBeforeResume = currentElapsed(at: now, monotonicNow: clock.monotonicNow())
        monotonicRunStart = clock.monotonicNow()
        persistSnapshot(for: entry)
        triggerHaptic(.light)
    }

    @discardableResult
    func endSession(in context: ModelContext) -> SessionEntry? {
        guard let entry = activeEntry, hasActiveOrPausedSession else { return nil }

        let now = clock.now()
        if status == .paused, let pausedAt = entry.pausedAt {
            entry.accumulatedPausedDuration += max(0, now.timeIntervalSince(pausedAt))
            entry.pausedAt = nil
        }

        let finalElapsed = max(0, now.timeIntervalSince(entry.effectiveStartDate) - entry.accumulatedPausedDuration)

        entry.sessionEndDate = now
        entry.elapsedDuration = finalElapsed
        entry.durationMinutes = finalElapsed > 0 ? max(1, Int((finalElapsed / 60).rounded())) : nil
        entry.sessionStatus = .completed
        entry.updatedAt = now
        appendTimelineEvent(
            type: .ended,
            at: now,
            detail: "Total \(SessionEntry.formatElapsedDuration(finalElapsed))",
            to: entry,
            in: context
        )
        try? context.save()

        clearSnapshot()
        lastCompletedEntry = entry
        activeEntry = nil
        status = .notStarted
        monotonicRunStart = nil
        accumulatedActiveBeforeResume = 0
        isPresentingActiveSession = false
        isPresentingSummary = true
        triggerHaptic(.medium)
        return entry
    }

    func incrementHit(in context: ModelContext) {
        updateCounter(keyPath: \.hitCount, delta: 1, in: context)
        triggerHaptic(.light)
    }

    func decrementHit(in context: ModelContext) {
        updateCounter(keyPath: \.hitCount, delta: -1, in: context)
        triggerHaptic(.light)
    }

    func incrementBlinker(in context: ModelContext) {
        updateCounter(keyPath: \.blinkerCount, delta: 1, in: context)
        triggerHaptic(.light)
    }

    func decrementBlinker(in context: ModelContext) {
        updateCounter(keyPath: \.blinkerCount, delta: -1, in: context)
        triggerHaptic(.light)
    }

    func restoreActiveSession(in context: ModelContext) {
        guard let entry = fetchInProgressEntry(in: context) else {
            clearSnapshot()
            activeEntry = nil
            status = .notStarted
            monotonicRunStart = nil
            return
        }

        if let snapshot = loadSnapshot(), snapshot.sessionID == entry.id {
            if (entry.hitCount ?? 0) == 0 && snapshot.hitCount > 0 {
                entry.hitCount = snapshot.hitCount
            }
            if (entry.blinkerCount ?? 0) == 0 && snapshot.blinkerCount > 0 {
                entry.blinkerCount = snapshot.blinkerCount
            }
            if entry.sessionStatus == .paused && entry.pausedAt == nil {
                entry.pausedAt = snapshot.pausedAt
            }
            entry.accumulatedPausedDuration = max(entry.accumulatedPausedDuration, snapshot.accumulatedPausedDuration)
            try? context.save()
        }

        adopt(entry: entry)
    }

    func recalculateForForeground() {
        guard let entry = activeEntry, status == .active else { return }
        let now = clock.now()
        accumulatedActiveBeforeResume = max(
            0,
            now.timeIntervalSince(entry.effectiveStartDate) - entry.accumulatedPausedDuration
        )
        monotonicRunStart = clock.monotonicNow()
    }

    func dismissSummary() {
        isPresentingSummary = false
        lastCompletedEntry = nil
    }

    func loadSnapshot() -> ActiveSessionSnapshot? {
        guard let data = defaults.data(forKey: Self.snapshotKey) else { return nil }
        return try? JSONDecoder().decode(ActiveSessionSnapshot.self, from: data)
    }

    // MARK: - Private Helpers

    private func appendTimelineEvent(
        type: TimelineEventType,
        at timestamp: Date,
        detail: String? = nil,
        to entry: SessionEntry,
        in context: ModelContext
    ) {
        let event = TimelineEvent(type: type, timestamp: timestamp, detail: detail, session: entry)
        context.insert(event)
        var events = entry.timelineEvents ?? []
        events.append(event)
        entry.timelineEvents = events
    }

    private func adopt(entry: SessionEntry) {
        activeEntry = entry
        status = entry.sessionStatus
        let now = clock.now()
        if status == .active {
            accumulatedActiveBeforeResume = max(
                0,
                now.timeIntervalSince(entry.effectiveStartDate) - entry.accumulatedPausedDuration
            )
            monotonicRunStart = clock.monotonicNow()
        } else if status == .paused, let pausedAt = entry.pausedAt {
            accumulatedActiveBeforeResume = max(
                0,
                pausedAt.timeIntervalSince(entry.effectiveStartDate) - entry.accumulatedPausedDuration
            )
            monotonicRunStart = nil
        }
        persistSnapshot(for: entry)
    }

    private func fetchInProgressEntry(in context: ModelContext) -> SessionEntry? {
        let activeRaw = SessionStatus.active.rawValue
        let pausedRaw = SessionStatus.paused.rawValue
        let descriptor = FetchDescriptor<SessionEntry>(
            predicate: #Predicate { entry in
                entry.sessionStatusRawValue == activeRaw || entry.sessionStatusRawValue == pausedRaw
            },
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        return try? context.fetch(descriptor).first
    }

    private func updateCounter(keyPath: ReferenceWritableKeyPath<SessionEntry, Int?>, delta: Int, in context: ModelContext) {
        guard let entry = activeEntry, hasActiveOrPausedSession else { return }
        let current = max(0, entry[keyPath: keyPath] ?? 0)
        let updated = max(0, current + delta)
        entry[keyPath: keyPath] = updated
        entry.updatedAt = clock.now()
        try? context.save()
        persistSnapshot(for: entry)
    }

    private func persistSnapshot(for entry: SessionEntry) {
        let snapshot = ActiveSessionSnapshot(
            sessionID: entry.id,
            status: entry.sessionStatus,
            startDate: entry.effectiveStartDate,
            pausedAt: entry.pausedAt,
            accumulatedPausedDuration: entry.accumulatedPausedDuration,
            hitCount: max(0, entry.hitCount ?? 0),
            blinkerCount: max(0, entry.blinkerCount ?? 0)
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: Self.snapshotKey)
        }
    }

    private func clearSnapshot() {
        defaults.removeObject(forKey: Self.snapshotKey)
    }

    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard hapticsEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
}
