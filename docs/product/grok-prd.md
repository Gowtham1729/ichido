# Ichido PRD

Date: 2026-12-12. Screen-level build brief for the first internal iPhone version.

It follows [decisions.md](../decisions.md) and [synthesis.md](../research/synthesis.md). It sequences the build and closes rules a developer would otherwise invent. If a line here conflicts with the decision log, the log wins.

The job is one real sentence, said twice, with the difference easy to hear. Scoring sits on top of that. It does not gate it. The first builds stay on the owner's phone. A public release waits for the listener study and the privacy checks in [open-questions.md](../open-questions.md).

## The job

An adult has a line they will say soon: an interview answer, a meeting update, or a short study answer. They want to hear themselves, fix one part, and say the whole line again.

With no account and no network, they can:

1. Get one English sentence in.
2. Hear an example, record, and hear the whole take.
3. Select a few words from the text, record that part, and return to the full line.
4. Come back, hide the words, say the line, and hear an earlier full take against the new one.

## Who it is for

Adults in the US and Canada rehearsing work and study lines in English. They already speak English. The line may include a name or jargon no course contains.

Students with a short spoken answer are a second group. The app does not promise an exam band or a course.

Japan is an early test of this same English practice, in an English interface. Spanish, then French, then Japanese, as languages to learn, come later.

## The bet

BoldVoice already lets people type a sentence, then uploads the recording and uses a synthetic voice as the model. Articulate, Saycent, and Phonema already say the voice stays on the phone. Someone using BoldVoice's custom text kept retyping half the sentence because the flagged word changed every take.

What is still worth building:

- Their sentence is the product.
- They can hear take against take, and a model clip against a take, on one screen.
- They can lift a few words from the text and put them back without retyping, before any model is ready.
- When the app is unsure, it stays quiet. Airplane mode demonstrates privacy. The headline is the line and what changed.

## Three layers

Build in this order. The iPhone model test runs beside layer 1. It does not block it.

**Listen.** No speech model. Type or paste a sentence. Record. Play the whole take. Record again. Play the previous full take, then this one. Hear an example. Pin a take. Hide the words. Import or record a model clip and play it. Select words from the text and record that part (manual phrase retry). This layer is the first internal build.

**Line up.** ZIPA forced alignment supplies word times in the audio. That is what makes a tap land on the right slice of a recording. Alignment is not a score. Apple SpeechTranscriber stays out of the path. Until alignment returns for a word, playback falls back as specified below, with a label. Selecting words to record does not wait for this layer. The words are already on screen.

**Judge.** Good, Try again, and Not sure, and only for the allow-list below. This layer stays off until the owner can hear the claimed difference. The public app stays dark on labels until the listener study passes as well.

## Moves that earn a place

Cut from the bottom if the build has to shrink. Listening and manual phrase retry stay.

### 1. One screen for the loop

Home is a list. The Practice screen holds the sentence, the example, record, the player, and the review. There are no tabs and no separate review destination. The player is above any labels.

"Listen before the marks" is not a control in this version. Judging is off, and the player is already first. Add a voluntary reveal only if, once labels exist, people clearly read the chip before they listen.

### 2. Play one take, then the other

There is one compare button. What it plays depends on where they are.

On the full line:

- If a full-line take is pinned and that pin is not the active take, the button is "Play pinned, then this one."
- Otherwise it is "Play previous, then this one." Previous is the latest matching full-line take before the active one.
- Pinning the active take does not make the button play it twice. It still uses the prior matching take.
- If one word was tapped and alignment for that word is good in both takes, the same button plays that word from each take, with the margin below. Tap empty space in the sentence to clear the word and return the button to the full line.
- If alignment is weak, the same button plays the full takes and shows "Playing full line — timing unclear."

A rejected or interrupted take is never previous and cannot be pinned. While the active audio is one of those, hide the compare button. Show Play and Delete for that clip.

In a phrase (see the next move), the same button reads "Play previous, then this one" and plays that phrase's two takes, whole. It does not slice them from the full line.

### 3. Lift a few words, by hand, before any model

Tap a word to play audio. It does not enter phrase mode. Long-press and drag across a contiguous run of 1 to 4 words, or use the button "Select words" (needed for VoiceOver and for anyone who will not discover a drag). "I'd" is one word. If the selection is the entire sentence, phrase mode stays closed.

