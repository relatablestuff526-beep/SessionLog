# Data Architecture & Migration Documentation (SessionLog 6.0.0)

SessionLog 6.0.0 persists all user data locally in SwiftData (`Library/Application Support/default.store`) managed by `PersistenceService`.

## Non-Destructive Migration

- Preserves the bundle identifier (`com.sessionlog.app`) and `default.store` path from v1.0–v3.1.
- Opens `Schema(SessionLogSchemaInfo.models)` directly so existing stores migrate via SwiftData automatic lightweight migration without data loss.
- All newly added fields on `SessionEntry` are optional or defaulted; all new v6.0 models are additive tables.

## Persistent Models (10 Entities)

1. `SessionEntry` — Live and retrospective sessions, counters, subjective intensity, symptoms, before/after/context fields, tags, and cascade-deleted `timelineEvents`.
2. `TimelineEvent` — Persisted lifecycle & check-in events (`started`, `paused`, `resumed`, `note`, `symptom_noticed`, `ended`).
3. `SymptomEntry` — Standalone timestamped symptom observation (category/custom name, 1–10 severity, duration, notes).
4. `JournalNote` — Rich journal entry with title, body, category, tags, pinning, attachment description, and JSON-encoded revision history (`JournalRevision`).
5. `CustomTag` — Reusable user-defined tag.
6. `BreakRecord` — Neutral personal break record with start/end dates, reasons, mood/sleep observations, reflections, and notes.
7. `WellnessEntry` — Daily mood, stress (1–10), hydration cups, and wellbeing notes.
8. `SleepEntry` — Sleep duration hours, 1–5 restfulness rating, and notes.
9. `UserPreference` — Key-value persisted preference record.
10. `BackupMetadata` — Audit log of user-initiated exports (format, encryption status, item count, filename).

## Encrypted Backup Format (`.slbackup`)

`CryptoBackupService` encrypts JSON exports with **AES-256-GCM** using a per-export 32-byte random salt and iterated SHA-256 + HKDF-SHA256 passphrase key derivation via Apple's `CryptoKit`. Passphrases and plaintext payloads are never written to system logs.
