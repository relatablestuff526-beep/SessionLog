# SessionLog

A minimalist, private, local-first iOS journal for retrospectively recording cannabis sessions, subjective experiences, and symptoms. Built with SwiftUI, SwiftData, and Swift Charts with zero third-party dependencies.

SessionLog is neutral and harm-reduction-oriented. It does not encourage consumption, recommend doses, optimize intoxication, or gamify substance use.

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

- `SessionLog/App/` — App entry point (`SessionLogApp`) and 3-tab `RootView`
- `SessionLog/Models/` — SwiftData `SessionEntry` model and `Symptom` enum
- `SessionLog/Theme/` — OLED dark-mode palette and layout constants
- `SessionLog/Services/` — `AnalyticsService`, `ExportService` (JSON/CSV), and `PrivacyLockManager` (Face ID / passcode)
- `SessionLog/ViewModels/` — `SessionFormViewModel` and `HistoryViewModel`
- `SessionLog/Views/` — Dashboard, Log Session, History, Detail, Analytics, Safety Info, and Privacy Settings
- `SessionLogTests/` — Unit tests for persistence, CRUD, validation, filtering, analytics, export, and privacy lock
- `SessionLogUITests/` — UI tests verifying launch and tab navigation
- `docs/DATA_MODEL.md` — Detailed schema documentation

## Privacy

- All journal entries stay on-device in SwiftData.
- No analytics tracking, no advertising, and no automatic cloud uploads.
- Optional Face ID / device passcode lock.
- User-initiated JSON and CSV export.
- Explicit confirmation required before deleting individual entries or all records.
