# Ichido for iPhone: product brief

## What it is
Ichido helps people practise speaking and pronunciation. You pick something to say, record yourself, compare with a model clip if you have one, and get feedback. It is a native iOS app in SwiftUI.

## Core concepts
These come from the earlier Mac app. Keep them unless the mobile design gives a reason to change.
- **Practice:** the item you return to (a sentence, a passage, a word list).
- **Take:** each recording you make of a Practice.
- **Reference:** an optional model clip to compare against.
- **Review:** comparing a Take with the Reference, plus its analysis and feedback.

## Principles
- **Private by design.** Everything runs on the phone, including speech recognition and pronunciation scoring. No audio leaves the device.
- **English first, many languages later.** Launch with English, but design the architecture so new languages plug in.
- **Lean.** Every feature earns its place.
- **Fresh design.** The Mac app (`Gowtham1729/voice-coach`) is reference only. This is not a port.

## Why iPhone first
Not because iOS has more users (Android has more worldwide). iPhone users pay more for apps, iOS is about half of phones in Canada and the US, and the on-device AI work (speech recognition, pronunciation scoring) is best done from Swift. Some knowledge carries over from the SwiftUI Mac app. Android comes later, only if people ask for it.

## Plan
1. **Research.** Three deep-research reports go in `docs/research/`: Grok (learner voices on X and Reddit), ChatGPT Pro (competitor teardown and on-device speech tech on iPhone), Gemini (app store and YouTube reviews, demand by language, learning research).
2. **Synthesis.** Turn the reports into the feature list, the 3 or 4 core flows, launch scope and a cut list, and the tech approach for English plus the path to more languages.
3. **Design.** Screens, possibly explored in Claude Design. The screen-level brief for the first internal build is [grok-prd.md](grok-prd.md).
4. **Build** in SwiftUI.

## Prior work (older Ichido project)
- On-device pronunciation detection research (Nov 20, 2026): https://claude.ai/artifact/FUe4edBLgDnce3VsAwXtaX
- "Build local pronunciation detection" effort (from Nov 24, 2026): swappable, fully on-device engines.
- A UI/UX audit and revamp plan for the Mac app.
