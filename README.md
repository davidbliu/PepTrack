# PepTrack

PepTrack is an iOS app (SwiftUI + Firebase) for tracking meals and nutrition goals. It logs meals, tracks progress toward nutrition goals, and uses an XP/achievement system to keep users engaged.

## Features

- **Meal logging** — record meals and track nutrition data
- **Goals** — set and monitor nutrition goals
- **XP & achievements** — earn XP and unlock achievements for consistent tracking
- **Auth** — user accounts backed by Firebase
- **Profile** — manage personal settings and progress

## Project structure

- `PepTrack/AppShell` — top-level app scaffolding
- `PepTrack/Auth` — authentication
- `PepTrack/Goals` — nutrition goal tracking
- `PepTrack/Logs` — meal/activity logs
- `PepTrack/MealTab` — meal logging UI
- `PepTrack/Models` — data models
- `PepTrack/Profile` — user profile
- `PepTrack/ViewModel` — view models

## Requirements

- Xcode
- Firebase project configured via `GoogleService-Info.plist`

## Code quality

See [`PepTrack/Code_Quality.md`](PepTrack/Code_Quality.md) for style, dead-code, and duplicate-code check workflows.
