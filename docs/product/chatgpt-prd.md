# Ichido for iPhone

*Initial product requirements for review.*

## Product goal

Help an adult rehearse an English sentence they need to say and decide what to try on the next recording. Start with people in the US and Canada who already speak English and are preparing for a meeting, interview, presentation, or class. A learner can arrive with text from Notes, a line a tutor recorded, or a sentence they practised yesterday.

**The first win is a useful second Take.** The learner can hear a difference, test one change, or decide their first Take already works. Two recordings alone are a completion measure. They do not establish clearer speech or transfer to a real conversation.

Ichido is a free, native SwiftUI iPhone app. Its English practice loop runs offline. It needs no account, server, analytics SDK, subscription, or ads. The app stores practice material locally and analyses it on the phone. Later practice languages are Spanish, French, and Japanese. Testing Japanese explanations for people practising English is a separate opportunity. [Product brief](brief.md) · [Decision log](../decisions.md)

## Why this is worth building

BoldVoice already turns pasted text into practice, and the [research synthesis](../research/synthesis.md#competitors) identifies offline competitors. The advantage to prove is how easily a learner can check a difference by ear, work on one phrase, and return to the whole sentence. Make that shortcut useful even when automated feedback has nothing to add. [BoldVoice guide](https://boldvoice.com/blog/boldvoice-app-guide)

Public reviews describe erratic scores and learners switching between clips and voice memos. They suggest problems to design for. The research does not establish how common they are or whether Ichido will retain users. A review of pronunciation studies found more encouraging results for individual sounds than for stress and intonation. Keep sound coaching and rhythm comparison distinct, and test what a learner can actually use. [Research synthesis](../research/synthesis.md) · [ReCALL meta-analysis](https://doi.org/10.1017/S0958344023000113)

## One Practice, several ways to use it

A **Practice** holds one sentence. A **Take** is a recording of that sentence or a selected phrase. A **Reference** is an optional local recording of the same words. An **example** is the iPhone's spoken rendering. A **Review** contains the available feedback and playback for a Take.

Home is a recent list with **New practice**. The empty state asks **What sentence do you want to practise?** and offers a realistic sample line. Inside a Practice, keep its words, the current Take, and Record within easy reach. Listen, compare, isolate, and hide the text from the same Practice. Review belongs beside the recording, so an interrupted or uncertain analysis cannot strand someone on a results screen.

```mermaid
flowchart LR
    New["Type or paste a sentence"] --> Practice["Practice"]
    Recent["Open a recent Practice"] --> Practice
    Practice -->|Hear an example or Reference| Listen["Listen"]
    Practice -->|Record or hide text and record| Take["Take"]
    Listen --> Practice
    Take --> Review["Replay and Review"]
    Review -->|Record again| Take
    Practice -->|Choose a word or phrase| Phrase["Practise a phrase"]
    Review -->|Replay or isolate a word| Phrase
    Phrase -->|Return to the full sentence| Practice
    Review -->|Pick an earlier full Take| Compare["Compare Takes"]
    Compare --> Practice
```

| When the learner wants to… | What they can do |
|---|---|
| **Get a line ready quickly** | Paste a sentence, hear an example if they want, or go straight to Record. If they paste several sentences, choose one from a local preview with an editable fallback. Retain the original paste until they confirm or cancel. Create only the selected Practice. Surface length limits before recording and never silently truncate their text. |
| **Work from a model** | Open **Hear an example** for an installed US voice where available, with UK as another choice when installed. If a voice is unavailable, keep recording and Reference playback usable. Record a Reference or choose a local audio file. Preview, optionally trim to the sentence, and confirm. A cloud-only file needs to be made available in Files first. |
| **Fix the part that feels hard** | Choose any word or contiguous short phrase directly from the sentence or Review, including when no flag appears. Loop a clip when its timing is dependable. Otherwise replay the surrounding phrase or the full recording, labelled accordingly. The learner can record the selected words either way. A standalone spoken example of a phrase is labelled **Example**. One action returns to the same full sentence and current full Take. |
| **Rehearse from memory** | Reopen a Practice and hide the sentence. Hide words in text, detail panels, and VoiceOver. Reveal them with **Show text** without losing the Take. Compare the first and latest completed full Takes by default, or choose another full Take. Label both clips and play them with a short pause. Phrase and interrupted recordings stay out of this default comparison. |

**Recording behaviour.** Ask for mic access on the first recording action. Show the actual input and signal readiness after live audio arrives. Stop playback before recording. Freeze the sentence and selected scope when capture starts. A saved Take is immediately available to replay, and the learner can start another while the previous Review is pending. Select a newly saved Take if the learner is still in that recording flow. Late results update the saved Take and leave focus, playback, and recall alone. Handle a denied mic with a route back to Settings and keep text and listening usable. If a route change or interruption ends capture, offer playback of usable partial audio with an **Interrupted** label and an immediate retry. If no usable audio was saved, keep the Practice open and show **Record again**.

**Reference behaviour.** A preview is temporary. Confirming a replacement saves a local copy before removing the old clip. Whole-clip replay is available after save. Only show matched words and timing after the comparison checks pass. Offer **Compare with reference** as one action that plays the Reference then the current Take. Use matched spans when dependable and label both clips as whole recordings otherwise. Reference matching does not control sound labels for the Take.

**Input and text edits.** Save a Practice when the learner confirms the line. Before the first retained Take or Reference, allow edits in place. Once audio is linked, a change to the sentence creates a new Practice if confirmed. The original words, recordings, and timings remain together. Use **Use this sentence** because the learner is choosing which words to rehearse.

For import, take a local copy and release access to the original. If the picker or file provider cannot supply the audio offline, explain how to choose a downloaded file or record a Reference. iOS or a file provider can retrieve originals stored in the cloud when accessed. Treat that as distinct from Ichido storing or sending its user data. [Apple guidance on files stored remotely](https://developer.apple.com/documentation/technotes/tn3150-getting-ready-for-data-less-files)

## Feedback someone can check

Make the Take playable as soon as it is saved. Show words first and sound detail on tap. Put one useful correction first, with a maximum of two that could change what a listener understands. Every displayed judgement points to playable audio. Keep replay and manual retry prominent if there is no confident correction. If boundaries are uncertain, label the replay as the surrounding phrase or the full clip.

| What Ichido has evidence for | What it shows |
|---|---|
| The expected sound is present and an accepted pronunciation is clearly supported | **Good** for that sound. A word earns **Good** when it was heard and all material sounds are supported. The chosen example voice has no effect on which variants are accepted. |
| Usable audio and stable boundaries, weak evidence for accepted variants, and agreement on a plausible different sound | **Try again.** Play the relevant audio and give one reviewed, hand-written adjustment. Cue example for a supported initial *s/sh* contrast: “For ‘sh’, round your lips a little and let the air keep moving.” |
| Checks conflict, an unfamiliar name has no clear target, or the mic makes a sound hard to hear | **Not sure.** Offer a next step that fits what happened. For example, “This sound is hard to hear on your headset. Try the iPhone mic.” Keep manual phrase practice available. |
| Silence, unrelated speech, a substantially different line, or unusable audio | Ask for another recording and withhold sound and word labels for the Take. For example, “Ichido couldn’t hear the full sentence. Record it again.” Preserve usable audio for replay. |
| Processing failed or the analysis is unavailable | “Sound feedback is unavailable for this recording.” Keep **Play take** and **Record again** available, along with manual phrase selection. |

Rhythm and intonation belong in a separate comparison inside Review. Use matched, separately aligned Reference audio. Begin with audible pauses and relative pitch movement, such as “Your voice rose at the end.” Withhold a cue when the clips differ in wording, pitch is unclear, or the feature has yet to pass validation. Whole-clip replay still works. Overall percentage scores, accent rankings, and generated corrections stay out of the product.

## Ideas that earn their place

| Idea | Use it when | Recommendation |
|---|---|---|
| **Listen at a slower speed** | The learner hears a difference but needs time to isolate it. | First addition after the loop works. Offer one slower speed that preserves pitch. Keep normal speed one tap away. |
| **Listen before opening feedback** | Learners read the label before forming their own impression. | Try a replay affordance within Review after observing this behaviour. Keep labels available on demand. |
| **Save a phrase for next time** | People repeatedly reopen the same Practice to find the same words. | Start with the phrase Take history. Add a saved phrase only if it makes return visits easier. |
| **Choose how a word is said** | Known names, acronyms, or heteronyms repeatedly get a misleading result. | Start with uncertainty and replay. Add a per-Practice choice if it reduces mistakes on known alternatives. Treat a learner's preference as a target for practice. |
| **Rehearse several lines for one event** | Selecting a single line repeatedly becomes the main friction. | Revisit grouping after the single-sentence loop proves useful. The first release only needs sentence selection from a longer paste. |

Keep courses, AI dialogue, automatic schedules, share extensions, video imports, audio export, and a pronunciation score dashboard outside v1. The first release concentrates on getting to the next attempt with the material already on screen.

## Local data and failure recovery

Use stable IDs for Practice, Take, and Reference. Persist exact Practice text and language, captured scope and mic/quality facts per Take, and the engine version for derived Reviews. Key comparison results to the Take and the active Reference revision. Recheck these before writing a result so a job that finishes after replacement or deletion cannot restore obsolete data. A change to the Reference invalidates the related comparison and preserves sound analysis.

Commit media and metadata together from the learner's perspective. A failed save leaves previously saved material readable and offers recovery or retry for the new capture. Stop affected playback on deletion. **Delete take** removes its audio and Review. **Delete practice** confirms that its recordings and feedback will also be deleted. Removing or replacing a Reference preserves Take audio. Clean staging files after cancellation or interrupted writes. Explain unsupported formats and out-of-space recovery in plain language.

Use protected app-private storage, set backup exclusion for personal content and derived data, and verify after writes and updates. Include text, audio, imported staging files, database side files, and caches. Keep personal material out of logs and crash diagnostics. Apple documents that backup exclusion is advisory and writing can reset it. Hold public release if verification exposes personal content in an unintended backup or transfer path. Resolve any gap with the owner before making claims about backup or migration. Use **“Ichido records and analyses on this iPhone”** to describe the app's behaviour. [Apple guidance on backup exclusion](https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup)

Support labelled controls, Dynamic Type, VoiceOver, and a non-colour indicator of feedback. Provide button alternatives for phrase selection, playback, and deletion. Keep feedback and mic status perceivable without a graph.

## Engineering and release criteria

Build the English language boundary around text normalisation, accepted pronunciations and reductions, alignment, language-specific calibration, and reviewed tips. Use CMUdict and evaluate a small local spelling-to-sound fallback. Start with standard ZIPA Small CR-CTC 500k INT8, access per-frame output, and align with paths for skipped and extra sounds. Compare with an unconstrained decoding pass. Both passes share the same model and can agree on the same error. Apple transcription is optional outside the core loop. Separate input-quality checks, pronunciation, and local pitch tracking. [ZIPA paper, §7](https://aclanthology.org/2025.acl-long.961.pdf) · [Standard ZIPA checkpoint](https://huggingface.co/anyspeech/zipa-small-crctc-500k)

| Check | Evidence required |
|---|---|
| **The practice loop works** | A fresh install in airplane mode can create a Practice, record, replay, isolate, compare, return, and delete. Exercise an installed example, a missing voice, local audio import, and a cloud-only selection unavailable offline. Verify relaunch, failed saves, and replay with scoring disabled. Check app-originated traffic while connected, and assess backups and diagnostics separately. |
| **Feedback is reliable** | Start with attributed SpeechOcean762 and rights-cleared adult speech spanning several first-language groups. Use speakers outside threshold setting and two independent trained listeners. Evaluate by sound, accent group, and input route. Proposed starting targets are at least 80% of **Try again** labels confirmed, under 5% of listener-accepted sounds incorrectly flagged, and at least 85% label agreement across repeats that listeners judge unchanged. Identical input under fixed settings must produce identical labels. [SpeechOcean762](https://www.openslr.org/101/) · [Open validation questions](../open-questions.md#before-trusting-the-feedback) |
| **Input and comparisons are reliable** | Test phone mic, AirPods, and narrowband headset, including route changes, interruptions, noise, and first/last sounds. Assert silence and unrelated speech receive no positive labels. Have listeners check pause and pitch descriptions on matched References. Disable unreliable comparisons and keep playback available. |
| **The app fits the device** | Measure an iPhone 12 candidate and a newer physical iPhone for fresh install size, cold and warm review, memory, battery, and heat over 15 short Takes. Aim for warm Review within one second in 95% of 10-second Takes. The measured results decide the final iOS/device floor. |

Before the final test, have the owner approve the minimum evidence per sound, the minimum share of real errors caught, the maximum share of real errors marked **Good**, and useful coverage on representative sentences selected without seeding target sounds. Use sentences with and without listener-confirmed errors. Report the share of eligible Takes that get a defensible Review, the share of Takes with a real issue that get a usable cue, and how often the app abstains. Evaluate accent groups without guessing the learner's accent in the app. Disable a judgement on any input route without enough evidence. If it fails for a launch audience group on an otherwise supported route, disable it for everyone on that route. If the remaining coverage misses the approved criteria, keep the build internal and revisit the public promise with the owner.

## Build and learn

1. **First working build.** Accept one typed or pasted sentence with manual editing. Record two Takes, replay the full clips back to back, and reopen them after relaunch. Let the learner select words by text and record a new phrase Take. Handle permission denial, no audio, and save failure. This step can ship to internal testing with full-clip playback and text selection alone. Start with provisional recording caps of 30 seconds for a sentence and 15 for a phrase. Show the limit before recording and preserve usable audio that reaches it as incomplete. Run a small iPhone ZIPA benchmark in parallel.
2. **Complete the four flows.** Add one Reference, phrase history, Review states, and recall. Run the device, persistence, and privacy checks as these paths land. Enable validated sound corrections and timing/pitch comparisons as their evidence clears the gates.
3. **Use the build with learners.** After the initial build, ask learners to bring a real sentence. Have each rehearse it in Ichido and with their usual method, such as Voice Memos and a separate player. Alternate which method comes first. Observe time and actions to find a tricky spot, whether their next step makes sense to them, and which method they would use again. Include an attempt with no automated cue. Ask them to reopen the Practice later and observe whether they bring another line. Collect opt-in observations without copying practice content off the device.
4. **Decide what improves the experience.** Look at where people switch away and what they trust enough to retry. Use that evidence to choose among the ideas above. Pricing and Japanese localisation remain open. Broad surveys can follow a concrete question from usage.
