# SessionLog 6.0.0

A comprehensive, neutral, local-first native iOS personal utility platform combining retrospective session journaling, live session tracking, break tracking, wellness & comfort tools, harm-reduction education, symptom documentation, advanced analytics, encrypted backups, and privacy protection.

Built exclusively with native Apple frameworks (**SwiftUI**, **SwiftData**, **Swift Charts**, **CryptoKit**, **AVFoundation**, **AppIntents**, **LocalAuthentication**, **UniformTypeIdentifiers**) and **zero third-party dependencies**.

## Product Boundaries

- Neutral personal utility and educational platform.
- Never encourages consumption or recommends products, strains, potency, doses, or consumption methods.
- No dispensary discovery, purchasing, or supplier integrations.
- No consumption challenges, streak rewards, or consumption goals.
- No medical diagnoses or unsupported causal claims.

## Modules Implemented in 6.0.0

1. **Universal Dashboard:** Rearrangeable & toggleable widgets, `Standard` / `Compact` / `Focus` layouts, display density, customizable accent presets.
2. **Live Session Tracking:** Start/pause/resume/complete lifecycle, timestamp-based stopwatch, hit & blinker counters with **Undo & Correction History**, quick timestamped notes, in-session symptom check-ins, and discard action.
3. **Break Tracker:** Neutral personal break log with start/end dates, reasons, mood/sleep observations, reflections, and historical comparisons.
4. **Wellness Center:** Mood/stress/hydration check-ins, sleep journal, and personal wellness history.
5. **Focus & Comfort Toolkit:** Guided box breathing, 5-4-3-2-1 grounding checklist, synthesized calming ambient audio (`AVAudioEngine`), concentration timer, low-stimulation mode, brightness slider, and reflection prompts.
6. **Cannabis Knowledge Center:** Searchable offline encyclopedia covering 12 neutral topics with uncertainty notes and jurisdiction/review-date labels.
7. **Symptom Journal:** Standalone timestamped symptom documentation (11 categories + custom), 1–10 severity, duration, charts, and search.
8. **Safety Center:** 911 & Poison Control (`1-800-222-1222`) shortcuts, configurable Trusted Contact, Emergency Information Card, accessible directly from the lock screen without authentication.
9. **Advanced Analytics:** `7D / 30D / 1Y / All / Custom` ranges, weekly/monthly/yearly charts, time-of-day, retrospective counter history, sleep & stress trends, symptom frequency & co-occurrence.
10. **Personal Journal:** Rich notes with categories, tags, pinning, automatic revision history, search, and PDF export.
11. **Privacy Vault:** Face ID / Passcode lock, automatic lock timeout, App Switcher sensitive-content hiding, **AES-256-GCM** encrypted backup exports (`.slbackup`) & validated import, Storage Health readout, and confirmed deletion.
12. **Report Generator:** PDF, CSV, and JSON reports across 6 categories with live preview and explicit privacy warning before sharing.
13. **Global Search:** Unified search across sessions, journal notes, symptoms, tags, break records, timeline events, and knowledge articles with saved searches.
14. **Apple Ecosystem:** Native iOS 17 `AppIntents` & Shortcuts (`LogHydrationIntent`, `OpenSafetyCenterIntent`), Share Sheet, Haptics.

## Build & Test

Open `SessionLog.xcodeproj` in Xcode 15+ (iOS 17.0+), select the `SessionLog` scheme, and press `Cmd + R` (run) or `Cmd + U` (test).
