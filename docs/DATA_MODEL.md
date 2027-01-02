# Data Model Documentation (SessionLog 3.1)

SessionLog persists all data locally using **SwiftData** managed by `PersistenceService` (`default.store` in `Library/Application Support`).

## Migration Safety

- Opens `Schema([SessionEntry.self, TimelineEvent.self])` without a single-version `SchemaMigrationPlan` so existing v1.0, v2.0, and v3.0 stores migrate seamlessly via automatic lightweight migration.
- All properties added since v1.0 are optional or carry safe defaults.
- Existing session `id` values are preserved.
- `PersistenceService` ensures the `Application Support` directory exists prior to store open, logs errors via `os.Logger`, surfaces save failures via UI alerts, and never silently deletes user data.

## Entities

### `SessionEntry`

| Property | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `id` | `UUID` (`@Attribute(.unique)`) | Yes | `UUID()` | Unique identifier. |
| `timestamp` | `Date` | Yes | `Date()` | Session date/time. |
| `sessionStartDate` | `Date?` | No | `nil` | Exact live session start timestamp. |
| `sessionEndDate` | `Date?` | No | `nil` | Exact live session end timestamp. |
| `elapsedDuration` | `TimeInterval` | Yes | `0` | Active elapsed seconds (excluding paused intervals). |
| `durationMinutes` | `Int?` | No | `nil` | Optional duration in minutes. |
| `hitCount` | `Int?` | No | `nil` | Optional hit count (`>= 0`). |
| `blinkerCount` | `Int?` | No | `nil` | Optional blinker count (`>= 0`). |
| `sessionStatusRawValue` | `String` | Yes | `"completed"` | Backing value for `SessionStatus`. |
| `pausedAt` | `Date?` | No | `nil` | Timestamp when currently paused. |
| `accumulatedPausedDuration` | `TimeInterval` | Yes | `0` | Total paused seconds. |
| `subjectiveIntensity` | `Int` | Yes | `5` | Self-reported 1–10 intensity. |
| `exposureNotes` | `String?` | No | `nil` | Optional exposure notes. |
| `symptomRawValues` | `[String]` | Yes | `[]` | Backing array for `Symptom`. |
| `additionalNotes` | `String?` | No | `nil` | Optional overall notes. |
| `preMood` / `postMood` | `String?` | No | `nil` | Optional mood before/after session. |
| `preStressLevel` | `Int?` | No | `nil` | Optional 1–10 stress level before session. |
| `preWellbeingNotes` | `String?` | No | `nil` | Optional wellbeing notes before session. |
| `postExperience` / `postObservations` | `String?` | No | `nil` | Optional after-session notes. |
| `environment` / `generalActivity` | `String?` | No | `nil` | Optional context metadata. |
| `tagsCSV` | `String?` | No | `nil` | Comma-separated optional context tags (migration-safe string). |
| `timelineEvents` | `[TimelineEvent]?` | No | `[]` | Cascade-deleted persisted lifecycle and check-in timeline. |

### `TimelineEvent`

| Property | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | `UUID` (`@Attribute(.unique)`) | Yes | Unique event ID. |
| `typeRawValue` | `String` | Yes | `started`, `paused`, `resumed`, `note`, `symptom_noticed`, or `ended`. |
| `timestamp` | `Date` | Yes | Exact event wall-clock timestamp. |
| `detail` | `String?` | No | Optional summary detail (note text, symptom name, or elapsed/paused duration). |
| `session` | `SessionEntry?` | No | Owning inverse relationship to `SessionEntry`. |

## Privacy & Backup Note

SwiftData does not automatically apply application-level encryption. Records stay strictly on-device with zero external transmission or tracking, though system-level device backups may include app data depending on iOS settings. Users can export JSON/CSV backups and restore JSON backups with UUID deduplication in the Privacy Center.
