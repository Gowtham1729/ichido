# Ichido for iPhone: product brief

Use the [v1 product requirements](prd.md) for launch scope, the four flows and release checks. The [decision log](../decisions.md) explains the choices and [open questions](../open-questions.md) lists what still needs evidence.

## What it is
Ichido helps people practise speaking and pronunciation. You pick something to say, record yourself, compare with a model clip if you have one, and get feedback. It is a native iOS app in SwiftUI.

## Core concepts
These come from the earlier Mac app. Keep them unless the mobile design gives a reason to change.
- **Practice:** one saved sentence in v1.
- **Take:** one recording of the sentence or a selected part.
- **Reference:** an optional model clip to compare against.
- **Review:** playback and any available feedback for a Take, with an optional Reference comparison.

## Principles
- **Private by design.** Everything runs on the phone, including speech recognition and pronunciation scoring. No audio leaves the device.
- **English first, many languages later.** Launch with English, but design the architecture so new languages plug in.
- **Lean.** Every feature earns its place.
- **Fresh design.** The Mac app (`Gowtham1729/voice-coach`) is reference only. This is not a port.

## Why iPhone first
Not because iOS has more users (Android has more worldwide). iPhone users pay more for apps, iOS is about half of phones in Canada and the US, and the on-device AI work (speech recognition, pronunciation scoring) is best done from Swift. Some knowledge carries over from the SwiftUI Mac app. Android comes later, only if people ask for it.

## Research
The [synthesis](../research/synthesis.md) summarises the learner reports, competing apps and on-device speech research behind the PRD.

## Prior work (older Ichido project)
- On-device pronunciation detection research (Nov 20, 2026): https://claude.ai/artifact/FUe4edBLgDnce3VsAwXtaX
- "Build local pronunciation detection" effort (from Nov 24, 2026): swappable, fully on-device engines.
- A UI/UX audit and revamp plan for the Mac app.
