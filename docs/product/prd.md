# Ichido for iPhone: product requirements (v1)

**Status:** draft, before review.

## 1. The product in short
Ichido helps you say one real sentence better. You type the line you need, such as tomorrow's interview answer. You hear an example, record yourself, and hear the two **word by word, back to back**. Then you try again.

When Ichido is fairly sure one word is worth another listen, it points to it. It never gives a score, and it never says "perfect". Everything happens on the phone.

**The one thing v1 must get right:** the second Take. Recording, comparing one word and recording again must feel instant and effortless.

## 2. Who it is for
**First user:** an adult in the US or Canada who speaks English as another language, knows what they want to say, and has to say it soon. For example, an interview answer, a meeting update or a presentation opening.

**The job:** "I have to say this line. I want to hear what sounds off and fix it before I say it to someone."

**What they do today:** record a voice memo, play a clip in another app, switch back and forth, and guess. Or use a coaching app that scores its own sentences, gives marks they don't trust and asks for a subscription.

**Not for v1:** complete beginners, children, exam scoring, or people who want a conversation partner.

## 3. What the scoring can really do
This shapes the whole design. The numbers come from [lab check 1](../research/lab-1-typed-text-check.md), on 115 Takes by 23 adult learners. They are small and early.

| Question | What we measured | What it means for the app |
|---|---|---|
| Can it judge from typed text alone? | Yes, about as well as against a recording. | A Reference is optional. The first Take works. |
| When it points at a word, is it right? | 57% clear problem, 20% smaller problem, 23% nothing wrong. | Say "listen again", never "wrong". |
| Does it find every problem? | No. It found one in 43% of the Takes that had a clear problem. | Never say "good" or "all correct". |
| How often does it speak up? | About 3 in 10 learner Takes. | **7 in 10 Takes show no hint. Review must be useful without one.** |
| Does it punish clear accents? | A hint on 5% of Takes by one Indian speaker, 1% by one Scottish speaker. | Promising. Let people dismiss a hint. |
| Can it name the wrong sound? | The right sound 76% of the time, the exact swap 60%. | Teach the expected sound. Never say "you said X". |

**So the product is a comparison tool with a careful hint.** It is not an automatic judge. If the hint turned out to be useless, we could switch it off and still have a working app.

## 4. Promises
**We say:**
- Practise the exact line you need.
- Hear yourself and an example, word by word.
- Your recordings stay on your phone. It works in airplane mode.
- No account, no ads, no subscription.

**We never say:** a percentage, "perfect", "correct", "native-like", or that we catch every mistake.

## 5. App flows
There are four flows on three screens: **Home**, **Practice** and **Settings**. Everything about one sentence lives on its Practice screen.

```mermaid
flowchart LR
  H[Home: type or pick a line] --> P[Practice: ready]
  P -->|Hear an example| P
  P -->|Record| R[Recording]
  R -->|Stop| V[Review: compare word by word]
  V -->|Try again| R
  V -->|Practise this part| F[Phrase only]
  F -->|Record the phrase| F
  F -->|Back to the full line| P
  V --> H
  H -->|Days later: say it from memory| P
```

### Flow 1: Create a Practice
1. **Home** opens on a text box: "What do you want to say?" The first time, there is one sample line to tap for people who just want to look.
2. Type or paste. One sentence makes one Practice. For a longer text, Ichido splits it into sentences and you pick the ones you want. Each becomes its own Practice.
3. The Practice opens. **Hear an example** plays at once. There is no sign-up, no level test and no questions.

| If | Then |
|---|---|
| The sentence is over 30 words | Ask you to split it. Suggest a place. |
| A word is not in the dictionary (a name, jargon) | Carry on. Play and compare work as usual. That word never gets a hint. |
| The text is not English or has no words | Say that v1 works with English and keep the text in the box. |
| You edit the sentence after recording | Make a new Practice. The old Takes keep their words. |

