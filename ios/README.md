# Ichido for iPhone

Open `Ichido.xcodeproj` in Xcode and choose the `Ichido` scheme and an iPhone simulator. Run the app. iOS 17 is the deployment target; check the minimum target on a real device before release.

This is the **internal listening build**. The app has three tabs: Library, New and Profile. Settings is inside Profile. To start, open New → Try the sample → Play sample → Practise this line. For your own audio, choose Use a clip, select a range, play the selection, then choose Practise this clip. Tap a Practice in Library to open it; Back returns to Library. In a Practice, tap the large Record button to record a Take. Under Listen, play the reference, your latest Take, or both in order. Tap the same row to pause or resume. After two complete Takes, Before and now plays the last two. All Takes lists every recording, lets you choose which Takes to compare, and is where you delete one. Colors live in `Assets.xcassets`; see `Theme.swift`. All sample and personal audio stays local; no account, model download, server, or speech service is required. Pronunciation tips, word-level tools, automated suggestions, cross-app capture, and bulk deletion are not included.

## Verification

Run from the repository root with full Xcode selected; if command-line tools are the default, set `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` in the shell.

1. Run the shared Ichido test scheme on a **disposable** simulator. The UI suite creates test Practices and tests microphone denial. Pre-deny the simulator’s microphone using `xcrun simctl privacy <UUID> revoke microphone com.gowtham1729.ichido`; do not select a phone with real user data. Example: `xcodebuild -project ios/Ichido.xcodeproj -scheme Ichido -destination 'platform=iOS Simulator,id=<UUID>' -parallel-testing-enabled NO -resultBundlePath /tmp/IchidoQA.xcresult test CODE_SIGNING_ALLOWED=NO`.
2. Storage and comparison rules: `xcrun swiftc -swift-version 6 -default-isolation MainActor ios/Ichido/PracticeStore.swift ios/Tests/PracticeStoreChecks.swift -o /tmp/ichido-checks && /tmp/ichido-checks`.
3. Real AVFoundation trim, export, preview, and sequential two-clip playback on the booted simulator: `sh ios/Tests/run-audio-integration.sh <UUID>`. These tests generate synthetic fixtures; they do not record a human or open a microphone.
4. On a consenting tester’s iPhone: record with the built-in microphone and headphones, interrupt an in-progress Take with an incoming call, hit the 30-second cap, verify hidden words and reachable controls with large text, confirm audible boundaries and order through headphones, then test VoiceOver, large text, and an actual Files provider. Simulator results do not establish device performance or public pronunciation readiness.

See [design decisions and screen checks](../docs/product/internal-design-review.md), [sample audio credits and license](SAMPLE-AUDIO.md), the [product requirements](../docs/product/prd.md) and the [repository instructions](../AGENTS.md).
