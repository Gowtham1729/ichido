# Research

File names follow one pattern: `<ai>-<round>-<kind>.<ext>`.
- `<ai>`: `grok`, `chatgpt` or `gemini`.
- `<round>`: 1 for the first report, 2 for the first follow-up, and so on.
- `<kind>`: `report` for the first deep research, `followup` for answers to our follow-up prompts.

When an AI gives a PDF, the PDF is the original and a `.md` with the same name is a text copy, so agents and search can read it.

| File | What it is |
|---|---|
| `grok-1-report.pdf` / `.md` | Grok: learner voices from X, Reddit and reviews (complaints, wishes, why people quit, language demand). |
| `grok-2-followup.pdf` / `.md` | Grok: deeper search on X, user groups, shadowing, money, privacy, accent goals, progress. |
| `chatgpt-1-report.md` | ChatGPT: competitor teardown and on-device speech tech on iPhone. Its source links were lost in the export; the broken citation markers were removed, nothing else changed. |
| `chatgpt-2-followup.md` | ChatGPT: ZIPA risk, model licences and sizes, text-to-phones, dropping SpeechTranscriber, calibration data, Reference voices, pitch tracking, score stability, pricing. Broken citation markers removed, nothing else changed. |
| `gemini-1-report.pdf` / `.md` | Gemini: App Store, Google Play and YouTube reviews, demand by language and country, iPhone share by country, learning research. The `.md` is an automatic text extract; use the PDF for its tables and charts. |
| `gemini-2-followup.pdf` / `.md` | Gemini: on-device competitors, BoldVoice Practice My Text, Reference voices, pricing, Japan, immigrants, feedback design, accents, Bluetooth mics. The `.md` is an automatic text extract. |
| [`synthesis.md`](synthesis.md) | What all reports add up to, positions taken, open questions, and the follow-up prompts. |
