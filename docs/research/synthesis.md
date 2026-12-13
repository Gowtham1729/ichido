# Research synthesis

Status: **first-round draft** written from Grok and ChatGPT round 1 only. A final synthesis covering every file in this folder replaces it. Decisions already taken are in `../decisions.md`.

Sources:
- [grok-1-report.md](grok-1-report.md) (text copy of [grok-1-report.pdf](grok-1-report.pdf)): what learners say on Reddit, X and in app reviews.
- [chatgpt-1-report.md](chatgpt-1-report.md): competitor teardown and on-device speech tech on iPhone.

## The short version

1. **The gap is trust.** Both reports put it first: people quit pronunciation apps because the score feels fake. ELSA tells learners they are "90% native" and they stop believing it. A score that accepts silence or wrong words kills the product.
2. **Ichido's edge is "your own sentence, judged honestly, on your phone".** User-created Practices, a Take-vs-Reference loop, and audio that never leaves the phone. No big competitor does all three. One small app (Articulate) does on-device, which proves it is possible.
3. **No single "92%" score.** Show which words and sounds need work, with a clear "not sure" state, and always let the user *hear* the evidence. Product line from ChatGPT that I'd adopt: **"Feedback you can hear."**
4. **No AI conversation partner in v1.** Learners like it, but it is crowded, cloud-heavy and expensive to do well. We answer "drills don't transfer to real life" in a different way (below).
5. **Pricing is a product feature.** Billing tricks and hard cancellation are the #1 reason people quit (Grok, high confidence). Simple, honest pricing is a real advantage, not a footnote.
6. **Tech path:** known target text → expected sounds → small phone model (ZIPA Small, ~67 MB download) → forced alignment → per-sound confidence. Plus pitch and timing maths for rhythm and intonation. Apple's speech recogniser helps but cannot score pronunciation.
7. **Next language: Spanish.** Both reports agree. After that they disagree; decide after Gemini.

## How much to trust each report

| | Grok | ChatGPT |
|---|---|---|
| Strength | Real learner words: complaints, loves, why people quit, how they practise without apps. | Deep and careful on tech. Separates proven facts from guesses. Good competitor table with Canadian prices. |
| Weakness | No links, so quotes cannot be checked. X results were thin. Ranks "by how often they surface" with no counts. Mostly English learners. The last sentence is cut off in the PDF. | Its source links were lost in the export (that is what looked broken on GitHub). Review samples are small and picked by search. No data on users, demand or willingness to pay. |
| Use it for | What to build and what to avoid. | How to build it, and what not to promise. |

