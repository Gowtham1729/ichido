# Ichido for iPhone

**Product requirements · v1 · 13 December 2026**

Ichido helps adults rehearse an English sentence for a meeting, interview or class. Start with people in the US and Canada who already speak English and know what they want to say.

> “Could we move the review to Friday?”
>
> Record the question. Listen to *the review*. Practise those two words, then say the whole question again. With one tap, hear *the review* in both attempts. Decide which version to use in the meeting.

**The test of v1 is a useful second attempt.** A learner can hear the same words in both recordings without searching through the audio. They can explain what they tried and choose which recording they prefer, even without a correction.

## Release scope

**First internal build.** Type or paste a sentence, record it twice and play both recordings in order. Select words by hand, record just those words and return to the sentence. Reopen and delete saved recordings. Full clips are enough for this build. Test the speech model on iPhone in parallel.

**Public v1.** All four flows and reliable [pronunciation feedback](#what-feedback-means) are required. Keep the build internal until [listener tests](#appendix-c--release-checks) confirm that the feedback is accurate, consistent and useful on everyday sentences.

Ichido is a free iPhone app built in SwiftUI. English practice works offline from first launch. Ichido stores and processes personal material on the phone. No accounts, servers, analytics, ads, payments, sync or export.

Defer multi-sentence scripts, courses, conversation, streaks, scheduled drills, dashboards, video import, extra practice languages and Android. Never grade an accent, predict an exam result or give a percentage score.

## Four flows

**Home** lists recent Practices and lets the learner start a new one. A **Practice** holds one sentence. A **Take** is a recording of that sentence or part of it. **Review** puts playback and any available feedback beside the words. The learner can record again without leaving the Practice.

### 1. Bring a sentence

Type or paste a sentence, or try one editable sample. For a longer paste, let the learner select or edit one sentence. Keep the paste until confirmation or cancellation. Save only the confirmed line, exactly as written. Show limits before saving. Never truncate.

- **Record** is available immediately. Nothing plays or records automatically.
- **Hear an example** uses an installed iPhone voice. Offer US and UK English where available, starting with US. A missing voice leaves recording available.
- A **Reference** is one optional human recording of the same words. Record it or import a local audio clip, preview it and confirm. The example remains separate. Neither voice sets the standard for pronunciation.

If a line has saved audio, confirm that changing the words creates a new Practice. The original keeps its words and recordings. Without audio, edit in place.

### 2. Record a Take

Ask for microphone access on the first recording action. Stop playback, show the active microphone and signal when it is live. Show elapsed time and the limit. Keep the target words fixed until the learner taps **Stop**.

Save the audio before analysis. As soon as it is saved, offer **Play** and **Record again**. A late Review belongs to its own Take. It cannot switch the selection, interrupt playback or reveal hidden words.

### 3. Listen, change one thing and try again

1. Play the Take. Tap any word to hear it in context. Show sound details when available. Every word stays selectable.
2. Select a word or a short phrase. Loop it, hear an example or choose **Record this part**. **Back to sentence** restores the full Take and keeps the chosen words in focus.
3. Record the sentence again. **Before and now** plays the chosen words in the previous full Take, then in the new one. Keep the selection until the learner changes it, clears it or leaves. A new suggestion never moves it.
4. With a Reference, **Compare with reference** plays the same words in the Reference and then in the learner’s Take.

Label each clip. If timing is uncertain, play the surrounding phrase or the whole recording and say which. In a comparison, widen both clips to cover the same words. Clearing the selection restores whole recordings.

### 4. Come back and speak from memory

Reopen a Practice from Home. **Hide words** removes the sentence, suggestions and other clues, including VoiceOver text. **Show words** restores them at any time. Completing a recall Take reveals the sentence for Review.

History compares the first and latest complete sentence Takes in one action. The learner can choose another earlier Take. Save phrase Takes separately within the Practice. Never substitute one for a full sentence. Allow deletion of a Take, the Reference or the whole Practice.

Support VoiceOver and large text throughout. Provide buttons for selection, comparison and deletion. Never rely on colour, gestures or a graph alone.

## What feedback means

When the evidence supports a correction, lead with one difference likely to affect understanding. Highlight at most two. Link each judgement to replay. Accept clear English variants and natural reductions regardless of the example voice. Assess a phrase Take only against the selected words.

| Result | When to show it | What the learner gets |
|---|---|---|
| **Try again** | Audio and timing are clear. Both [sound checks](#appendix-b--pronunciation-research) support the same alternative over every accepted reading. | Replay and one reviewed, hand-written cue for the intended sound. Never generate tips or claim to know how the learner moved their mouth. |
| **Good** | The recording clearly supports an accepted sound. A whole word requires evidence for every sound in one accepted reading. | Replay of the word. |
| **Not sure** | The target is ambiguous, a word may be missing, the mic obscures a sound or the checks disagree. | Explain the uncertainty and offer a useful action, such as replaying nearby words or switching microphones. |

Leave untested sounds unmarked. The absence of a correction never means “all clear”. For silence, a different sentence or an incomplete Take, offer another recording without judgements. If analysis fails, explain why feedback is missing. Keep **Play** and **Record again** available for saved audio.

**Rhythm and intonation** belong only in a separate Reference comparison. Describe audible pauses and relative pitch changes where both clips match and the comparison has passed listener checks. Different emphasis is a choice. It never changes sound labels.

---

## Appendix A · Design and engineering cases

**Design walkthrough.** Start with the opening question. Record the sentence, record *the review* twice, then record the sentence again. History now holds two sentence Takes and two phrase Takes. **Before and now** plays *the review* from sentence Takes 1 and 2. After sentence Take 3, it plays 2 and 3. History compares 1 and 3.

**Starting limits for the prototype** are 30 written words, 30 seconds per sentence or Reference, and 15 seconds for a selection of one to four consecutive words. Selecting the whole line always records a sentence Take. Test the limits with natural pauses and slower speakers before fixing them for release.

| Case | Required behaviour |
|---|---|
| “Dr. Lee, can we review Q3 before the budget review?” | Keep the abbreviation intact. Each occurrence of *review* has its own position. Tapping *Q3* covers all of “Q three”. Preserve spelling when a name or number has no reliable reading. |
| Permission denied or mic unavailable | Offer Settings or retry as appropriate. Keep editing and listening available. Show the actual input once live. Offer the phone mic when available. |
| Call, app backgrounding, input change or time limit | Stop capture. Keep usable audio marked incomplete, available to play or delete. Recheck the input before retrying. Never restart the mic automatically. |
| Partial match or poor audio | Withhold judgements for affected words. If the line cannot be reliably identified, withhold all. Keep intelligible audio. If there is no usable audio, explain why and offer another recording. |
| Mixed evidence for a word | First require a reliable target and word boundary. Then show **Try again** for a confirmed issue, otherwise **Not sure** for conflicting evidence, otherwise **Good** only for a fully supported reading. Leave partial coverage unmarked at word level. |
| Comparing Takes | Skip incomplete, silent and known mismatched recordings. With fewer than two eligible Takes, offer single playback. Pending or unavailable analysis alone never blocks whole-clip comparison. |
| Reference unavailable, cancelled or replaced | Offer another local file or recording. Keep the old clip until the new copy saves. Discard temporary files. Removing a Reference clears only its copy and comparisons. A mismatched clip allows full playback only. |
| Storage full or write interrupted | Keep prior saves intact. Tell the learner what was saved, allow retry where possible and never show an unsaved Take as saved. Recover or clean up partial writes on relaunch. |
| Delete during playback or analysis | Stop affected playback. Delete a Take with its Review. Confirm before deleting a Practice and all its files. Ignore late results for removed items. Leave the original imported file untouched. |

**Technical design.** Specify the state transitions above, including cancellation. Tie each Review to its Take, text, language, word positions, input quality and analysis version. Tie comparisons to the exact Reference revision. Replacing it leaves sound results intact. Choose the storage format and model runtime after phone tests. Test recovery, deletion, migration and out-of-order results. Upgrades must preserve saved audio and Review history.

## Appendix B · Pronunciation research

**First prove that replay lands on the right words.** Compare the selected audio with listener-marked boundaries. Count missing first or last sounds, wrong occurrences and fallbacks to wider clips. Report results separately for words listeners found difficult to understand. A reliable timestamp alone says nothing about pronunciation.

1. **Map written to spoken English.** Start with [CMUdict](https://github.com/cmusphinx/cmudict), accepted variants and weak forms. Test both readings of *read*, connected speech and unfamiliar names. A predicted reading can help locate a word without justifying a correction. Keep these rules, sound mappings, thresholds and tips behind a language boundary. Spanish comes next.
2. **Test the agreed model.** Run standard [ZIPA Small CR-CTC 500k INT8](https://huggingface.co/anyspeech/zipa-small-crctc-500k) locally. Check the phone’s output against a known result on the same licensed test files. Verify sound probabilities over time, token mapping and timing. First, align expected sounds, allowing omissions and additions, and compare all accepted readings with alternatives. Then check what the model hears without the text. Both passes can share [dictionary bias](https://aclanthology.org/2025.acl-long.961.pdf). Neither a transcript nor a Reference is required.
3. **Decide which checks earn a label.** Compare the two checks together and separately against trained listeners. Start with contrasts such as *light/right* and *vest/west*. Include valid reductions, different lines, silence, noise and clipped endings. Test phrase and sentence Takes separately. Keep a check off wherever evidence is insufficient.

Use [SpeechOcean762](https://www.openslr.org/101/) for initial calibration. Its speakers share one first language. Obtain separate rights-cleared adult recordings across first languages and English varieties. Never collect customer Takes. Use two independent trained listeners and speakers excluded from tuning. Agree in advance how to resolve listener disagreements.

**Proposed targets, still unmeasured on iPhone** ([open questions 1–4](../open-questions.md#before-trusting-the-feedback))

| Measure | Starting target |
|---|---|
| Corrections confirmed by listeners ÷ all **Try again** labels | At least 80% |
| Acceptable sounds flagged ÷ all listener-accepted sounds | Under 5% |
| Same label on repeat pairs listeners judged unchanged | At least 85% across five real readings per line |
| Identical input, settings and engine version | Identical labels every run |

Before the final evaluation, agree on minimum sample sizes and limits for missed errors, false **Good** labels and unanswered checks. On ordinary work and study sentences chosen without planting errors, measure how often a Take with a real issue receives a useful cue. Report counts and uncertainty by sound, speaker group and microphone. If a check fails for one group on a given input, disable it for everyone on that input. Never infer a learner’s accent to choose a rule.

## Appendix C · Release checks

Record the build, device, OS, enabled features, results and unresolved failures. Keep automated results, phone tests and learner observations separate. Hold publication for data loss, a privacy failure, an unusable core flow or an unverified claim.

| Evidence | What must be shown |
|---|---|
| **Practice** | From a fresh install in airplane mode, complete the opening example, repeat with a personal line, relaunch, recall, compare and delete. Repeat with VoiceOver and large text. Exercise a missing voice, a local Reference and an unavailable [cloud-only file](https://developer.apple.com/documentation/technotes/tn3150-getting-ready-for-data-less-files). |
| **Value** | Observe adults rehearse their own line using Ichido and their usual method. Alternate the order. With consent, note time, help needed and whether they can find the same words, explain a change and choose a Take. Include a trial without a cue and a later return. Keep their words and audio on the phone. |
| **Speech** | Publish only when the enabled sound checks meet the agreed [accuracy, repeatability and coverage criteria](#appendix-b--pronunciation-research). After disabling any unreliable checks, measure coverage again on ordinary sentences. If too few real issues receive useful feedback, delay release. Validate timing and relative pitch separately. |
| **Devices** | Test iPhone 12 and a newer phone before setting the [device and iOS minimums](../open-questions.md#before-launch). Try the phone mic, AirPods, a narrowband headset, input changes and interruptions. Measure install size, cold start, peak memory, heat and battery across 15 consecutive ten-second Takes. In a separate timing test, aim for usable Review within one second of Stop on 95% of warm runs. Time actual word playback readiness and feedback separately. |
| **Privacy** | Check connected traffic as well as offline operation. Protect text, recordings, imported copies, Reviews, caches and temporary files. Check backups, restores, logs and crash reports with identifiable test data. Reapply [backup exclusion](https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup) after writes. Apple treats it as advisory. Block release on leakage and explain that losing the phone may mean losing practice history. |
| **Distribution** | Verify rights and credits for the exact model, code, data, voices and tips. Test the signed candidate via TestFlight. Match screenshots, support details, microphone explanation, in-app privacy policy and [App Privacy answers](https://developer.apple.com/app-store/app-privacy-details/) to that build. Give reviewers the opening example and offline steps. Check [App Review guidelines](https://developer.apple.com/app-store/review/guidelines/) before [submission](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app/). Verify the released version and storefronts after publication. |

## Appendix D · Sources and draft review

The [brief](brief.md) sets direction. The [decision log](../decisions.md) records scope changes. All four drafts draw on the same [research synthesis](../research/synthesis.md). Their agreement adds no new learner evidence. Each name links to the version reviewed.

| Draft | Kept | Issue resolved |
|---|---|---|
| [#2](https://github.com/Gowtham1729/ichido/pull/2) · [Gemini](https://github.com/Gowtham1729/ichido/blob/68216cee99d6b7128843d1076a81fb024cc30257/docs/product/gemini-prd.md) | Recording states and mapping written words to speech | Script sets and a difficult-word library expand the first release. Export conflicts with local-only practice. |
| [#3](https://github.com/Gowtham1729/ichido/pull/3) · [ChatGPT](https://github.com/Gowtham1729/ichido/blob/a0c2b5f303c158d3bfbf4352cfedf969a6d75647/docs/product/chatgpt-prd.md) | Save before analysis, handle late results and test with learners | Comparing first and latest by default can hide the effect of the last retry. Use the previous Take during practice and the first in history. |
| [#4](https://github.com/Gowtham1729/ichido/pull/4) · [Claude](https://github.com/Gowtham1729/ichido/blob/3ae9057ceeae05803836c7d4bbc6453b2cee6c7d/docs/product/prd.md) | Keep the learner’s chosen words across Takes and widen uncertain clips | Its Mac experiment cannot settle the iPhone feedback rules. Keep the second check and validate each label. |
| [#5](https://github.com/Gowtham1729/ichido/pull/5) · [Grok](https://github.com/Gowtham1729/ichido/blob/6d6a3f41032ae5899d92de1b1446c820b86d9c75/docs/product/grok-prd.md) | Separate manual practice, word timing and sound checks | One supported sound cannot establish a whole word. Leaving phrase practice must not erase recordings. |

**How to read the [Mac experiment](https://github.com/Gowtham1729/ichido/blob/3ae9057ceeae05803836c7d4bbc6453b2cee6c7d/docs/research/lab-1-typed-text-check.md).** At a threshold selected after seeing results, 35 of 115 Takes received a hint. Of those hints, 20 pointed to a clear problem, seven to a smaller one and eight to a word rated fully acceptable. The method found 20 of 113 clear problem words. The [script](https://github.com/Gowtham1729/ichido/blob/3ae9057ceeae05803836c7d4bbc6453b2cee6c7d/docs/research/lab-1-typed-text-check.py) uses cached 16-bit Mac output, an age cutoff of 16 and dictionary-covered lines. The sample represents one first language. Use these results to design tests. They do not establish release accuracy.
