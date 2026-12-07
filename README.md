# Life Tracker

Zero-backend habit tracker backed directly by `tracker.json` in this GitHub repository via the GitHub Contents REST API.

- `pwa/`: Cross-device Vite + React + TypeScript + Tailwind PWA (deployed to Cloudflare Pages).
- `macos/`: Native SwiftUI macOS menu bar app (`LifeTrackerMac`) and WidgetKit desktop widget (`LifeTrackerWidget`), generated via `xcodegen` from `macos/project.yml`.
- `tracker.json`: Shared habit state (`daily`, `weekly`, `monthly`, `yearly`) and archived `history`, rolling over at 08:00 local time.
