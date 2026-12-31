# Data Model Documentation

SessionLog persists all data locally using **SwiftData** with a single primary `@Model` entity: `SessionEntry`.

## `SessionEntry`

| Property | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | `UUID` (`@Attribute(.unique)`) | Yes | Unique identifier for the journal entry. |
| `timestamp` | `Date` | Yes | Retrospective date and time of the session. |
| `durationMinutes` | `Int?` | No | Optional session duration in minutes (`1...1440` when provided). |
| `hitCount` | `Int?` | No | Optional retrospective hit count (`1...200` when provided). |
| `subjectiveIntensity` | `Int` | Yes | Self-reported subjective intensity rating clamped to `1...10`. |
| `exposureNotes` | `String?` | No | Optional free-text notes about context or exposure. Whitespace-only values are normalized to `nil`. |
| `symptomRawValues` | `[String]` | Yes | Backing array of raw `Symptom` string identifiers for SwiftData compatibility. |
| `additionalNotes` | `String?` | No | Optional free-text notes describing the overall experience. |
| `createdAt` | `Date` | Yes | Creation timestamp. |
| `updatedAt` | `Date` | Yes | Last modification timestamp. |

### Computed Properties

- `symptoms: [Symptom]` — Converts `symptomRawValues` to strongly typed `Symptom` values. Setting this property deduplicates entries and enforces mutual exclusivity for `.noneNoticed`.
- `hasSevereSymptoms: Bool` — Returns `true` when any recorded symptom is marked severe (`racingHeart`, `chestDiscomfort`, `shortnessOfBreath`, `confusion`).
- `formattedDuration: String?` — Formats `durationMinutes` into readable text (e.g., `"25 min"`, `"1 hr 15 min"`).

## `Symptom`

Raw-value enum (`String`, `CaseIterable`, `Codable`, `Identifiable`):

- `racing_heart` — Racing heart *(severe)*
- `anxiety` — Anxiety
- `dizziness` — Dizziness
- `nausea` — Nausea
- `coughing` — Coughing
- `dry_mouth` — Dry mouth
- `confusion` — Confusion *(severe)*
- `headache` — Headache
- `chest_discomfort` — Chest discomfort *(severe)*
- `shortness_of_breath` — Shortness of breath *(severe)*
- `other` — Other
- `none_noticed` — No symptoms noticed *(mutually exclusive)*

## Export Formats

### JSON

Array of `SessionEntryExportDTO` objects with ISO-8601 timestamps (including fractional seconds), human-readable symptom display names, and pretty-printed sorted keys.

### CSV

Header row:
```csv
id,timestamp,duration_minutes,hit_count,subjective_intensity,exposure_notes,symptoms,additional_notes
```
Fields containing commas, quotes, or newlines are RFC 4180 escaped. Multiple symptoms are semicolon-separated.
