# SessionLog 3.0 — Premium Edition

A minimalist, private, local-first iOS journal for live and retrospective session tracking, timelines, calendar navigation, and informational analytics. Built exclusively with native Apple frameworks (SwiftUI, SwiftData, Swift Charts, LocalAuthentication) and zero third-party dependencies.

SessionLog is neutral and harm-reduction-oriented. It does not encourage consumption, recommend doses, optimize intoxication, or gamify substance use.

## What's New in 3.0

- **5-Tab Native Navigation:** Home, History, Calendar, Insights, and Settings with a persistent `ActiveSessionBanner` while a session is in progress.
- **Redesigned Home Dashboard:** Greeting, current date, total sessions, total journal time, active session card (or Start Session), personal insights, 7-day weekly overview chart, 3 most recent sessions, and symptom observations.
- **Persisted Session Timelines:** Vertical timeline on every session showing `started`, `paused`, `resumed`, and `ended` events with timestamps, elapsed/paused durations, and counters.
- **Interactive Monthly Calendar:** Month navigation, session dot indicators, today highlight, selected-day list, empty states, and monthly summary.
- **Insights (Swift Charts):** Selectable `7D / 30D / 90D / All` time ranges, sessions per week/month, subjective intensity history, duration history, symptom frequency, and descriptive symptom co-occurrence.
- **Enhanced Journal Entries:** Optional Before Session, After Session, and Additional Context fields.
- **Upgraded History:** Search notes/dates/context/symptoms, filter by date/intensity/symptom, sort newest or oldest first.
- **Privacy Center & Settings:** Adaptive System/Dark/Light theme, selectable accent presets, haptics/stopwatch/calendar preferences, honest local-only storage & backup disclosure, Face ID lock, JSON/CSV export, and confirmed deletion.

## Requirements

- Xcode 15.0 or later (Swift 5.9+)
- iOS 17.0+ deployment target
- Zero third-party dependencies, API keys, or backend required

## Build & Run

1. Open `SessionLog.xcodeproj` in Xcode.
2. Select the `SessionLog` scheme and an iPhone simulator (iOS 17.0+).
3. Press `Cmd + R` to build and run.

## Running Tests

Press `Cmd + U` in Xcode, or run on macOS:

```bash
xcodebuild test \
  -project SessionLog.xcodeproj \
  -scheme SessionLog \
  -destination 'platform=iOS Simulator,name=iPhone 15,OS=latest'
```
