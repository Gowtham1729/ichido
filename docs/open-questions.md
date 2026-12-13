# Open questions

When one is answered, move it into `docs/decisions.md`.

- What are the 3 or 4 core flows, and what is in the launch scope versus the cut list? (After research synthesis.)
- Which on-device engines for English? Research points to: known text → expected phones → ZIPA Small phone model → forced alignment → GOP-style confidence, plus pitch/timing DSP with DTW for References. Still open: does ZIPA catch real learner errors or "hear what it expects" (needs a spike), and do we need Apple's SpeechTranscriber at all? See `research/synthesis.md`.
- How big can bundled or downloaded models be, and do we download them on first run?
- Minimum iOS and iPhone. ChatGPT recommends dropping Apple's SpeechTranscriber from the core loop, which allows iOS 17 on iPhone 12 or newer.
- Money later: tip jar or one-time unlock (no ads, free at launch)? ChatGPT suggests a free limited version plus a one-time Pro unlock around US$20–30.
- Storage and sync: local only, or optional iCloud sync (still private)?
- How do we turn any typed English text (names, jargon) into expected sounds on-device?
- Which labelled learner-speech datasets can we legally use to calibrate scores in a paid app?
- Launch market and interface language: Japan looks like a key iPhone market (Gemini); do we need a Japanese interface early?
- Reference accents at launch: US only, or US and UK?
- Where do we get commercially usable calibration recordings beyond SpeechOcean762 (Mandarin speakers only)?
