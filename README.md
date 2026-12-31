# SessionLog 2.0

A minimalist, private, local-first iOS journal for **live** and **retrospective** cannabis session tracking, subjective experiences, and symptoms. Built with SwiftUI, SwiftData, and Swift Charts with zero third-party dependencies.

SessionLog is neutral and harm-reduction-oriented. It does not encourage consumption, recommend doses, optimize intoxication, or gamify substance use.

## What's New in 2.0

- **Live Session Tracking:** Start, pause, resume, and end live sessions with `Not Started`, `Active`, `Paused`, and `Completed` lifecycle states.
- **Accurate Timestamp-Based Stopwatch:** Uses monotonic uptime plus persisted wall-clock timestamps so elapsed time remains accurate across backgrounding, device lock, and app termination.
- **Independent Event Counters:** Dedicated Hit Counter and Blinker Counter with large OLED numerals, increment/decrement controls, and strict non-negative clamping.
- **Completion Summary:** Review start/end timestamps, total elapsed duration, hits, blinkers, subjective intensity (1–10), symptoms checklist, and personal notes before saving.
- **Dashboard Integration:** Shows a live Active/Paused Session card with stopwatch, counters, and Resume/View action while a session is in progress.
- **Recovery & Duplicate Prevention:** Persists active state in SwiftData plus a lightweight snapshot to prevent duplicate active or completed records.

## Requirements

- Xcode 15.0 or later (Swift 5.9+)
- iOS 17.0+ deployment target
- No third-party dependencies, API keys, or backend required

## Build & Run

1. Open `SessionLog.xcodeproj` in Xcode.
2. Select the `SessionLog` scheme and an iPhone simulator (iOS 17.0+).
3. Press `Cmd + R` to build and run.

## Running Tests

Press `Cmd + U` in Xcode, or run from the command line on macOS:

```bash
xcodebuild test \
  -project SessionLog.xcodeproj \
  -scheme SessionLog \
  -destination 'platform=iOS Simulator,name=iPhone 15,OS=latest'
```

## Architecture

- `SessionLog/App/` — `SessionLogApp` entry point and 3-tab `RootView` (hosts `LiveSessionManager`)
- `SessionLog/Models/` — SwiftData `SessionEntry`, `SessionStatus`, and `Symptom`
- `SessionLog/Theme/` — OLED dark-mode palette and layout constants
- `SessionLog/Services/` — `LiveSessionManager`, `AnalyticsService`, `ExportService` (JSON/CSV), and `PrivacyLockManager`
- `SessionLog/ViewModels/` — `SessionFormViewModel` and `HistoryViewModel`
- `SessionLog/Views/` — Dashboard, Active Session, Session Summary, Log Session, History, Detail, Analytics, Safety Info, and Privacy Settings
- `SessionLogTests/` — Unit tests for persistence, CRUD, validation, filtering, analytics, export, privacy lock, and live session lifecycle
- `SessionLogUITests/` — UI tests verifying launch, tab navigation, and live session controls
- `docs/DATA_MODEL.md` — Detailed schema and migration documentation

## Privacy

- All journal entries stay on-device in SwiftData.
- No analytics tracking, no advertising, and no automatic cloud uploads.
- Optional Face ID / device passcode lock.
- User-initiated JSON and CSV export.
- Explicit confirmation required before deleting individual entries or all records.
