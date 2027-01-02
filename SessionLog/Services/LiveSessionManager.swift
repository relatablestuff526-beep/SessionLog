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

struct CounterCorrection: Identifiable, Equatable {
    enum CounterKind: String {
        case hit = "Hit"
        case blinker = "Blinker"
    }

    let id: UUID = UUID()
    let kind: CounterKind
    let previousValue: Int
    let newValue: Int
    let timestamp: Date
}

/// Manages the lifecycle, monotonic/wall-clock stopwatch, counters, undo/correction history,
/// persisted timeline events, quick notes, in-session symptom check-ins, and recovery.
@Observable
final class LiveSessionManager {
    private static let snapshotKey = "sessionlog.activeSessionSnapshot"

    private let defaults: UserDefaults
    private let clock: SessionClockProviding
    private let persistence: PersistenceService

    private var monotonicRunStart: TimeInterval?
    private var accumulatedActiveBeforeResume: TimeInterval = 0

    private(set) var activeEntry: SessionEntry?
    private(set) var status: SessionStatus = .notStarted
    private(set) var lastCompletedEntry: SessionEntry?
    private(set) var pendingSummaryEntry: SessionEntry?
    private(set) var counterHistory: [CounterCorrection] = []

    var isPresentingActiveSession: Bool = false
    var isPresentingSummary: Bool = false
    var hapticsEnabled: Bool = true
    var lastErrorMessage: String?

    init(
        defaults: UserDefaults = .standard,
        clock: SessionClockProviding = SystemSessionClock(),
        persistence: PersistenceService = PersistenceService()
    ) {
        self.defaults = defaults
        self.clock = clock
        self.persistence = persistence
    }

    var canUndoCounter: Bool { !counterHistory.isEmpty && hasActiveOrPausedSession }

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

    var activeTimelineEvents: [TimelineEvent] {
        activeEntry?.sortedTimelineEvents ?? []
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
        save(context, action: "start session")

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
        save(context, action: "pause session")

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
        save(context, action: "resume session")

        status = .active
        accumulatedActiveBeforeResume = currentElapsed(at: now, monotonicNow: clock.monotonicNow())
        monotonicRunStart = clock.monotonicNow()
        persistSnapshot(for: entry)
        triggerHaptic(.light)
    }

    /// Records a timestamped note on the active session's persisted timeline.
    @discardableResult
    func recordQuickNote(_ text: String, in context: ModelContext) -> Bool {
        guard let entry = activeEntry, hasActiveOrPausedSession else { return false }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        let now = clock.now()
        appendTimelineEvent(type: .note, at: now, detail: trimmed, to: entry, in: context)
        entry.updatedAt = now
        let saved = save(context, action: "save quick note")
        triggerHaptic(.light)
        return saved
    }

    /// Records an in-the-moment symptom observation onto the timeline and entry's symptom list.
    @discardableResult
    func recordInSessionSymptom(_ symptom: Symptom, in context: ModelContext) -> Bool {
        guard let entry = activeEntry, hasActiveOrPausedSession else { return false }
        let now = clock.now()
        let current = Set(entry.symptoms)
        let updated = Symptom.toggle(symptom, in: current)
        entry.symptoms = Symptom.allCases.filter { updated.contains($0) }

        if updated.contains(symptom) {
            appendTimelineEvent(
                type: .symptomNoticed,
                at: now,
                detail: symptom.displayName,
                to: entry,
                in: context
            )
        }
        entry.updatedAt = now
        let saved = save(context, action: "record symptom")
        triggerHaptic(.light)
        return saved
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
        guard save(context, action: "complete session") else {
            // Keep session active so the user does not lose their data.
            entry.sessionStatus = .paused
            entry.pausedAt = now
            return nil
        }

        clearSnapshot()
        activeEntry = nil
        status = .notStarted
        monotonicRunStart = nil
        accumulatedActiveBeforeResume = 0

        // Queue summary presentation so it opens cleanly AFTER the fullScreenCover finishes dismissing.
        pendingSummaryEntry = entry
        lastCompletedEntry = entry
        if isPresentingActiveSession {
            isPresentingActiveSession = false
        } else {
            isPresentingSummary = true
            pendingSummaryEntry = nil
        }
        triggerHaptic(.medium)
        return entry
    }

    /// Presents a queued completion summary once `ActiveSessionView` finishes dismissing.
    func presentPendingSummaryIfNeeded() {
        guard let entry = pendingSummaryEntry else { return }
        lastCompletedEntry = entry
        pendingSummaryEntry = nil
        isPresentingSummary = true
    }

