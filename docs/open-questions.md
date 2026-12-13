# Open questions

When one is answered, move it into `docs/decisions.md`.

- What are the 3 or 4 core flows, and what is in the launch scope versus the cut list? (After research synthesis.)
- Which on-device engines for English: Apple Speech / SpeechAnalyzer, a Whisper-class model, a wav2vec2 phoneme model, or a mix? How do we score pronunciation (GOP, DTW, pitch)?
- How big can bundled or downloaded models be, and do we download them on first run?
- Which languages come after English, and in what order?
- Where do References come from: user-recorded, imported, on-device text-to-speech, or all three?
- Minimum iOS version and supported iPhones (depends on the on-device model choice).
- Business model: free, one-time purchase, or subscription?
- Storage and sync: local only, or optional iCloud sync (still private)?
