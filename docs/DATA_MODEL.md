# Data Model Documentation (SessionLog 2.0)

SessionLog persists all data locally using **SwiftData** with a single primary `@Model` entity: `SessionEntry`.

## `SessionEntry`

All v2.0 properties are optional or carry safe defaults so existing v1.0 records migrate cleanly via SwiftData lightweight migration.

| Property | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `id` | `UUID` (`@Attribute(.unique)`) | Yes | `UUID()` | Unique identifier for the journal entry. |
| `timestamp` | `Date` | Yes | `Date()` | Retrospective date and time of the session. |
| `sessionStartDate` | `Date?` | No | `nil` | Exact wall-clock start timestamp for a live session. Falls back to `timestamp`. |
| `sessionEndDate` | `Date?` | No | `nil` | Exact wall-clock end timestamp when a live session completes. |
| `elapsedDuration` | `TimeInterval` | Yes | `0` | Total active elapsed duration in seconds (excluding paused intervals). |
| `durationMinutes` | `Int?` | No | `nil` | Optional session duration in minutes. |
| `hitCount` | `Int?` | No | `nil` | Optional hit count (clamped `>= 0`). |
| `blinkerCount` | `Int?` | No | `nil` | Optional blinker count (clamped `>= 0`). |
| `sessionStatusRawValue` | `String` | Yes | `"completed"` | Backing raw string for `SessionStatus`. Legacy records default to `.completed`. |
| `pausedAt` | `Date?` | No | `nil` | Wall-clock timestamp when paused (`nil` when active/completed). |
| `accumulatedPausedDuration` | `TimeInterval` | Yes | `0` | Total paused seconds across all pause/resume cycles. |
| `subjectiveIntensity` | `Int` | Yes | `5` | Self-reported subjective intensity rating clamped to `1...10`. |
| `exposureNotes` | `String?` | No | `nil` | Optional free-text notes about context or exposure. |
| `symptomRawValues` | `[String]` | Yes | `[]` | Backing array of raw `Symptom` string identifiers. |
| `additionalNotes` | `String?` | No | `nil` | Optional free-text notes describing the overall experience. |
| `createdAt` | `Date` | Yes | `Date()` | Creation timestamp. |
| `updatedAt` | `Date` | Yes | `Date()` | Last modification timestamp. |

## `SessionStatus`

- `not_started` — Not Started
- `active` — Active
- `paused` — Paused
- `completed` — Completed

## Stopwatch & Recovery

`LiveSessionManager` never relies on a repeating timer to accumulate elapsed time. Display refreshes are driven by SwiftUI `TimelineView`, while elapsed seconds are always derived from:

- Active: `(now - sessionStartDate) - accumulatedPausedDuration` (with monotonic `systemUptime` delta when consistent within the same foreground run).
- Paused: `(pausedAt - sessionStartDate) - accumulatedPausedDuration`.
- Completed: persisted `elapsedDuration`.

A lightweight `ActiveSessionSnapshot` is also stored in `UserDefaults` and reconciled with SwiftData on launch to ensure reliable recovery after app termination.

## Export Formats

### JSON

Array of `SessionEntryExportDTO` objects including `sessionStatus`, `sessionStartDate`, `sessionEndDate`, `elapsedDurationSeconds`, `durationMinutes`, `hitCount`, `blinkerCount`, `subjectiveIntensity`, `symptoms`, `exposureNotes`, and `additionalNotes`.

### CSV

Header row:
```csv
id,timestamp,session_status,session_start_date,session_end_date,elapsed_duration_seconds,duration_minutes,hit_count,blinker_count,subjective_intensity,exposure_notes,symptoms,additional_notes
```