### Flow 2: Record a Take
1. Tap **Record**. The first time, iOS asks for the microphone. One line before it says why, and that audio stays on the phone.
2. The button changes only when sound is really coming in. The active microphone is named on screen.
3. Read the line. Tap **Stop**. The Take is saved before anything else happens.

| If | Then |
|---|---|
| Microphone permission is refused | Explain, and open the right page in Settings. Hear an example still works. |
| Silence, or far too quiet | "I couldn't hear you." Keep the Take. No Review. |
| Too loud or cut off | Play and compare still work. No hint. Suggest what to change. |
| A call or another app interrupts | Save what was recorded and mark it as cut short. |
| Headphones connect or drop during a Take | Stop, save, and say why. |
| A Bluetooth mic with poor sound | Play and compare still work. No hint. Suggest the iPhone mic. |
| You reach 30 seconds | Stop and save. |

### Flow 3: Review and try again
Review opens on the same screen, under the sentence.

1. **Every word can be tapped.** A tap plays that word from the example and then from your Take, with a little sound on each side. Tap again to repeat. Drag across words to hear a phrase.
2. **Play both** plays the full example, then the full Take.
3. **At most one hint**, under the sentence: "Listen to **schedule** again." The word is underlined. Tapping it plays the two versions.
4. An opened hint may show a **sound card** for the sound that looked weakest. Example: "The *sch* here is often said like *sk*: start with *s*, then *k*." It describes the target, never what your mouth did.
5. **That's how I say it** dismisses the hint. Ichido stops pointing at that word in this Practice.
6. **Try again** is always the main button.
7. **Practise this part** keeps only the chosen words, with the same example, record and compare. One tap goes back to the full line.

| What happened | What you see |
|---|---|
| A hint is shown | The word, the two sounds, and **Try again**. |
| **No hint (most Takes)** | "Tap any word to compare." No praise, no tick. Ichido offers the longest word as a place to start. |
| You said something else | "This sounds different from your line." Play the Take or record again. No word playback. |
| A word seems to be missing | "I couldn't find **really**." Play the whole Take. |
| Ichido can't line up the words | Play the two whole clips. No word playback. |

### Flow 4: Come back
1. **Home** lists your Practices, latest first, with the date and number of Takes.
2. **Say it from memory** hides the sentence until you stop. Then Review opens as usual.
3. **Then and now** plays your first Take and your latest. You can choose others.
4. Delete a Take or a whole Practice. Deleting removes the audio at once.

### Adding a Reference
The iPhone voice is only an example. For a real model, such as a teacher or a colleague, open the Practice menu and **record** one or **import** an audio file. The words must be the same. From then on, the Reference replaces the example in every comparison. If it doesn't match the sentence, Ichido says so and keeps it for full playback only.

## 6. Requirements
**Must** = v1 does not ship without it. **Should** = built last, cut first.

| ID | Requirement | Level |
|---|---|---|
| P1 | Create a Practice from typed or pasted text. Split longer text into sentences. | Must |
| P2 | Example in US or UK English from voices already on the phone, US first. | Must |
| P3 | Add a Reference by recording or importing audio. | Must |
| T1 | Record, save first, analyse after. Never lose a Take, even if the app is closed. | Must |
| T2 | Show the active microphone. Tell real silence from speech before running the model. | Must |
| R1 | Tap any word to hear example then Take. Drag for a phrase. | Must |
| R2 | At most one hint per Take, following section 7. | Must |
| R3 | Dismiss a hint for a word in that Practice. | Must |
| R4 | Practise a chosen part and return to the full line. | Must |
| R5 | Slow playback at 0.75 speed without changing pitch. | Should |
| R6 | Sound cards: fixed text in the app for about 12 sounds. | Should |
| R7 | With a Reference: compare pauses and the rise or fall of the voice. | Should |
| C1 | List, reopen and delete Practices and Takes. | Must |
| C2 | Say it from memory. | Must |
| C3 | First Take against latest Take. | Must |
| C4 | Share or save one recording as an audio file. | Should |
| X1 | Everything works in airplane mode from the first launch. The model ships inside the app. | Must |
| X2 | Works with VoiceOver and large text. Meaning never depends on colour alone. | Must |
| X3 | Credits for ZIPA, CMUdict and the data we tuned on. | Must |

