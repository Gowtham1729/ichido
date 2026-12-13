# Decision log

Add each decision at the bottom: date, decision, and why. Do not edit old entries; add a new one that replaces it.

| Date | Decision | Why |
|---|---|---|
| 2026-12-12 | Build for mobile from scratch; stop focusing on the macOS app. | Few people would use a Mac app for speaking practice. |
| 2026-12-12 | Native iOS first. | iPhone users pay more for apps, iOS is about half of phones in Canada and the US, and on-device AI needs deep OS access. |
| 2026-12-12 | SwiftUI, not React Native or Flutter. | On-device speech models and audio work best from Swift; the Mac app's SwiftUI knowledge carries over. |
| 2026-12-12 | Everything runs on-device; no audio leaves the phone. | Privacy is a core promise of the product. |
| 2026-12-12 | Fresh design, not a port of the Mac app (`voice-coach`). | Mobile needs its own flows; the Mac app is reference only. |
| 2026-12-12 | English first; architecture ready for many languages. | Biggest demand first, without boxing us in later. |
| 2026-12-12 | Android later, only if people ask for it. | One platform done well before two. |
| 2026-12-13 | Keep Practice, Take, Reference and Review as core concepts for now. | They worked in the Mac app; revisit only if the mobile design gives a reason. |
| 2026-12-13 | One repo, `ichido`, for all platforms: `ios/` and `android/` folders with shared `docs/` at the root. | Fewer repos to manage; product docs and decisions stay in one place. |
