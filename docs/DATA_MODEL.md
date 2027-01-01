# Data Model Documentation (SessionLog 3.0)

SessionLog persists all data locally using **SwiftData** with `SessionLogSchemaV3` and `SessionLogMigrationPlan`.

## Migration Safety

- All v2.0 and v3.0 properties are optional or carry safe defaults so existing v1.0/v2.0 stores migrate non-destructively.
- Existing session `id` values are preserved.
- `SessionLogApp` never deletes or resets the store on migration errors.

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
| `preMood` | `String?` | No | `nil` | Optional mood before session. |
| `preStressLevel` | `Int?` | No | `nil` | Optional 1–10 stress level before session. |
| `preWellbeingNotes` | `String?` | No | `nil` | Optional wellbeing notes before session. |
| `postMood` | `String?` | No | `nil` | Optional mood after session. |
| `postExperience` | `String?` | No | `nil` | Optional subjective experience after session. |
| `postObservations` | `String?` | No | `nil` | Optional personal observations after session. |
| `environment` | `String?` | No | `nil` | Optional environment context. |
| `generalActivity` | `String?` | No | `nil` | Optional activity context. |
| `timelineEvents` | `[TimelineEvent]?` | No | `[]` | Cascade-deleted persisted lifecycle timeline. |

### `TimelineEvent`

| Property | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | `UUID` (`@Attribute(.unique)`) | Yes | Unique event ID. |
| `typeRawValue` | `String` | Yes | `started`, `paused`, `resumed`, or `ended`. |
| `timestamp` | `Date` | Yes | Exact event wall-clock timestamp. |
| `detail` | `String?` | No | Optional summary detail (e.g. elapsed/paused duration). |
| `session` | `SessionEntry?` | No | Inverse relationship to owning `SessionEntry`. |

## Privacy Note

SwiftData does not automatically apply application-level encryption. Records stay strictly on-device with zero external transmission or tracking, though system-level device backups may include app data depending on iOS settings.