    /// Permanently discards an accidentally started active or paused session.
    @discardableResult
    func discardActiveSession(in context: ModelContext) -> Bool {
        guard let entry = activeEntry, hasActiveOrPausedSession else { return false }
        context.delete(entry)
        let saved = save(context, action: "discard active session")
        resetAfterDataWipe()
        return saved
    }

    /// Clears in-memory active session pointers after all SwiftData records are wiped.
    func resetAfterDataWipe() {
        clearSnapshot()
        activeEntry = nil
        lastCompletedEntry = nil
        pendingSummaryEntry = nil
        status = .notStarted
        monotonicRunStart = nil
        accumulatedActiveBeforeResume = 0
        isPresentingActiveSession = false
        isPresentingSummary = false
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

        var modified = false
        if let snapshot = loadSnapshot(), snapshot.sessionID == entry.id {
            if (entry.hitCount ?? 0) == 0 && snapshot.hitCount > 0 {
                entry.hitCount = snapshot.hitCount
                modified = true
            }
            if (entry.blinkerCount ?? 0) == 0 && snapshot.blinkerCount > 0 {
                entry.blinkerCount = snapshot.blinkerCount
                modified = true
            }
            if entry.sessionStatus == .paused && entry.pausedAt == nil {
                entry.pausedAt = snapshot.pausedAt
                modified = true
            }
            if snapshot.accumulatedPausedDuration > entry.accumulatedPausedDuration {
                entry.accumulatedPausedDuration = snapshot.accumulatedPausedDuration
                modified = true
            }
        }

        if modified {
            save(context, action: "restore session snapshot")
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
        pendingSummaryEntry = nil
    }

    func clearError() {
        lastErrorMessage = nil
    }

    func loadSnapshot() -> ActiveSessionSnapshot? {
        guard let data = defaults.data(forKey: Self.snapshotKey) else { return nil }
        return try? JSONDecoder().decode(ActiveSessionSnapshot.self, from: data)
    }

    // MARK: - Private Helpers

    /// Inserts a timeline event and links only the owning side (`event.session = entry`)
    /// so SwiftData maintains the inverse `entry.timelineEvents` relationship without duplicates.
    private func appendTimelineEvent(
        type: TimelineEventType,
        at timestamp: Date,
        detail: String? = nil,
        to entry: SessionEntry,
        in context: ModelContext
    ) {
        let event = TimelineEvent(type: type, timestamp: timestamp, detail: detail)
        context.insert(event)
        event.session = entry
    }

    @discardableResult
    private func save(_ context: ModelContext, action: String) -> Bool {
        let ok = persistence.save(context, action: action)
        lastErrorMessage = persistence.lastErrorMessage
        return ok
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
        do {
            return try context.fetch(descriptor).first
        } catch {
            let msg = "Failed to fetch active session: \(error.localizedDescription)"
            PersistenceService.logger.error("\(msg, privacy: .public)")
            lastErrorMessage = msg
            return nil
        }
    }

    @discardableResult
    func undoLastCounterChange(in context: ModelContext) -> Bool {
        guard let entry = activeEntry, hasActiveOrPausedSession, let last = counterHistory.popLast() else {
            return false
        }
        switch last.kind {
        case .hit:
            entry.hitCount = max(0, last.previousValue)
        case .blinker:
            entry.blinkerCount = max(0, last.previousValue)
        }
        entry.updatedAt = clock.now()
        let ok = save(context, action: "undo counter change")
        persistSnapshot(for: entry)
        triggerHaptic(.light)
        return ok
    }

    private func updateCounter(keyPath: ReferenceWritableKeyPath<SessionEntry, Int?>, delta: Int, in context: ModelContext) {
        guard let entry = activeEntry, hasActiveOrPausedSession else { return }
        let current = max(0, entry[keyPath: keyPath] ?? 0)
        let updated = max(0, current + delta)
        guard updated != current else { return }
        let kind: CounterCorrection.CounterKind = (keyPath == \.hitCount) ? .hit : .blinker
        counterHistory.append(CounterCorrection(kind: kind, previousValue: current, newValue: updated, timestamp: clock.now()))
        if counterHistory.count > 30 {
            counterHistory.removeFirst(counterHistory.count - 30)
        }
        entry[keyPath: keyPath] = updated
        entry.updatedAt = clock.now()
        save(context, action: "update counter")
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