I spot-checked the claims that matter most for our decisions:
- **Articulate: AI Pronunciation** exists, is by a solo developer, says it is fully offline with no account, is 59 MB, and on version 2.3 "removed pronunciation tips for other languages to prevent inaccurate suggestions." Its one-time Premium is listed at both US$2.99 and US$3.99. It supports iOS 17.4+, so it cannot rely only on Apple's newest speech API. ([App Store](https://apps.apple.com/us/app/-/id6753924420))
- **ZIPA** is real (ACL 2025): 64M and 300M models, trained on ~17,000 hours in 88 languages, far better phone error rates than older models. A sherpa-onnx INT8 build of ZIPA Small exists (Feb 2026). I could not confirm the 67 MB size or the CC BY 4.0 licence myself. ([paper](https://arxiv.org/html/2505.23170v1), [sherpa-onnx models](https://k2-fsa.github.io/sherpa/onnx/pretrained_models/offline-ctc/icefall/index.html))
- **Apple SpeechTranscriber** does not run on every iOS 26 iPhone. A developer confirmed it fails on iPhone SE (2nd gen, A13) and works on iPhone 12 and newer. Apple does not publish a device list. ([Apple forums](https://developer.apple.com/forums/thread/807739))

## Where the two reports agree (strong signals)

| Finding | Grok says | ChatGPT says | What it means for Ichido |
|---|---|---|---|
| Inflated or gameable scores destroy trust | #1 complaint, #2 reason to quit. "If I were really 90% I wouldn't need the app." | ELSA and Praktika reviews show wrong speech or silence getting high scores. | Treat trust as the product. Test with silence, wrong words and mumbling before launch; the app must say "can't judge this Take". |
| Feedback must say *what* is wrong | "Highlights in orange and red, but I don't see what exactly was wrong." | Show the evidence: tap a word, hear your Take vs the Reference, see the timing and pitch. | Every red mark must come with something you can hear or see. |
| Custom material is the opening | Users want "short, daily, customizable Practices" for interviews, exams, travel. | "Own the *my sentence* use case." Custom text is the whole primitive, not a side feature. | Creating a Practice from typed or pasted text must take seconds. |
| Take vs Reference is wanted and under-served | "Easy reference clip comparison + your recording side-by-side" is a top wish. Shadowing is the #1 way people practise without an app. | Compare in "linguistic time" (align words and sounds first), not raw waveform. | The Reference loop is core, not optional polish. |
| Privacy / offline matters | Present but smaller (#10 complaint; "privacy-conscious users value on-device"). | Strong differentiator; Talkpal sends audio to six AI vendors. | A real advantage, but not enough to sell the app alone. Lead with trust and custom content; privacy supports it. |
| English learners are the core market | Mostly non-native English speakers, intermediate to advanced, for jobs, interviews, IELTS. | English first; most mature science. | Launch user: an adult non-native English speaker polishing real speech for work or exams. |
| Spanish is the next language | Highest demand after English. | First expansion tier. | Spanish second. |

## Where they conflict, and my position

**1. AI conversation.** Grok: natural conversation is the #2 thing people love, and "drills don't transfer to real life" is a top complaint. ChatGPT: do not build AI tutoring in v1.
**Position: no AI conversation partner in v1.** It is the most crowded part of the market, it needs a cloud LLM or a huge local model to feel natural, and robotic voices are the #3 complaint. We answer "transfer" with things that fit our loop: Practices from the user's *real* lines (their interview answer, their talk), and a **recall mode** where the text is hidden and you say it from memory. Revisit free-speech Practices (answer a prompt, no fixed text) after launch.

**2. Scores and progress.** Grok's users love "progress visibility (scores over time)" and "realistic scoring". ChatGPT says never show a fake-precise number.
**Position: no overall percentage. Yes to progress.** Show progress as things that are true and checkable: sounds that went from "needs work" to "good" across Takes, your first Take next to your best Take, and streaks of practice days if they earn their place. Per-word labels use three levels: **good / try again / not sure**.

**3. "Tell me how to fix it" (tongue, lips).** Grok: a top wish. ChatGPT: do not let an AI invent phonetic diagnoses.
**Position: hand-written tips, never generated.** A fixed library of short tips for each English sound (about 40), shown only when the scorer is confident. Apple's on-device language model may reword feedback later, but only from facts the scorer produced.

**4. Language order after Spanish.** Grok (by demand): Japanese, then Korean or French. ChatGPT (by how hard honest scoring is): French, German, Portuguese, then Japanese and Korean, Mandarin later, Hindi last.
**Position (after Gemini): Spanish, then French, then Japanese.** French is both in demand and technically closer to what we will have built. Japanese has strong demand but needs its own rhythm and pitch-accent scoring. German and Portuguese have weaker demand signals. Gemini's demand data should settle this.

**5. Where References come from.** Grok: people hate robotic text-to-speech and want to upload their own reference voices. ChatGPT barely covers this.
**Position: v1 References are clips the user records or imports** (a teacher's voice note, a clip from Files). Apple's on-device voices as a labelled fallback only if they sound good enough in testing. Asked in the follow-up prompts below.

## Things both reports missed (my additions)

1. **ZIPA may "hear what it expects".** The ZIPA paper says its models smooth out variation and match dictionary pronunciations, because they were trained on dictionary-style labels. That is good for transcription but risky for us: a model that hears the *correct* sound when the learner made the wrong one will miss real errors. This is the single biggest technical risk, and the first thing to test.
2. **Names and unusual words.** User-typed text will include names, brands and jargon. Turning text into expected sounds needs a dictionary (like CMUdict) plus an on-device fallback for unknown words. Neither report covers this, and "my own sentence" makes it common.
3. **Do we need Apple's speech recogniser at all?** We already know the target text. Forced alignment with the phone model may be enough to check "did you say the right words". Dropping SpeechTranscriber would remove the iOS 26 + iPhone 12 floor. Keep it only if it adds something real (for example, catching skipped words).
4. **Calibration data and licences.** We need labelled learner speech to set thresholds (for example speechocean762 or L2-ARCTIC). Their licences decide whether we can use them for a paid app. Must check before building the scorer.
5. **Pricing evidence.** Both say "subscriptions anger people" but give no data on what people will pay for a focused tool. Articulate charges a few dollars once; ELSA charges C$116 to C$186 a year.

## Draft product shape (to confirm after Gemini)

These are drafts for the next step (features, core flows and launch scope), not decisions.

**One-line pitch:** Practise the exact things you need to say, and get feedback you can hear and trust, without your voice leaving your phone.

**Candidate core flows:**
1. **Create a Practice:** type or paste text (or share text from another app); optionally add a Reference clip.
2. **Take loop:** record → feedback in about a second → tap a word to hear yourself vs the Reference → record again. Takes are kept side by side.
3. **Shadow a Reference:** listen, speak along, compare rhythm and pitch.
4. **See progress:** first Take vs best Take, sounds that improved.

**Launch candidates:** custom text Practices, Takes, user-recorded or imported References, per-word and per-sound feedback with "not sure", rhythm and pitch comparison against a Reference, recall mode, English only, works fully offline after a one-time model download, no account.

**Cut list for v1:** AI conversation partner, overall percentage score, generated tips, content library or curriculum, leaderboards, accounts and cloud sync, languages beyond English, accent-ID gimmicks.

## What is still missing before we decide features, flows and scope

- **Demand and scale** (Gemini): how big each user group is, which countries, which languages people pay for.
- **Learning evidence** (Gemini): does record-and-compare and shadowing actually improve pronunciation? How many repetitions? Does showing a pitch line help?
- **Willingness to pay:** subscription vs one-time vs free with a paid tier, for a focused tool.
- **Technical proof:** does ZIPA Small run fast on iPhone, and does it catch real learner errors (see risk 1 above)? This is a spike to build, not research to read.
- **Minimum iPhone and iOS:** depends on whether we use SpeechTranscriber.
- **Reference sources:** how good Apple's on-device voices are, and what users would import.

## Follow-up prompts to paste

Each prompt is complete on its own: paste it into the **same chat** where that AI wrote its report, so it also keeps its earlier work. Each one opens with context (what Ichido is, what is decided, what the other AI found) so the AI can go deeper instead of repeating itself. On GitHub, use the copy button at the top right of each box.

### For Grok (the deepest one: uses its X access)

```text
CONTEXT
I'm building Ichido, a native iPhone app for speaking and pronunciation practice. How it works: the user types or pastes their own sentence or passage (a "Practice"), records themselves (a "Take"), can compare against a model recording (a "Reference"), and gets feedback on sounds, rhythm and intonation. Everything runs on the phone, including the AI models: no audio ever leaves the device, no account. English first, Spanish next, more languages later. Solo developer.

Decided so far:
- No single "92% native" score. Feedback says which words and sounds need work, with a clear "not sure" state, and you can always hear your Take next to the Reference.
- No AI conversation partner in version 1. Focus on the user's own real lines (interview answers, talks, exam answers) plus shadowing.
- Simple, honest pricing (no billing tricks).

What your first report found (thank you, it shaped these decisions): inflated or gameable scores are the #1 complaint (ELSA "90% native"); billing traps are the #1 reason people quit; shadowing and record-yourself are how people practise without apps; people want side-by-side reference comparison and custom phrases.
What a second research AI (ChatGPT) found: competitors (ELSA, Speak, Praktika, BoldVoice, Loora, Duolingo Max, Babbel, Busuu, Pimsleur, Talkpal) mostly chase AI conversation; ELSA and Praktika reviews show silence or wrong words getting high scores; a small 2026 app, "Articulate: AI Pronunciation", already runs fully on-device and sells a cheap one-time Premium.

WHAT I NEED NOW
Your first report said X searches came back thin. Please go deeper on X this time, then Reddit and reviews to fill gaps. Use semantic and keyword search, replies and quote-posts, not only original posts, and search in other languages too (Vietnamese, Hindi/Hinglish, Spanish, Portuguese, Japanese, Korean, Arabic, Chinese). Good search angles: "ELSA" / "BoldVoice" / "Speak app" / "Praktika" / "Duolingo Max" with words like score, accurate, fake, cancel, refund, worth it; "shadowing" with record, app, compare; "pronunciation app" with privacy, offline; "IELTS speaking" with practice, app; "accent" with interview, meeting, "repeat yourself".

For every claim give: a direct quote, a link to the post, its date, and the language or country if you can tell. Prefer posts from the last 12 months. If evidence is thin, say so instead of filling the gap.

1. Real user complaints about pronunciation and speaking apps on X: the 15 strongest quotes, grouped by theme, with rough counts of how often each theme appears in what you searched.
2. Wishes: posts where people say what they wish an app did. Quote them. Especially about feedback, references, progress and practising their own material.
3. Competitor features people praise or hate, app by app (ELSA, BoldVoice, Speak, Praktika, Duolingo Max, Articulate, and any others people mention). One line each: what they love, what they hate, with a quote.
4. The most vocal user groups: who posts most about this (for example Indian professionals, Vietnamese IELTS students, Brazilian developers, Japanese learners of English, English speakers learning Spanish or Japanese)? For each group: their goal, their main pain, example accounts or hashtags, and roughly how active they are.
5. Trusted voices: accent coaches, teachers and creators on X that learners actually reply to and quote (not app marketing accounts). What do they tell learners to practise, and what do they say about apps and scores?
6. Shadowing in practice: where do people get reference clips (YouTube, Netflix, podcasts, teachers' voice notes, text-to-speech)? What tools do they use to record and compare? What annoys them about that workflow?
7. Money: what do people say about prices, one-time purchases vs subscriptions vs lifetime deals for these apps? Any price they call fair? Any posts about cancelling or refunds?
8. Privacy and offline: does anyone choose or avoid an app because their voice is uploaded? Any reactions to on-device apps like Articulate?
9. Accent goals: do learners want to sound "native" (usually American), or to be clear with their own accent? How do they react when an app treats their accent as a mistake? Include non-American English varieties (Indian, Nigerian, Filipino, Singaporean).
10. Progress: when people say they want to see progress, what exactly do they mean? Scores over time, before/after recordings, specific sounds fixed?
11. Your first report's summary was cut off after "Focus on transparent scoring, reference comparison, and short focused sessions". What came next?

FORMAT
Markdown with numbered sections matching the questions above. Quotes with links inline. A confidence level for each section. End with a "Surprises" section: anything that contradicts the decisions listed above.
```

### For ChatGPT

```text
CONTEXT
This follows your deep-research report on Ichido (privacy-first, fully on-device pronunciation practice for iPhone: the user types their own text as a "Practice", records "Takes", optionally compares against a "Reference" clip, and gets feedback). Your report shaped our plan, thank you. Solo developer; English first, Spanish next.

What we've taken from your report:
- No single percentage score; per-word and per-sound feedback with "good / try again / not sure", always paired with something you can hear.
- Tech direction: known text -> expected phones -> small phone model (ZIPA Small) -> forced alignment -> GOP-style confidence, plus pitch and timing DSP with DTW against the Reference. Apple's Foundation Models only for wording, never for scoring.
- No AI conversation in v1.

What a second research AI (Grok, learner voices from Reddit, X and reviews) found: the #1 complaint is inflated or inconsistent scores; billing traps are the #1 reason people quit; shadowing is the most common self-practice method; learners want detailed "how to fix it" advice (tongue, lips), natural reference voices, the ability to upload their own reference, and visible progress.

Note: your source links were lost when I exported the report (they came out as broken "cite" markers). Please first list every source you used, numbered, as full Markdown links.

FOLLOW-UP QUESTIONS
Please search for current sources (late 2026), cite them with full links, and keep separating measured facts from your estimates.

1. ZIPA risk. The ZIPA paper says its models smooth out variation and match dictionary pronunciations. Does that make ZIPA likely to MISS real learner errors (hearing the expected sound)? What published evidence exists on ZIPA, or similar phone models, for mispronunciation detection on L2 English speech (e.g. speechocean762, L2-ARCTIC results)? Which small models (under ~150 MB) are best specifically for mispronunciation detection, not phone recognition?
2. Confirm ZIPA Small's licence and the size of the sherpa-onnx INT8 package, with links. Has anyone run it on iPhone (sherpa-onnx iOS or Core ML)? Any latency numbers?
3. Any English text to phones, on-device. Users will type names, brands and jargon. What is the best on-device approach (CMUdict plus which G2P model; size; licence)? How should we handle words with several valid pronunciations, weak forms and reductions?
4. Do we need Apple's SpeechTranscriber at all? The target text is known. Can forced alignment with the phone model also catch skipped, added or wrong words? What is the real device floor for SpeechTranscriber (reports say iPhone SE 2nd gen fails, iPhone 12 works)? If we drop it, what minimum iOS and iPhone would you recommend?
5. Calibration data. Which labelled L2 English datasets can legally be used to tune scores in a paid app? Licences for speechocean762, L2-ARCTIC and any others.
6. References. How good are Apple's on-device voices (AVSpeechSynthesizer premium/enhanced voices, Personal Voice) as a model to imitate for pronunciation? Any small on-device TTS with natural prosody and a licence fit for a paid app?
7. Pitch tracking. Best on-device pitch tracker for speech in Swift (YIN, pYIN, CREPE-tiny or other): accuracy on speech, speed, licence.
8. Repeatability. What is known about how much GOP-style scores swing when the same speaker says the same sentence several times? What thresholds or smoothing make "try again" stable?
9. Pricing. What do focused pronunciation apps charge (one-time vs subscription; include Articulate, ELSA, BoldVoice)? Any public data on conversion or retention for one-time vs subscription in language apps?

FORMAT
Markdown, one section per question, with a short "recommendation for Ichido" line at the end of each.
```

### For Gemini (its first prompt; run when ready)

```text
CONTEXT
I'm building Ichido, a native iPhone app for speaking and pronunciation practice. The user types their own sentence or passage (a "Practice"), records themselves (a "Take"), can compare against a model clip (a "Reference"), and gets feedback on sounds, rhythm and intonation. Everything runs on the phone; no audio leaves the device; no account. English first, Spanish next, more later. Solo developer.

Two other research AIs already covered: (1) learner voices on Reddit and X: inflated scores and billing traps are the top complaints, shadowing is the main self-practice method; (2) competitor teardown and on-device tech: competitors chase AI conversation, a small on-device app ("Articulate: AI Pronunciation") exists, and honest scoring needs forced alignment plus calibration.

Decided so far: no single percentage score; feedback you can hear; no AI conversation partner in v1; simple honest pricing.

WHAT I NEED FROM YOU
Please cite every claim with a full link and separate measured facts from estimates.

1. App Store, Google Play and YouTube reviews of ELSA, BoldVoice, Speak, Praktika, Duolingo (speaking), Articulate and others: the top praise and complaints with rough counts, especially about score accuracy, feedback, references and pricing.
2. Demand by language: rank Spanish, French, Japanese, Korean, German, Portuguese, Mandarin, Hindi and Arabic by demand for PRONUNCIATION practice (not general learning), with numbers (search volume, learner counts, app downloads) where possible.
3. Demand by country for English pronunciation practice: which countries, how many learners, and how many people take IELTS, TOEFL or similar speaking tests each year.
4. Learning research: does record-and-compare and shadowing improve pronunciation? How many repetitions and how long per session? Does showing a pitch contour or waveform help or confuse learners? Does per-sound feedback beat a single score?
5. Pricing: what do reviews and any public data say about one-time vs subscription for language and pronunciation apps? Typical prices that users call fair.
6. YouTube: the most-watched pronunciation and shadowing channels, and what their comments say learners struggle with.

FORMAT
Markdown, one section per question, a confidence level per section, and a final "What this means for Ichido" list.
```

## Gemini report

*Not yet received. When it arrives, add a column to "Where the two reports agree", settle every **(after Gemini)** position, and update the draft product shape.*
