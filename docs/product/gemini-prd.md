# Ichido for iPhone — Product Requirements Document (`gemini-prd`)

> **Status:** Initial PRD draft (solidified through 3 Devil's Advocate review rounds). Built on [brief.md](brief.md), [decisions.md](decisions.md), [open-questions.md](open-questions.md), and [synthesis.md](../research/synthesis.md).
> **How to read this doc:** Items marked **[Locked]** come from [decisions.md](decisions.md) and are not reopened here. Items marked **[Proposal]** are new product or UX choices suggested in this PRD for owner approval. Plain language is used throughout; technical terms are explained in plain English right where they appear.

---

## 1. Why Ichido Exists (and Why People Will Come Back)

### The core problem
Adults who already speak English at an intermediate or advanced level often have a concrete, high-stakes goal: *say tomorrow's interview answer, meeting update, or presentation opener clearly without being asked to repeat themselves.*

Existing apps fail them in four ways:
1. **Fake or inconsistent scores** — inflated "90% native" grades or erratic rejections with no easy way to verify by ear.
2. **Rigid drills instead of their own words** — courses and chatbots do not let them rehearse the exact sentences they need at 9 a.m.
3. **Clumsy manual workarounds** — learners currently juggle YouTube clips, Voice Memos, and retyping half-sentences to practise one tricky phrase.
4. **Paywalls, logins, and cloud uploads** — surprise renewals, account walls, server delays, and voice recordings sent to third-party servers.

### The Ichido thesis
**Build the entire app around the second Take.**
A learner brings a real sentence, hears an example or a human Reference clip, records Take 1, sees and *hears* 1–2 high-impact adjustments, isolates a tricky phrase if needed, records Take 2, and immediately hears the difference between Take 1 and Take 2.

- **Main pitch [Locked]:** Trustworthy, ear-verifiable feedback on your own sentences.
- **Supporting promise [Locked]:** Everything runs on the iPhone — no account, no cloud, no ads, works in airplane mode from the first launch.
- **Target users at launch [Locked]:** Intermediate-to-advanced adults in the US and Canada rehearsing work, interview, presentation, or study lines. (Early coaching test in Japan follows separately.)

### UI Wording Glossary (why each label is worded this way)
Because Ichido avoids confusing jargon and prepares for future translations, every user-facing word has a clear reason:

| UI Label | Plain meaning | Why this wording |
|---|---|---|
| **Practice** | One sentence you return to. | Calm and active; avoids school-like words like "Lesson" or "Drill". |
| **Take** | One recording you make. | Borrows from film/music — implies retrying is normal, not failure. |
| **Reference** | A real human recording you compare against. | Clearly distinguishes a chosen human model from synthetic audio. |
| **Example voice** | The iPhone's built-in spoken voice. | Signals "one way to hear it", never "the one correct accent" **[Locked]**. |
| **Good / Try again / Not sure** | The three feedback levels. | Honest and actionable; avoids fake `%` scores and harsh red "Wrong" stamps **[Locked]**. |
| **Focus** | The 1–2 highest-impact issues shown on top. | Guides the next Take without overwhelming the learner. |
| **Recall** | Hiding the text so you speak from memory. | Plain English for memory practice (clearer than "Blind mode"). |
| **Set** | A small group of sentences (e.g., an interview script). | Short, familiar word that fits one-sentence-at-a-time practice. |

---

## 2. Core Concepts, Data Model & Integrity Rules

Keep the four concepts from [brief.md](brief.md) **[Locked]**, plus lightweight **Set** grouping **[Proposal]**:

| Concept | Plain meaning | Key local fields |
|---|---|---|
| **Practice** | One English sentence you return to. | `id`, `text`, `languageCode` (`en`), `createdAt`, `updatedAt`, `isArchived`, `favoriteTakeId`, `customPronunciations` (per-word user overrides), `setId` (optional), `orderInSet`, `lastPracticedAt` |
| **Reference** | Optional real human audio clip for the same sentence (recorded live or imported audio). Separate from Example voice. | `id`, `practiceId`, `audioFilePath`, `durationSec`, `sourceType` (`recorded` / `importedAudio` / `bundledStarter`), `trimStartSec`, `trimEndSec`, `analysisStatus` (`aligned` / `playbackOnly`), `alignmentNote`, `cachedWordAnchors`, `cachedPitchTrack` |
| **Take** | One recording you make of a Practice (or an isolated phrase inside it). | `id`, `practiceId`, `audioFilePath`, `createdAt`, `durationSec`, `scope` (`fullSentence` or `phraseSpan(startDisplayIndex, endDisplayIndex)`), `inputRoute` (e.g., `iPhone Mic`, `AirPods HQ`, `AirPods Narrowband`), `sampleRateHz`, `recallModeUsed` (`bool`), `reviewId` |
| **Review** | Deterministic on-device analysis for one Take. | `id`, `takeId`, `analyzedText` (frozen snapshot of the sentence checked), `engineVersion`, `status` (`ok` / `noSpeech` / `mismatch` / `poorAudio`), `highlightedIssues` (0–2 items), `displayTokenResults` (status + timestamps + spoken-token breakdown), `prosodyComparison` (optional: pause notes, relative pitch contour delta) |
| **Set** **[Proposal]** | Optional folder/script (e.g., *"Monday Interview"*) created manually or automatically when pasting multiple sentences. | `id`, `title`, `createdAt` |

### Text-to-Spoken Token Alignment (`DisplayToken ↔ [SpokenToken]`) **[Proposal]**
Real business sentences contain numbers, money, percentages, abbreviations, and hyphenated words (for example: *"In Q3 2026, Dr. Lee grew ARR by 15% ($2.4M)."*). One written word like `$2.4M` expands into five spoken words (`two point four million dollars`).
- Store a **1-to-many mapping**: each visible `DisplayToken` (its exact character range in `Practice.text`) maps to one or more `SpokenToken` items that go to the pronunciation engine.
- **Display status rule:** A `DisplayToken`'s status is the strictest result across its spoken parts: if any spoken part is `Try again` → `Try again`; else if any is `Not sure` → `Not sure`; else `Good`. Tapping `$2.4M` plays the full spoken span and lists the spoken parts inside the Word Drawer.

### Data Integrity & Local Audio Storage **[Proposal]**
- **Audio format — Native Lossless ALAC (`.caf`) at 24 kHz:**
  - During recording, capture 16 kHz mono Float32 PCM *(raw uncompressed audio)* in memory (resampled from hardware 48 kHz / 8 kHz via `AVAudioConverter`) and feed it straight to the scoring engine immediately on Stop (zero re-decoding delay).
  - Save Takes and References on disk using Apple's native **Apple Lossless (`kAudioFormatAppleLossless`) in `.caf`** at **24 kHz mono 16-bit** (downsampling 24 → 16 kHz transiently only if a user later re-analyses an old Take). Why 24 kHz ALAC `.caf` instead of 16 kHz or AAC `.m4a`?
    1. **Crisper ear playback:** 16 kHz audio cuts off frequencies above 8 kHz, dulling crisp English airflow sounds (`/s/`, `/ʃ/`, `/f/`, `/θ/`) on headphones; 24 kHz preserves detail up to 12 kHz while keeping a 15-second Take at only ~300–400 KB.
    2. **Zero timestamp drift:** AAC adds hidden encoder priming padding (~44–132 ms) that shifts word-clip slicing; ALAC is sample-accurate.
    3. **Zero external codec needed:** Built natively into iOS `AVAudioFile` (unlike FLAC encoding, which iOS does not support natively). *(Implementation note: configure `AVAudioFile` with `AVEncoderBitDepthHintKey: 16`, not `AVLinearPCMBitDepthKey`, which throws Core Audio error `-50`.)*
  - When a user taps **Export clip** (to send to a human teacher), transcode that one clip on the fly to standard `.m4a` (AAC) so it plays cleanly in WhatsApp, iMessage, Android, and browsers.
- **Editing Practice text after Takes exist:**
  - Every `Review` freezes `analyzedText` so older Takes never corrupt or misalign.
  - If the learner edits a sentence that already has Takes, show a clear 2-choice dialog: **"Save as new Practice"** (recommended when wording changes) or **"Update text (keep older Takes as recorded)"** (for fixing a small typo; optionally re-analyse the latest Take).
- **Engine updates (`engineVersion`):** Keep saved Reviews frozen with their original `engineVersion` so past feedback never changes silently behind the user's back. If a newer engine ships in an app update, show a subtle optional **"Re-check"** button on old Takes.
- **Strict privacy boundary [Locked]:** Store metadata in local SQLite (via GRDB for clean, tested migrations) and audio files in `Application Support/IchidoAudio/` with `NSFileProtectionCompleteUntilFirstUserAuthentication` and `isExcludedFromBackup = true` (excluded from iCloud/device cloud backups so audio never leaves the phone).

---

## 3. Non-Linear App Architecture, Screen Map & State Matrix

Real learners do not practise linearly. Sometimes they paste a 4-sentence interview intro; sometimes they record immediately; sometimes they tap one stubborn word 4 times; sometimes they hide the text to test memory; sometimes they open Ichido just to review yesterday's tricky words.

Ichido uses a **lean NavigationStack** (no cluttered 5-tab bar) built around one calm **Practice Studio**.

```mermaid
flowchart TD
    FirstRun["First Run Quick Start\n(Type sentence OR 3 starter sentences\nwith bundled human References)"] --> Studio
    Home["Home\n(Recent Practices, Sets,\nTricky Words Shelf, + New)"] --> Studio
    Home --> SetDetail["Set View\n(Ordered Sentences +\nPlay Full Script)"] --> Studio
    NewSheet["New / Split Practice Sheet\n(1 sentence → Studio;\n2+ sentences → Split into Set)"] --> Studio

    subgraph Studio["Practice Studio (Non-Linear Workspace)"]
        Listen["Listen\n(Example Voice or Reference)"]
        Record["Record Take\n(Preparing Mic → Recording)"]
        Review["Review\n(Focus Card + Tappable Words +\nSounds / Rhythm & Pitch)"]
        Isolate["Phrase Isolation\n(1–4 words loop & mini-Take)"]
        Recall["Recall Mode\n(Visible / First-Letter / Hidden)"]
    end

    Studio --> WordDrawer["Word Detail Drawer\n(Play Word, Sound Tips,\nIsolate, Override)"]
    Studio --> RefSheet["Reference Sheet\n(Record Live / Import Audio + Trim)"]
    Studio --> HistorySheet["Take History & Compare Sheet\n(First→Latest, Any Two, Star, Export)"]
    Home --> Settings["Settings\n(Voices Guide, Default Mic,\nOpen Source Licences)"]
```

### Complete Screen Inventory (7 Views/Sheets Total)
1. **First-Run Quick Start (first launch only):** Zero login, zero survey, zero paywall. Shows *"What's one sentence you want to say clearly today?"* with a text input + **3 realistic starter sentences** (*Work update*, *Interview intro*, *Tricky vowel/consonant line*). Each starter sentence ships with a **bundled, clean, clear-rights adult human Reference clip** (~70 KB each, ~210 KB total — e.g., commissioned voice talent or verified CC0 clear speech, never synthetic TTS) plus pre-computed alignment/pitch metadata (or lazy analysis only on tap) so cold launch stays strictly `< 1.0 s` while letting new users experience Reference A/B replay and Rhythm & Pitch on Day 1.
2. **Home:**
   - Primary action: **"New Practice"** button (always reachable at bottom).
   - **Recent Practices & Sets** list (shows title/sentence, Take count, last practised date, and subtle badge if a Reference is attached).
   - **Tricky Words Shelf** **[Proposal — lightweight v1.0]:** Compact horizontal row of words needing practice (a simple SQLite query, zero extra ML).
     - **Clearing & deduplication rules:** Pull `Try again` words **only from each non-archived Practice's latest valid full-sentence Review**, excluding words with a user override (*"Accept how I say this word"*). Fixing a word in Take 2 immediately removes it from the shelf. Deduplicate by lowercase word (linking to the most recently practised Practice), and **hide the shelf completely** when 0 tricky words exist.
   - Top-right **Settings** gear.
3. **New / Split Practice Sheet:** Paste or type text.
   - If 1 sentence (recommended 3–25 words; soft note above 30 words): creates a Practice and opens Studio immediately.
   - If 2+ sentences detected (via local `NLTokenizer`): offers one-tap **"Split into N Practices in a Set"** (with an optional Set title) so learners can paste an entire interview answer without losing context.
4. **Set View (for multi-sentence scripts) [Proposal]:**
   - Ordered list of sentences in the Set, each with a compact status pill (`Not recorded` / `1 focus` / `All clear`). Tap any sentence to open Studio, where a subtle **`Next →`** chip steps smoothly to the next sentence.
   - **`[▶ Play Full Script]`** button: enabled once **≥2 sentences** in the Set have a valid Take. Plays your Favourite (or Latest valid) Take for each recorded sentence back-to-back, highlighting the active sentence as it plays. If only part of the Set is recorded, shows a small `"2 of 4 recorded"` note and skips unrecorded sentences (**never** splices synthetic Example voice between your real Takes).
   - **Deleting a Set:** Always asks a 2-option confirmation — **"Ungroup sentences (keep Practices)"** vs. **"Delete Set and all sentences"** — so users never lose recordings by accident.
5. **Practice Studio (Main Screen):** Strictly organized into **3 calm vertical zones** so it never feels like an airplane cockpit on smaller iPhones (iPhone 12/13 mini + Dynamic Type):
   - **Top Bar (minimal):** Back (or Set title + `Next →`), **Recall (Eye icon)**, **History/Takes icon** (shows count), and **`•••` menu** (Add/Replace Reference, Listen-First toggle, Edit sentence, Export latest clip).
   - **Middle Canvas (scrollable, adapts by state):**
     - Focus Card (max 1–2 issues, or All-Good / Mic-Tip / Recovery card)
     - Interactive Sentence Card (every word tappable)
     - Compact Playback Strip (`[▶ Example (US/UK)]` or `[▶ Reference]` + `0.75x / 1.0x` when audio exists)
     - `Sounds | Rhythm & Pitch` segmented switch *(shown ONLY when a Take is reviewed AND an aligned Reference exists)*
   - **Bottom Anchored Dock (always steady):** Live Mic Route pill (`iPhone Mic` / `AirPods HQ` / `AirPods Narrowband ⚠️`) + One-Tap **Record / Stop** button (+ compact Play Latest button beside it after Take 1).
6. **Word Detail Drawer (Bottom Sheet):** Opens when tapping any word in the sentence.
7. **Take History & Compare Sheet / Reference Sheet / Settings:** Dedicated sheets so secondary controls stay off the main Studio canvas.

### Practice Studio UI State Matrix (All 10 States Defined)

| State | Middle Canvas | Bottom Dock | Special Rules |
|---|---|---|---|
| **1. Empty (0 Takes)** | Sentence card + compact Example/Reference playback strip + calm hint *"Listen once, then tap Record."* | Mic badge + **Record** button | No empty score boxes or placeholders. |
| **2. Preparing Mic** | Sentence stays visible; subtle *"Connecting mic…"* status pill | Pulsing disabled Stop/Cancel button | Bridges the 0.6–1.5 s Bluetooth A2DP→HFP switch so the user's first word is never cut off. Fires a light haptic + turns live red the instant non-zero audio buffers arrive. |
| **3. Recording** | Sentence stays crisp and readable (or hidden if Recall is on); all other buttons dimmed | Live waveform level bar + **Stop** button + timer | Soft warning chime/tint at 17s; auto-stops cleanly at 20s with ~200 ms tail padding so final consonants (`/t/`, `/d/`, `/s/`) aren't clipped. |
| **4. Analysing** | Latest Take audio is **immediately playable**; calm inline spinner over Focus Card slot (only shown if >300 ms) | Record button ready | Target `< 1.0 s` warm on iPhone 12. |
| **5. Listen-First Hold** *(optional toggle)* | Sentence visible without coloured/underlined labels; shows `[▶ Hear your Take]` + `[Reveal feedback]` | Record button ready | **Auto-skipped** if Review status is `noSpeech`, `mismatch`, or `poorAudio` (never ask someone to self-check silence). |
| **6. Review: Focus Issues** | 1 (at most 2) Focus Cards + Interactive Sentence (with `Good` / `Try again` / `Not sure` indicators) | Mic badge + Play Latest + **Record Take N+1** | Tapping any word opens Word Drawer. |
| **7. Review: All Good** | Calm 1-line Focus Card: *"Clear across all checked sounds. Listen back for flow, or try Recall mode."* | Same as State 6 | No fake confetti or `%` score. |
| **8. Review: Mostly/All Not Sure** | 1 actionable card explaining *why* (e.g., *"Bluetooth narrowed the audio — switch to iPhone mic for clear s/sh/th feedback"* or *"Room noise was high"*) | Mic badge highlighted + Record | Full playback still works; zero false `Try again` flags. |
| **9. Review: No Speech / Mismatch** | Calm inline recovery card (*"We couldn't match your recording to this sentence — check your mic or try again"*) | Record button prominent | **Zero** words marked `Good`. Take excluded from `First → Latest` comparison. |
| **10. Phrase Isolation** | Full sentence dimmed except selected 1–4 words; `[← Expand]` / `[Expand →]` pills + Loop Playback + Mini-Review | **Record phrase** + `[Back to full sentence]` | Zero drag-to-select gesture conflicts with scrolling! |

---

## 4. Detailed Core Flows & Interaction Rules

### Flow 1: Create a Practice, Hear an Example & Optional Reference
- **Example voice (`AVSpeechSynthesizer`) [Locked]:**
  - Picks the highest-quality installed voice for `en-US` and `en-GB` (`.premium` → `.enhanced` → `.default`), defaulting to US where available.
  - Speed toggle uses `AVSpeechUtterance.rate` (calibrated normal vs. slower speed — *never* `AVAudioUnitTimePitch`, which only applies to audio files).
  - Always labelled **"Example voice"**, never "Correct pronunciation".
  - If only Apple's basic Compact voice is installed, Settings (and a subtle info icon beside the voice toggle) explains in 3 plain steps how to download Apple's free Enhanced/Premium voice in iOS Settings.
- **Real Reference clip (human audio) [Locked]:**
  - Two v1.0 ways to add a Reference: **(1) Record live in-app** (e.g., a coach or friend speaking the line), or **(2) Import an audio file** (`.m4a`, `.wav`, `.mp3`, `.caf` from Files or Voice Memos) with a clean waveform **Trim slider** (target 2–15 seconds).
  - Speed toggle (`0.75x` / `1.0x`) uses `AVAudioUnitTimePitch` (slows audio **without** changing voice pitch).
  - **Reference Analysis Gate (critical safety check):** When a Reference is added or trimmed, Ichido runs the audio quality check + ZIPA alignment + YIN voiced-pitch clarity check on it:
    - If clean and matching the sentence → `analysisStatus = .aligned` (unlocks word-level A/B slicing AND the `Rhythm & Pitch` tab).
    - If noisy, background music interferes, or wording differs from the text → `analysisStatus = .playbackOnly` (keeps full Reference playback & looping, and hides unreliable word-slicing / pitch overlays with a plain note: *"Background sound or different wording kept us from lining up every word — you can still play and loop the full clip."*).

### Flow 2: Record a Take (Turn-Based Audio Reliability)
- **Active mic visibility [Locked]:** Live badge always shows active input (`iPhone Mic`, `AirPods · HQ`, `AirPods · Narrowband ⚠️`).
  - On **iOS 26+**: tapping opens Apple's native `AVInputPickerInteraction`, and audio session requests `.bluetoothHighQualityRecording` + `.allowBluetoothHFP` (checking `bluetoothMicrophoneExtension.highQualityRecording.isSupported` at runtime; gracefully falls back in the EU or on older AirPods).
  - On **iOS 17–25**: tapping shows an inline sheet showing the active route and a 1-tap **"Use iPhone Mic for clearer checks"** toggle. When enabled, configure `.playAndRecord` with `[.allowBluetoothA2DP, .defaultToSpeaker]` and **omit** `.allowBluetooth` / `.allowBluetoothHFP` — keeping crisp stereo AirPods playback (with zero 1-second HFP switch delay) while recording wideband 48 kHz audio from the built-in iPhone mic.
- **Turn-based `AVAudioSession` switching & matched playback loudness:**
  - Listen mode uses `.playback` (full stereo quality; never degrades AirPods into muffled phone-call audio while listening).
  - Record mode switches to `.playAndRecord` (using `.default` mode when `.bluetoothHighQualityRecording` is active — required by Apple — and `.measurement` mode when recording on the built-in iPhone mic for clean, unprocessed speech capture).
  - **Playback-only loudness matching:** Because `.measurement` mode disables iOS automatic gain control, Takes recorded at arm's length can sound quieter than Example voices or studio References. Apply gentle **playback-only loudness normalization** (RMS/peak gain matching inside `AVAudioEngine` playback without modifying the stored audio file) so `Reference → Your Take` A/B playback always sounds balanced.
  - Call `setPrefersNoInterruptionsFromSystemAlerts(true)` while recording; observe `AVAudioSession.routeChangeNotification` and `interruptionNotification` to rebuild `AVAudioEngine` taps cleanly on any switch or incoming call.
  - Capture audio via `AVAudioEngine`, convert hardware sample rate (e.g., 48 kHz or 8 kHz) to **16 kHz mono Float32 PCM (uncompressed audio)** in memory for analysis (and save 24 kHz mono ALAC on disk), wait for live non-zero buffers before leaving **`Preparing Mic`**, and keep capturing ~200 ms after Stop so final consonants are never chopped off.

### Flow 3: Review, Word Drawer, Phrase Isolation & Rhythm/Pitch
- **Visual signifiers (never colour alone) [Locked]:**
  - `Good`: clean neutral text (check icon inside Word Drawer).
  - `Try again`: solid amber/coral underline + small dot marker.
  - `Not sure`: dashed muted underline + subtle `?` marker.
- **Focus Card (at most 1–2 issues) [Locked]:** Ranked by **Functional Load** (how much a sound mix-up hurts real-world understanding — see Section 6). Each Focus Card includes:
  - Plain-English explanation (*"In **walk**, the middle vowel sounded closer to **work**."*).
  - One hand-written tip describing what to try (*"Try dropping your jaw slightly lower and keeping your tongue back."* — never claiming to know exact unseen tongue position).
  - Four compact actions: **`[▶ Yours]`**, **`[▶ Example / Ref]`**, **`[⇄ Compare]`**, **`[Isolate]`**.
- **Exact `[⇄ Compare]` behavior (no ambiguity):**
  - If an aligned **Reference** exists → plays `Reference word → Your Take word` back-to-back (300 ms pause between).
  - If **no Reference** exists → plays `Example voice (word/phrase) → Your Take word` back-to-back (or `Previous valid Take → Latest Take` when comparing progress in History).
- **Word Detail Drawer (tap any word):**
  - Playable clip of your Take on that word (~150 ms padding on each side; if boundary confidence is low, automatically plays the surrounding 2–3 word phrase and labels it *"Heard in phrase"*).
  - Sound-by-sound breakdown using plain spelling hints by default (e.g., `w · aw · k`) with an optional **Show IPA** toggle in Settings.
  - **`[Isolate word]`** and **`[Isolate phrase…]`** buttons — enters Phrase Isolation with simple **`← Include previous`** / **`Include next →`** pills (up to 4 words). Zero clunky drag-selection fighting scroll!
  - **`"Pronounced differently?"` override [Proposal]:**
    - **Picking an alternate dictionary/G2P pronunciation** (shown for single-word `SpokenToken` items like *read*, *record*, *either*, *data*): saves the chosen pronunciation for this Practice and **immediately re-runs local alignment + arbiter on the latest Take's saved audio (`< 1 s`)** so the chosen pronunciation is actually verified against what was spoken.
    - **"Accept how I say this word"** (works on *any* `DisplayToken`, including personal names, jargon like *Kubernetes*, or multi-spoken-token items like `$2.4M` and `15%`): immediately marks that token as `Accepted` (neutral/clear) in the current Review, clears it from the Tricky Words Shelf, and promotes the next eligible Focus issue (if any) without needing to re-record.
- **Phrase Isolation (Micro-Looping) [Locked]:**
  - Dims the rest of the sentence; loops Reference (at `0.75x` / `1.0x`) or speaks the isolated phrase with Example voice (with a tiny footnote when using Example voice that isolated words may be stressed slightly stronger than in a full sentence).
  - Lets the learner record quick mini-Takes scoped to those words; mini-Takes stay tucked in a collapsible "Phrase tries" drawer so the main full-sentence timeline stays clean.
  - One-tap **`[Back to full sentence]`** returns straight to the full Practice to test the fix in context.
- **Rhythm & Pitch Tab (strictly separate from Sounds) [Locked]:**
  - Shown *only* when an aligned Reference exists (`analysisStatus == .aligned`).
  - Displays a clean **speaker-normalized pitch line** (measured in semitones relative to each speaker's own median voice pitch, so a low voice comparing against a high voice aligns naturally) + **pause markers** aligned by word anchors. *(Note: Fine-grained word-length bars are omitted unless CTC boundary alignment passes validation in PR 5a/5b.)*
  - Plain, non-judgmental descriptive notes (e.g., *"You paused briefly after 'Friday'"*, *"Your voice rose at the end; the Reference fell"*). Never marks rhythm/pitch as "Wrong".
- **Stuck-Take Circuit Breaker [Proposal]:** If the same display word gets `Try again` across 3 consecutive full-sentence Takes, show a gentle dismissible chip: *"Tricky spot — try isolating just this phrase, or take a break and retry tomorrow."*

### Flow 4: Come Back, Recall Mode & Audible Progress
- **Recall Mode (3 clean steps) [Locked]:** Tapping the Eye icon cycles: `Full text` → `First-letter hints` (`I'd l___ to w___ you t______…`) → `Hidden`. Tapping any hidden word peeks at it for 1 second. Automatically reveals full text on Review so feedback is readable.
- **Take History & Before/After Compare [Locked]:**
  - **`[Compare First → Latest]`** (uses the **first valid** full-sentence Take vs. the **latest valid** or **Favourite** Take; hidden until ≥2 valid full-sentence Takes exist; ignores `noSpeech`/`mismatch` Takes).
  - Learners can also tap **any two valid Takes** in the list to A/B compare them back-to-back.
  - Star any Take as **Favourite**, swipe to **Delete** unwanted Takes, or tap **Export (`.m4a`)** to share a single clip with a human tutor via the iOS Share Sheet.

---

## 5. High-Value Ideas: Sharp v1.0 vs. v1.1 Cut

Every v1.0 addition below is low-to-medium effort and directly attacks a top learner complaint from research; heavier items move cleanly to v1.1:

| # | Idea | Why it earns its place | Effort / Risk | Target |
|---|---|---|---|---|
| **H1** | **Functional-Load Triage** (rank issues by real-world understanding impact: `/iː/-/ɪ/`, `/r/-/l/`, `/p/-/b/`, `/s/-/z/`, final consonants, word stress — not low-impact nitpicks) | Solves *"apps nitpick minor accent quirks while missing what makes people say 'huh?'"* | Low (static priority table in English pack) | **v1.0** |
| **H2** | **Bundled Human References on the 3 Starter Sentences** (~210 KB total) | Lets every new user experience Reference A/B and Rhythm & Pitch in their first 90 seconds | Very low (3 short clear-rights 24 kHz `.caf` files + pre-computed metadata) | **v1.0** |
| **H3** | **Multi-Sentence Paste → Split into a Set + "Play Full Script"** | Adults paste 3–5 sentence interview answers; sequential playback gives Day-2 utility without breaking 1-sentence scoring | Low–Medium (`NLTokenizer` + simple `Set` playback) | **v1.0** |
| **H4** | **"Pronounced Differently?" Word Override** | Prevents false nags on names, acronyms, jargon, and heteronyms | Low (picker + per-Practice override list) | **v1.0** |
| **H5** | **Listen-First Self-Check Toggle** | Trains the learner's own ear before showing labels | Very low (1 toggle + reveal button) | **v1.0** |
| **H6** | **Saved "Tricky Words" Shelf on Home** | Gives returning users a 2-minute daily hook without fake XP/streaks | Very low (SQLite query over recent `Try again` words) | **v1.0** |
| **H7** | **One-Tap Tutor Clip Export (`.m4a`)** | Bridges solo practice with occasional human teacher input; proves user owns their audio | Very low (local ALAC→AAC export + `ShareLink`) | **v1.0** |
| **H8** | **Video-to-Reference Local Extractor (Photos → Audio + Trim)** | Unlocks shadowing YouTube/TED screen recordings locally — deferred so v1.0 stays lean and avoids music-heavy clips on Day 1 | High (PHPicker + AVAssetExport + trim UI + music-handling edge cases) | **v1.1** |
| **H9** | **iOS Share Sheet Extension** (send text or Voice Memo straight into Ichido) | Fast capture from Mail/Notes/Safari — deferred to keep v1.0 single-target and simple | Medium (second Xcode target + App Group) | **v1.1** |

---

## 6. On-Device Technical Architecture & Language Boundaries

*(Plain-English key for technical terms used below: **fbank** = turning sound waves into a compact frequency grid the AI model reads; **logits** = the model's raw confidence scores for every possible sound at each moment; **SNR** = Signal-to-Noise Ratio, how loud your voice is over room noise; **VAD** = Voice Activity Detection, finding where speech starts and stops; **G2P** = Grapheme-to-Phoneme, turning written spelling into sounds; **OOV** = Out-of-Vocabulary, a word not in the dictionary; **DTW** = Dynamic Time Warping, stretching two recordings to line up matching words even at different speeds; **sibilants/fricatives** = crisp high-pitched airflow sounds like `s`, `sh`, `f`, `th`.)*

### Clean Language Boundaries (`LanguagePack` Protocol) **[Locked]**
Every language-specific rule, lexicon, phone mapping, and coaching library lives behind one Swift protocol so **Spanish → French → Japanese** plug in later without changing the audio engine, storage schema, or core Studio UI:

```swift
enum IssueKind: String, Codable {
    case soundSubstitution   // e.g. /r/ sounded like /l/
    case missingSound        // e.g. dropped final /t/
    case extraSound          // e.g. extra vowel in "street"
    case wordStress          // e.g. RE-cord vs re-CORD
    // Reserved for later languages (no schema migration needed):
    case pitchAccent         // Japanese
    case vowelLength         // Japanese / German
}

protocol LanguagePack {
    var languageCode: String { get }                    // e.g. "en"
    var defaultVoiceLocales: [String] { get }           // e.g. ["en-US", "en-GB"]
    func tokenize(_ text: String) -> [DisplayTokenMapping] // DisplayToken -> [SpokenToken]
    func pronunciationLattice(for tokens: [SpokenToken], overrides: [WordOverride]) -> [SpokenPronunciationOptions]
    func mapToAcousticTokenIDs(_ phone: LanguagePhone) -> [Int] // Maps lexicon/G2P phones to exact ZIPA IPA token IDs
    func functionalLoadPriority(kind: IssueKind, expected: LanguagePhone, observed: LanguagePhone?, position: WordPosition) -> IssuePriority
    func coachingTip(kind: IssueKind, expected: LanguagePhone, observed: LanguagePhone?) -> CoachingTip?
    func enabledSoundsAllowlist() -> Set<LanguagePhone> // Only calibrated, reliable sounds may emit "Try again"
    func scoringThresholds() -> PhoneThresholdTable
}
```

### The On-Device English Scoring Pipeline

```mermaid
flowchart LR
    Text["Practice Text"] --> Norm["Normalizer + NLTagger\n(DisplayToken -> SpokenTokens)"]
    Norm --> Lex["CMUdict + Weak Forms +\nAccepted US/UK Variants"]
    Lex -->|Unknown words| G2P["Local OOV G2P\n(Leokani ONNX ~11 MB)"]
    Lex --> Map["Lexicon -> ZIPA IPA\nToken ID Mapper"]
    G2P --> Map
    Map --> Lattice["Expected Phone Lattice\n(with skip & insertion arcs)"]

    Audio["16 kHz Mono Float32 PCM\n(in-memory from Mic)"] --> Gate["Audio Quality Gate\n(SNR, clipping, VAD,\nmic bandwidth check)"]
    Gate -->|Usable| Fbank["kaldi-native-fbank (C++)\n80-dim Kaldi Log-Mel"]
    Fbank --> ZIPA["ZIPA Small CR-CTC 500k INT8\n(70.7 MB, CC BY 4.0)\nvia ONNX Runtime"]
    ZIPA --> Logits["Frame-Level IPA Logits\n(exact frame shift verified in PR 1,\nexpected ~40 ms on Zipformer)"]

    Lattice --> Align["Path A: Edit-Aware Forced Alignment\n+ Logit Competition Score\n+ Midpoint/Energy Boundaries"]
    Logits --> Align
    Logits --> Free["Path B: Unconstrained\nFree Phone Decode"]

    Align --> Arbiter["Stateless Per-Take Arbiter\n(Allowlist + Good / Not Sure / Try Again\n+ Functional-Load Ranking)"]
    Free --> Arbiter
    Gate -->|Degraded| Arbiter

    Audio --> YIN["Swift/Accelerate YIN\nPitch + Pause Tracker"]
    YIN --> Prosody["Reference DTW Comparison\n(only if Reference is aligned)"]
```

### Key Technical Guardrails (Zero Hand-Waving)
1. **Exact Kaldi fbank & ZIPA frame verification (PR 1):**
   - Use **`kaldi-native-fbank`** (lightweight dependency-free C++ library used by Icefall/sherpa-onnx) so acoustic features match ZIPA's training pipeline (`povey` window, `preemphasis=0.97`, `snip_edges=false`, `dither=0`). Never write a naive custom FFT mel filterbank without numerical parity verification.
   - Run `anyspeech/zipa-small-crctc-500k` (`model.int8.onnx`, 70.7 MB, CC BY 4.0) via **ONNX Runtime iOS** to extract **raw frame-level IPA logits** directly. In PR 1, verify exact tensor shapes, token vocabulary (`tokens.txt`), exact frame stride (Zipformer 4× subsampling = ~40 ms, not assumed 20 ms), and numerical parity between Python and iOS Swift on test WAV files.
2. **CTC spike boundary strategy:**
   - CTC models produce sharp 1–2 frame spikes separated by blank frames rather than smooth start/end edges.
   - To slice word playback cleanly without cutting off sounds: estimate initial word boundaries using **midpoints between adjacent word spikes**, refine start/end using local **short-term audio energy / VAD**, and add ~150 ms playback padding. Whenever boundary confidence is low (e.g., fast connected speech), widen playback to the surrounding 2–3 word phrase instead of playing a chopped syllable.
3. **Stateless, 100% deterministic scoring (no cross-Take hysteresis):**
   - Identical audio + identical settings must **always** produce identical labels.
   - Do **not** use cross-Take stateful hysteresis (which breaks determinism and can unfairly keep Take 2 stuck on `Try again` right after the user improves!). Instead, rely on a **stateless per-Take `Not sure` buffer zone** between `Good` and `Try again`.
4. **Dual-path bias guard + Sound-by-Sound Allowlist [Locked]:**
   - Because ZIPA can smooth learner speech toward dictionary forms, emit **`Try again`** *only* when ALL five conditions hold:
     1. The target sound is in the English `LanguagePack`'s **calibrated allowlist** (unverified or unreliable sounds default to `Not sure`, never `Try again`).
     2. Audio quality gate passes (sufficient voice loudness/SNR, non-clipped, wideband mic — on 8/16 kHz narrowband Bluetooth HFP, high-frequency airflow sounds `/s/`, `/ʃ/`, `/f/`, `/θ/`, `/ð/` are automatically held at `Not sure`).
     3. Alignment is stable and matches the sentence (silence, noise, or wrong sentences return `status = .noSpeech` or `.mismatch` with **zero** `Good` labels).
     4. Expected phone (across all accepted US/UK/weak-form paths) has weak logit support *and* a plausible competing phone has materially stronger support.
     5. Unconstrained free phone decode agrees with the substitution, deletion, or insertion.
5. **English G2P, phone mapping & coaching library:**
   - **Lexicon:** CMUdict (commercial use unrestricted) + accepted UK/General English equivalents + common weak-form reductions (`to`, `for`, `of`, `and`, `can`, `the`) as valid low-cost paths.
   - **Heteronyms** (*read*, *lead*, *live*, *record*): disambiguated locally using Apple's `NLTagger` (`.lexicalClass`).
   - **Unknown words (OOV):** Local ONNX fallback (`leokani-g2p`, ~10–15 MB, MIT code / CC BY 4.0 weights — verify licence & phone-map conversion in PR 4). Any word still unresolved defaults to `Not sure` until the user picks or overrides it.
   - **Phone Mapping Table:** Explicit, unit-tested lookup table inside `EnglishLanguagePack` mapping ARPAbet + Leokani outputs (including diphthongs, affricates, flaps, r-colored vowels) onto ZIPA's exact IPA token IDs.
   - **Hand-written coaching tips [Locked]:** Curated JSON of ~40 core English sounds + top 20 high-functional-load confusion pairs, written in plain, non-native-friendly English. Never AI-generated.
6. **App bundle size & offline first launch [Proposal]:**
   - ZIPA INT8 (~71 MB) + G2P/CMUdict (~15 MB) + ONNX Runtime & Swift app (~15–20 MB) + 3 bundled starter References (~0.2 MB) ≈ **~105–115 MB total** — safely under Apple's 200 MB cellular App Store download limit. Bundled directly inside the app so airplane mode works on first launch with zero download screen.
7. **Minimum OS & Device Floor [Proposal]:**
   - **iOS 17.0+** (testing floor: iPhone 12 / A14, 4 GB RAM).
   - Progressively adopt **iOS 26+** APIs (`#available(iOS 26, *)`) for `.bluetoothHighQualityRecording` and `AVInputPickerInteraction`.
8. **Attribution & Licence Compliance [Locked]:**
   - Settings → **Open Source & Model Licences** credits `ZIPA Small CR-CTC 500k` (CC BY 4.0 + note of any modifications), `kaldi-native-fbank` (Apache-2.0), `ONNX Runtime` (MIT), `CMUdict`, `GRDB` (MIT), `Leokani G2P` (if adopted), and `SpeechOcean762` (CC BY 4.0) for calibration.
   - Strictly exclude non-commercial assets (`zipa-small-crctc-ns-700k`, `L2-ARCTIC`, `Speak & Improve`, Apple Personal Voice).

---

## 7. Non-Functional Requirements & Edge Cases

### Performance Targets (Measured on iPhone 12 & newer)
- **Cold launch to interactive screen:** `< 1.0 s` (load ZIPA model lazily on a background thread right after first frame, ready before Take 1 finishes).
- **Stop Record → Review visible (warm, 10s Take):** `< 1.0 s` (p95); `< 500 ms` stretch goal.
- **Peak memory during inference:** `< 350 MB` (safe margin so iOS does not force-close the app for using too much RAM — known as *jetsam* on 4 GB devices like iPhone 12).
- **Thermal stability:** 15 consecutive 10-second Takes without crashes or major slowdown.
- **Zero network traffic:** Verified in airplane mode and via network trace (0 outbound calls).

### Edge Cases That Must Work Gracefully
1. **Mic permission denied:** Calm inline banner with direct button to iOS Settings; typing Practices and playing Example/Reference audio still work.
2. **Phone call / Siri / alarm interruption mid-Take:** Stop cleanly, discard corrupt partial buffer (or keep if >1 s and clean), restore audio session when returning.
3. **AirPods connected/disconnected mid-session:** Handle `routeChangeNotification`, rebuild `AVAudioEngine` tap cleanly, update mic badge; if on narrowband HFP, hold crisp airflow sounds (`/s/`, `/ʃ/`, `/f/`, `/θ/`) at `Not sure` with a 1-line explanation.
4. **Silence, room TV noise, or wrong sentence read aloud:** Return `noSpeech` / `mismatch` / `poorAudio` with **zero** `Good` word marks and a clear re-record prompt.
5. **Accessibility (VoiceOver & Dynamic Type):** Never rely on colour alone; every word button reads word + status + *"Double tap to hear and inspect"*; full Dynamic Type scaling without clipping the bottom Record dock.

---

## 8. Explicitly Out of Scope for v1.0 **[Locked + Confirmed]**

- AI conversation partner / chatbot / role-play avatars.
- Pre-built multi-week course libraries, grammar lessons, or exam-band predictors ("IELTS 7.5").
- Single overall `%` or `% native` score.
- AI-generated phonetic tips (even via Apple Foundation Models).
- Leaderboards, XP, streaks, guilt notifications.
- Accounts, login, cloud sync, analytics SDKs, or ads.
- Subscriptions / paywalls (free at launch; tip jar or one-time unlock decided after real usage).
- Non-English languages in UI or scoring (architecture ready; Spanish comes next).
- Embedded neural TTS (Kokoro) — keep Apple's installed voices unless testing shows they block practice and licences clear.
- Video-to-Reference extraction (H8) and Share Sheet extension (H9) — deferred to v1.1.

---

## 9. Build & Verification Plan (Sized in Steps / PRs)

Work is sized in concrete **PR steps** (never human days/weeks), and tests only guard real behaviour (storage, migrations, G2P/mapping, scoring determinism, audio gates — no trivial UI text tests):

- **PR 1 — ZIPA + `kaldi-native-fbank` + ONNX iOS Spike (Engine Proof):** Minimal harness in `ios/` that computes Kaldi fbank, runs `zipa-small-crctc-500k` INT8 via ONNX Runtime on iPhone, extracts raw frame-level IPA logits, proves numerical parity against Python on sample WAVs, verifies exact frame stride & `tokens.txt`, and benchmarks latency/memory/determinism on a 10s recording.
- **PR 2 — Local SQLite Storage & ALAC Audio Manager:** GRDB SQLite schema (`Practice`, `Reference`, `Take`, `Review`, `Set`), local 24 kHz mono ALAC (`.caf`) storage (using `AVEncoderBitDepthHintKey: 16`) excluded from iCloud backup, on-the-fly `.m4a` export helper, migrations, and unit tests for CRUD, cascade deletes, Set ungrouping, Tricky Words query, and frozen `analyzedText`/`engineVersion`.
- **PR 3 — Audio Engine & Reference Pipeline:** Turn-based `AVAudioSession` manager (including iOS 17–25 `[.allowBluetoothA2DP, .defaultToSpeaker]` iPhone-mic mode), `Preparing Mic` buffer-ready detection, `AVAudioConverter` resampling, playback-only loudness normalization, mic route badge + iOS 26 HQ Bluetooth / `AVInputPickerInteraction`, `AVSpeechSynthesizer` US/UK example player, `AVAudioUnitTimePitch` `0.75x/1.0x` file playback, live Reference recording + audio file import/trim.
- **PR 4 — English `LanguagePack` (G2P, Phone Map & Coaching Library):** `DisplayToken ↔ SpokenToken` normalizer (`$2.4M`, `15%`, dates, acronyms), CMUdict + US/UK variants + weak forms, `NLTagger` heteronym disambiguator, local OOV G2P, Lexicon→ZIPA IPA mapping table, functional-load table, hand-written coaching JSON, and unit tests on tricky business sentences/names/heteronyms.
- **PR 5a — Scoring Engine & YIN Prosody:** Audio quality gate (SNR/clipping/HFP check), Reference Analysis Gate, edit-aware forced alignment + logit competition + midpoint/energy word boundaries, unconstrained decode cross-check, stateless per-Take arbiter, Swift/Accelerate YIN pitch tracker + DTW Reference comparison, and deterministic audio-fixture tests (including silence, noise, and wrong-sentence cases).
- **PR 5b — Offline Calibration & Sound-by-Sound Allowlist [Locked]:** Run offline evaluation script over attributed **SpeechOcean762** (CC BY 4.0) **filtered to adult speakers** (excluding children ages 5–15 using speaker age metadata) + owner-recorded/adult multi-accent fixtures (US/UK + non-Mandarin L1 adults); tune per-sound thresholds for precision over recall (prefer `Not sure` over false `Try again`) and populate `EnglishLanguagePack.enabledSoundsAllowlist()`.
- **PR 6a — Core UI Shell & Main Loop:** Zero-friction First-Run Quick Start (with 3 starter sentences + bundled human References), Home (Recent Practices, Sets, Tricky Words Shelf), New/Split Practice Sheet, Core Practice Studio (Empty / Preparing Mic / Recording / Analysing / Review states + Focus Cards).
- **PR 6b — Active Practice Tools:** Word Detail Drawer (playable padded clips, sound breakdown, `"Pronounced differently?"` override), Phrase Isolation (with `← Previous` / `Next →` expand pills), Recall Mode (3 steps + tap-to-peek), Listen-First toggle (auto-skipped on failed Takes), Stuck-Take suggestion chip.
- **PR 6c — Reference & Progress UI:** Reference Record/Import/Trim Sheet, `Rhythm & Pitch` tab (normalized contour + pause notes, gated on aligned Reference), Set View + `[▶ Play Full Script]`, Take History Sheet (`First → Latest`, compare any two, Favourite, Delete, `.m4a` Export).
- **PR 7 — Accessibility, Licences & Real-Device QA:** VoiceOver/Dynamic Type pass, Open-Source & Model Licences screen, airplane-mode end-to-end verification, 15-Take thermal/memory stress test on oldest target iPhone, TestFlight build for real-world testing.

---

## 10. Proposals to Confirm Before Locking into `decisions.md`

Approving this PRD settles the following new choices (which should then be logged in [decisions.md](decisions.md), with #4 also closing Q5's initial target in [open-questions.md](open-questions.md)):
1. **v1.0 High-Value Additions:** Ship H1 (Functional-Load Triage), H2 (3 Starter Human References), H3 (Multi-Sentence Split + Set Full-Script Playback), H4 (Word Override), H5 (Listen-First), H6 (Tricky Words Shelf), and H7 (`.m4a` Tutor Export); defer H8 (Video-to-Reference) and H9 (Share Sheet) to v1.1.
2. **Local audio format:** Lossless 24 kHz mono ALAC (`.caf`) locally for crisp ear playback and zero timestamp drift; transcode to `.m4a` only on Share Sheet export.
3. **Stateless per-Take scoring:** No cross-Take hysteresis; rely on the `Not sure` buffer zone + calibrated sound-by-sound allowlist.
4. **Device/OS & bundle floor:** iOS 17.0+ (progressive iOS 26+ audio enhancements), iPhone 12 test floor, and bundled ~105–115 MB app (under Apple's 200 MB cellular cap) for instant airplane-mode use.