"Practice this part" enters phrase mode. It does not start the microphone. The screen shows the run, "Back to the full line", Record, the example (which speaks the run and is labelled Example), and Hide the words. The compare button joins them once two phrase takes exist. Those controls use the phrase takes only. A rejected phrase take uses the same messages as a full-line rejection and does not become one of the two phrase takes.

The phrase keeps its latest 2 takes while that run stays selected. "Back to the full line" clears them. There is no library of old runs. Coming back tomorrow to the same words starts the phrase fresh. A saved phrase across visits waits until people are actually reopening the same spot.

Phrase takes cannot be pinned, cannot be the model clip, and are not the full-line "previous."

In phrase mode, hide the model bar, the full-line take strip, and Edit. Show Play for the latest phrase take as soon as one exists. Do not start playback on its own. Show the compare button once two phrase takes exist. In the line-up and judge layers, run silence, cut-off, mismatch, the 20-second cap, interruption, alignment, and chips against the selected words only. Do not treat a phrase take as a failed reading of the full sentence.

### 4. Take strip and one model comparison

The filled button on the screen is Record. Pin and model clip live in the take strip, not as a second pair of save buttons.

The strip lists matching full-line takes. Selecting one makes it the active take for the player, word tap, and labels. Each row: play (by selecting it), Delete, "Pin to compare later", "Set as model clip." The strip is visible with zero takes so "Import model audio…" has a home. "Play model, then mine" is the only Reference comparison. It stays hidden until a matching full-line take exists. "Play model" alone just plays the clip. "Remove" clears the model clip and does not delete a take. Deleting a take that is the current model clip clears the model clip too. A pinned take, and a take that is the model clip, are not dropped to make room for a newer take. The user can still delete them.

The iPhone voice is never the model. "Hear an example" is imitation only. It does not drive sound labels, rhythm, or pitch.

When both the model clip and the active take align, the model bar includes a simple pitch contour of the two. No sentence about rising or pausing. Those sentences wait until a pause threshold and a rise threshold survive a listen. One- and two-word lines do not draw a contour. If alignment is weak, hide the contour and the comparison plays both full clips with "Playing full line — timing unclear."

### 5. Mic, level, and time

The control shows the live input name: "Mic: iPhone" or "Mic: AirPods". While recording, show a level and `0:04 / 0:20`.

Configure the input and the output separately. One `AVAudioSession` can prefer the iPhone microphone for capture and leave playback on the headphones. Tapping the mic control while Bluetooth is the input records the next take on the iPhone mic. Tap again to record from Bluetooth again.

On iOS 26 and later, request high-quality Bluetooth recording when the route supports it. If the expected sound is /v/ or /θ/ and that high-quality mode is not active, do not judge that sound: it is Not sure, not Try again. /r/ and /l/ may still be judged. Show: "Bluetooth headsets blur sounds like s, sh, and th. Ichido will not mark v or th on this take. Switch to the iPhone mic for clearer feedback."

If the route changes or a call or Siri interrupts capture: save the partial audio when the level shows a voice was present, label it Interrupted, and do not judge it. It is playable, deletable, and excluded from the 8, from previous, and from pin and model. If almost no voice was captured, discard it and say "Recording stopped. Record again."

### 6. One sentence from a paste, and a starter line

The field is "Type or paste a sentence." Keep the original paste on screen until they confirm or cancel.

Split on `.` `?` `!` when whitespace and a capital letter follow. Do not split Dr. Mr. Mrs. Ms. Prof. U.S. U.K. e.g. i.e. a.m. p.m. or a single initial such as J. If any piece is over 30 words, or the paste is several lines and has no `.` `?` or `!`, open the whole paste in the editor. Do not guess a cut. Over 30 visible words, the editor says "Use 30 words or fewer." Count words on the text they see, split on spaces. Do not silently truncate. Do not save the other sentences.

A share extension is out. Copy and paste is the path.

On first launch, Home has one ordinary line: "I'd like to walk you through the plan for Friday." Edit before any audio changes the text in place. Delete leaves "Type or paste a sentence you need to say."

Numbers and abbreviations stay as typed for the word count. For pronunciation, expand only a four-digit year, Q1–Q4, a plain dollar amount, and a plain percentage, and only inside the scorer. The sentence on screen does not change. Anything else numeric is an unknown token: playable, unmarked, never Try again.

### 7. Three labels, and only three contrasts

The words on screen are Good, Try again, and Not sure. No chip is not a fourth grade. It means this version is not judging that sound.

