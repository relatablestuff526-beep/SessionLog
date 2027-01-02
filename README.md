# SessionLog 3.1

A minimalist, private, local-first iOS journal for live and retrospective session tracking, timelines, calendar navigation, and informational analytics. Built exclusively with native Apple frameworks (SwiftUI, SwiftData, Swift Charts, LocalAuthentication, UniformTypeIdentifiers) and zero third-party dependencies.

SessionLog is neutral and harm-reduction-oriented. It does not encourage consumption, recommend doses, optimize intoxication, or gamify substance use.

## What's New in 3.1

- **Persistence & History Reliability Fixes:**
  - Replaced the single-version `SchemaMigrationPlan` with automatic SwiftData lightweight migration via `PersistenceService` so existing v1.0/v2.0/v3.0 stores open without rejecting prior schema hashes.
  - Ensures `Library/Application Support` exists before opening `default.store`.
  - Eliminated silent `try? context.save()` calls across the app — all saves log errors and surface alerts if anything fails.
  - Fixed inverse relationship double-insertion on `TimelineEvent` and flushed pending changes on app `.inactive`/`.background`.
  - Sequenced `.fullScreenCover` dismissal before presenting the `SessionSummaryView` sheet.
  - Allowed `hitCount == 0` when editing/saving sessions, fixed modal `Cancel` dismissal, and cleared active session pointers when deleting all records.
- **New Features:**
  - Live **Quick Notes** and **In-Session Symptom Check-Ins** persisted directly onto the session timeline (plus **Discard Session** option).
  - **In Progress** section and `+` quick-log button inside **History**, plus a **Concerning** symptoms filter chip.
  - **Calendar `+` / Add** button to log entries directly on the selected date.
  - Optional reusable **Context Tags** (searchable, exported/imported in JSON & CSV).
  - **JSON Backup Import** with UUID deduplication in Privacy Center.
  - **Storage Health** readout (saved sessions, timeline events, local store size, last verified save).
  - **Share Entry Summary** (plain-text neutral summary with disclaimer) and **Before → After** mood card on `SessionDetailView`.
  - **Time of Day** informational chart in **Insights**.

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
