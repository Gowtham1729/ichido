# Open questions

When one is answered, move it into `docs/decisions.md`.

- What are the 3 or 4 core flows, and what is in the launch scope versus the cut list? (After research synthesis.)
- Which on-device engines for English? Research points to: known text → expected phones → ZIPA Small phone model → forced alignment → GOP-style confidence, plus pitch/timing DSP with DTW for References. Still open: does ZIPA catch real learner errors or "hear what it expects" (needs a spike), and do we need Apple's SpeechTranscriber at all? See `research/synthesis.md`.
- How big can bundled or downloaded models be, and do we download them on first run?
- Which languages come after Spanish, and in what order? (Spanish is decided; French vs Japanese next, after Gemini.)
- Where do References come from: user-recorded, imported, on-device text-to-speech, or all three? (Leaning: recorded or imported in v1; Apple voices only if good enough.)
- Minimum iOS version and supported iPhones (depends on the on-device model choice).
- Business model: free, one-time purchase, or subscription?
- Storage and sync: local only, or optional iCloud sync (still private)?
- How do we turn any typed English text (names, jargon) into expected sounds on-device?
- Which labelled learner-speech datasets can we legally use to calibrate scores in a paid app?