## 7. Rules for the hint
1. Check the audio first. It must be loud enough, not clipped, from a good microphone, and more than half of its sounds must match the sentence.
2. Skip words under 3 letters, very short words, words not in the dictionary and words you dismissed.
3. Accept every pronunciation in the dictionary and common weak forms. A clear US, UK, Indian or other accent is not a mistake.
4. Show the single weakest word, only above the cut-off.
5. The same audio always gives the same result.
6. No hint is never shown as success.

## 8. How it is built
- **App:** SwiftUI, iPhone only. **Raise the minimum from iOS 17 to iOS 18.** The same iPhones run both, so no phone is lost, and the model already converts for iOS 18.
- **Storage:** sentences and Take details in SwiftData, audio as files. Nothing is synced.
- **Backup:** iCloud Backup would copy recordings off the phone. Exclude recordings and sentences from backup, and say so in Settings.
- **Scoring:** ZIPA Small INT8 through Core ML, about 70 MB inside the app. Reuse the maths from the Mac engine and change the target from a recording to the typed text. English-only parts (dictionary, accepted variants, usual score per sound, sound cards) sit behind one language boundary.
- **Unknown words:** a small spelling-to-sound step, used only to line up the words around them.
- **Example:** Apple's built-in voice, saved to a file so it can be lined up word by word like a Take.

## 9. Not in v1
Conversation, courses, streaks, levels, scores, reminders, accounts, sync, Android, languages other than English, video import, a share-sheet extension, word lists, long passages, sound-pair drills, in-app purchases, and a downloaded AI voice.

## 10. Build steps
Each step is one PR and leaves a working app.

1. **Engine on the phone.** Move the scoring code into a Swift package. Check that it gives the same answers as the lab. Measure speed and memory on the owner's iPhone.
2. **Record and play.** Create a Practice, record, save, play, delete.
3. **Compare.** Example voice, word timing, tap a word, play both.
4. **Hint.** The rules in section 7 and all the "can't judge" states.
5. **Practise a part.**
6. **Come back.** Home list, from memory, then and now.
7. **Reference.** Record and import.
8. **Should items**, in this order: slow playback, sound cards, share, pauses and pitch.
9. **Ready for others.** First run, accessibility, credits, privacy details, App Store page.

## 11. How we know it works
There is no tracking in the app, so we use checks we can run ourselves, then testers.

| Check | Target |
|---|---|
| From Stop to Review, 10-second Take | Under 1 second |
| Takes lost in 50 recordings, including interruptions | 0 |
| First launch to second Take, without help | Under 2 minutes |
| Same sentence said the same way 5 times | The hint stays the same in at least 4 |
| Hints on words that were fine, on new adult speakers | At most 1 in 4 |
| Hints on clear speech in any accent group | At most 1 in 20 Takes |

If the last three fail, v1 ships with hints off.

## 12. Choices this PRD changes
Merging this PRD accepts them. Each has a line in the decision log.

| Earlier decision | Now | Why |
|---|---|---|
| Labels: good / try again / not sure | One "listen again" hint or nothing | It misses more than half of the problems, so "good" would often be false. |
| Up to two issues | One | The second guess is weaker, and one is enough for the next Take. |
| iOS 17 | iOS 18 | Same phones, less work. |
| Tips hand-written, never AI | Fixed cards drafted from published sources and approved by the owner. Nothing is generated in the app. | One person can finish it, and every card is still checked. |

## 13. Biggest risks
| Risk | What we do |
|---|---|
| Comparing by ear is not enough help, and hints are rare. | Make comparing very fast. Ask testers directly. Loosen the cut-off only with better data. |
| Hints jump between words from one Take to the next. | The 5-repeat check. Hints off if it fails. |
| Apple's voice sounds robotic. | Use the best installed voice, make a Reference easy, test a better voice later. |
| The engine is slow or heavy on older phones. | Step 1 measures this before any screen is built. |