Allow-list, after the owner can hear that row on a real recording:

| Expected | Heard as | Example |
|---|---|---|
| /v/ or /w/ | the other one | very / wery, wary / vary |
| /θ/ | /s/ | think / sink |
| /r/ or /l/ | the other one | light / right |

/θ/ to /s/ is one way. /ð/ (the, this), th said as f, vowel pairs (ship / sheep), and a dropped final consonant are not on the list. "Walked through" drops t in ordinary English.

Per sound, once judging is on for that row. Use the first matching row.

| Condition | Chip |
|---|---|
| Sound is not on an enabled row | No chip |
| Expected /v/ or /θ/ on a Bluetooth route that is not in high-quality recording | Not sure |
| Alignment for the word is unstable | Not sure |
| Forced alignment's support for every accepted phone is weak, and the unconstrained ZIPA pass's best phone is the partner in the table | Try again |
| Both passes support an accepted phone | Good |
| Any other case on an enabled sound, including weak support for the expected phone when the unconstrained best phone is not the partner (θ heard as f, r heard as w) | Not sure |

The last row is the conflict case. The decision log says a conflict is Not sure: not Try again, and not a silent pass. The unconstrained pass is the same bundled ZIPA, without the sentence. Both passes can share the dictionary bias ([ZIPA, ACL 2025](https://aclanthology.org/2025.acl-long.961/), Table 3 and Figure 2). Agreement only blocks some false Try again marks. The owner listen is what enables a row. Until that row is enabled, its sounds have no chip.

Per word. Use the first matching row.

| Condition | Word |
|---|---|
| The take is rejected, interrupted, or hit the time cap | No chips |
| Unknown word with no confident pronunciation, or no enabled sound in the word | No chip |
| Alignment for the word is unstable | Not sure |
| Any sound is Try again | Try again |
| Any sound is Not sure | Not sure |
| At least one sound is Good, and none are Try again or Not sure | Good |

At most two word-level Try again items are written under the player. Choose them by the strongest unconstrained partner probability. If those probabilities tie, take the earlier word in the sentence. Any further Try again word stays tappable and still shows its chips when tapped. Tapping a sound plays the whole word with the margin below, not a bare phoneme. Every word can be tapped even with no chip.

A tip is one hand-written sentence, only under Try again, only for an enabled row, only when the owner has approved that sentence. It says what to try. It does not claim to know what their tongue did.

- /v/ heard as /w/: "Touch the top teeth to the bottom lip, as in very."
- /w/ heard as /v/: "Round your lips and keep your teeth apart, as in wary."
- /θ/ heard as /s/: "Start with the th in think, not the s in sink."
- /r/ heard as /l/, or /l/ heard as /r/: "Listen to light and right, then start the word you wanted."

**Text to sounds.** CMUdict, accepted extra pronunciations (both readings of read can be Good), and unstressed to, and, of, plus I'd, I'm, don't. A small local spelling-to-sound model covers words the dictionary misses, after its code and weights are cleared for commercial use. Leokani is the candidate to test. If the licence fails, unknown tokens use a gap in the alignment, a tap plays them as one slice, and they get no chip. Two unknown tokens in a row with no pronunciation play as one slice.

Identical audio and the same build produce identical chips. That is a test fixture, not a runtime detector.

## Left out on purpose

Share extension, home-row players, streaks, reminders, charts, a phrase bank, a "listen first" toggle, generated pitch sentences, a downloaded neural voice, a Japanese interface, conversation, courses, leaderboards, accounts, sync, ads, payments, percentages, and saving every sentence of a script.

US is the default example voice. UK is available when that voice is installed. The phone region does not change the default.

## Screen rules

### Home

List, most recently opened at the top. The row is the sentence. It does not play audio. Swipe to delete: "Delete this line and its recordings?"

Settings: example voice, a checked path to richer system voices (confirm Settings → Accessibility → Spoken Content → Voices on iOS 18 and iOS 27), licenses, "Delete all lines and recordings."

Prefer premium, then enhanced, then the basic voice. The basic voice has to be usable. The app cannot download a better one.

Licenses: ZIPA Small CR-CTC 500k (CC BY 4.0), CMUdict, YIN when the contour is in the build, the G2P model when bundled, and SpeechOcean762 if a shipped threshold was set from it. The corpus is not in the app. Calibration may start from it. It is Mandarin-speaking readers, half of them children, in a quiet room. It does not decide fairness for the launch audience.

### Practice, top to bottom

1. The sentence. Edit is a button. Tap plays a word. Long-press or "Select words" sets a run.
2. "Hear an example", plus US / UK when UK is installed. Otherwise: "A UK voice is not installed on this iPhone."
3. Mic control, level, timer.
4. Record / Stop.
5. Player and the one compare button, when the rules above show it.
6. Model bar, only when a clip is set: "Play model", "Play model, then mine" (only when a matching full-line take exists), "Remove", and the pitch contour (only when both align and the line has at least three words). Remove clears the clip and leaves takes in the strip.
7. Take strip.
8. Label area under the player. Empty while judging is off. No wall of Not sure.
9. In phrase mode: "Practice this part" is already consumed; show "Back to the full line."
10. "Hide the words" / "Show the words."

### Editing

Edit is hidden in phrase mode. Phrase takes are deleted on "Back to the full line", so they do not by themselves force a new line.

Before any full-line take or model clip exists, edit in place.

Once a full-line take or a model clip is linked, editing does not change this line. Dialog: "This line already has recordings. Changing the words will create a new line and leave this one unchanged." Buttons: "Create new line" and "Cancel." The new line has the new text and no audio. Deleting every take and the model clip unlocks in-place edit again.

### Hide the words

Prompt: "Say it from memory." In phrase mode: "Say this part from memory." Show the words is available before recording, including to VoiceOver. A too-short discard leaves the words hidden. A finished recording shows the words again and reviews as usual. Hidden means hidden in the label area too.

### Model clip file

"Import model audio…" accepts m4a, wav, caf, aac, and mp3. Copy it into the app, then release the outside file. If the duration is over 30 seconds, refuse before the copy finishes: "Choose a clip of this one sentence (30 seconds or less)." Do not copy a long file and trim later in this version. If Files can only supply a cloud copy and the phone is offline, say so and offer recording a model clip instead. That system fetch is not Ichido uploading anything.

Weak alignment: they can play the whole file. No contour and no word-matched comparison. "Ichido can't line this recording up with these words."

### Recording

- First Record explains, then the system prompt: "Ichido needs the microphone to hear this line. The recording stays on this iPhone." Denial turns the button into "The microphone is off for Ichido" and opens Settings. Text and example playback still work.
- Record stops playback, then starts. The sentence and the phrase selection freeze for that capture.
- The new file can play as soon as recording stops. "Checking your recording…" may appear in the label area. The microphone is not on. Another Record cancels an unfinished check. Do not run two passes at once. A late result may fill chips on the saved take and must not steal focus or restart playback.
- Under half a second: discard. "Recording too short. Wait a moment after you finish, then tap Stop."
- At 20 seconds: stop. "Stopped at 20 seconds. A shorter line is easier to check." Treat it as rejected: playable, deletable, no chips, not previous, not pinnable, not a model, not one of the 8.

### Rejected audio

One rejected clip at a time, replaced by the next rejection or by Delete. Play and Delete. No compare.

| What happened | Message |
|---|---|
| Level stays under the silence gate | No voice heard. |
| Alignment matches the line except the final one or two words are missing, and the cap was not hit | The ending was cut off. |
| Speech is present and it is not this sentence, including most of the line missing | That didn't match this line. |
| Route change, call, or Siri, with some voice in the file | Interrupted. Record again when you're ready. |
| Route change, call, Siri, or leaving the app, with almost no voice | Recording stopped. Record again. |

The silence gate is one constant, tuned on the owner's iPhone 12 so a normal voice at arm's length passes and a quiet room fails.

Leaving the app during capture uses the same interruption rule.

### Playback fallback

| Situation | What plays | Status under the player |
|---|---|---|
| Word alignment is good | That word, plus 80 ms each side. If the word is under 200 ms, include the neighbouring words | "Playing nearby words" when neighbours are included. No status when the slice is the word itself |
| This word has no alignment | The whole take | "Playing full line — timing unclear" |
| Comparison, alignment weak | Both full clips | "Playing full line — timing unclear" |

### Private storage

Recordings, text, imported audio, and derived reviews stay in the app's private store. Exclude them from backup, and check after writes that the exclusion is still set. Apple treats that exclusion as advisory. Personal material stays out of logs and crash reports. If a test finds lines or audio in a backup or a diagnostic, the build stays internal.

No analytics SDK. No network calls in the loop. Fresh install, airplane on, two takes, delete.

### Devices

Internal builds run on iPhone 12 and later, iOS 18 and later. iPhone 12 can run iOS 26 and iOS 27. In early December 2026 most active iPhones are on iOS 26 or iOS 27, and iOS 17 is about 1% ([TelemetryDeck](https://telemetrydeck.com/survey/apple/iOS/majorSystemVersions/), 1 Dec 2026; [devices](https://support.apple.com/en-us/128058)). The public floor is whatever the size, heat, and speed measurements support. High-quality Bluetooth is used when the OS has it.

On iPhone 12, the player is ready when recording stops. A warm 10-second take shows chips or "Checking your recording…" within about a second once judging exists. Missing the second does not block playback.

ZIPA weights ship inside the app, about 71 MB. No download on first launch.

History holds 8 matching full-line takes, plus a pinned take if it is older than those 8, plus the model clip.

## Words

Code may say Practice, Take, Reference, and Review. The screen does not say Practice.

| On screen | Means |
|---|---|
| Type or paste a sentence | New line |
| Hear an example | iPhone voice |
| Example | The voice speaking a selected phrase |
| Record / Stop | Tap, not press-and-hold |
| Play previous, then this one | Prior matching take, then the active one |
| Play pinned, then this one | Pinned take, then the active one |
| Pin to compare later | The come-back take |
| Set as model clip | This take is the Reference |
| Remove | Clear the model clip. Takes stay |
| Import model audio… | A file becomes the Reference |
| Play model, then mine | The one Reference comparison |
| Select words | Phrase selection without a gesture |
| Practice this part | Enter phrase mode |
| Back to the full line | Leave phrase mode and drop its takes |
| Hide the words / Show the words | Recall |
| Good / Try again / Not sure | The only chips |
| Checking your recording… | A pass is running. The mic is off |
| Playing full line — timing unclear | Fallback, labelled |
| Playing nearby words | The slice includes neighbours |
| Interrupted | Capture stopped. No judgement |
| Mic: iPhone | Input for the next recording |

Good means the checked sounds matched an accepted pronunciation. It is not a grade and not a native score.

## How the owner knows the internal build works

Fresh install, iPhone 12, airplane mode.

1. The starter line records, plays, records again, and plays both, with judging off.
2. Their own 15 to 25 word line, including a name, does the same. Tapping the name plays a slice or the full line with the status text. It does not crash.
3. Pasting two sentences asks for one and keeps the paste until they confirm. Thirty-five words opens the editor.
4. Select words, enter phrase mode, record twice, play those two phrase takes, then go back to the full line. The phrase takes are gone. They never appear as the pinned take.
5. Hide the words, speak, play pinned then latest, after the app was killed.
6. Silence, a different sentence, a missing last word, and a 20-second cap each get their own message and stay out of the 8.
7. AirPods: the name changes, tap prefers the iPhone mic for the next take, and a route change mid-recording does not create chips.
8. Edit after audio exists creates a new line. A model clip with zero takes counts as audio.
9. Delete all. Install again in airplane mode. Reach a second take. Confirm a backup and a crash log from this session contain no line and no audio.

Before a row may show Try again:

10. The owner hears the difference on that file. If they cannot, the row stays off. An unknown name in an otherwise judged sentence still has no chip.

Public release still needs the listener targets and the privacy check. This list does not replace them.

## Choices this brief adds

| Choice | Why |
|---|---|
| Listen and manual phrase retry first. Alignment and judging are separate tracks. | Matches the decision to start with recording and replay while the model is tested. |
| One compare button, pin in the strip, one Reference action. | Two "save this" buttons read as the same control. |
| Phrase takes last for the current run only. | The retry is in the session. A phrase library is a later product. |
| Chips only for /v/~/w/, /θ/→/s/, and /r/~/l/, after the owner hears them. Other sounds get no chip. | False Good and false Try again are the complaints the research actually found. |
| Pitch contour only. No "your voice rose" yet. | Pitch tracking is decided. The sentence around it is not measured. |
| 20-second cap, 30 visible words, iOS 18 on iPhone 12 for internal builds. | Concrete enough to build. The public device floor stays a measurement. |
| Partial audio from a mic change is Interrupted, not scored, and not discarded when a voice is in it. | They may still want to hear it. It must not look like a pronunciation error. |
