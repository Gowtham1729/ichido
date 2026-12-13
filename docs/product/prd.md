# Ichido for iPhone: product requirements (v1)

**Status:** second draft, after one devil's advocate round.

**Words used here**
- **Practice:** something you want to say, saved as one line or several lines in order.
- **Take:** one recording of one line.
- **Reference:** a recording of the same line by someone you want to learn from. Optional.
- **Review:** listening to a Take next to the example, word by word.
- **Focus word:** the one word you are working on now.
- **Hint:** Ichido suggesting a focus word.

## 1. The product in short
Ichido helps you say a real line better. Type the line you need, such as tomorrow's interview answer. Hear an example, record yourself, and pick one word to work on. Record again, then hear that one word three ways: **the example, your last Take, this Take**.

Sometimes Ichido suggests the word. It never gives a score and never says "perfect". Everything happens on the phone.

**The one thing v1 must get right is the second Take.** Recording again and hearing what changed in one word must feel instant.

## 2. Who it is for
**First user:** an adult in the US or Canada who speaks English as another language, knows what they want to say, and has to say it soon.

**The job:** "I have to say this. I want to hear what sounds off and fix it before I say it to someone."

**Why not something they already have?**

| Today's choice | What is missing |
|---|---|
| Voice memo plus a clip in another app | Finding the same word in two recordings by hand, every time. |
| BoldVoice (own text, replay by syllable) | Recordings go to a server. It costs a subscription. |
| Saycent, Phonema, Articulate (offline, own text) | They lead with a judgement of your speech. Our research found that learners stop trusting those judgements. |

Being private and offline is not enough to stand out, because others say it too. **Ichido's one difference: the fastest way to hear one word in the example, before and now.** We have not tested these apps side by side. The owner should try two of them before step 4.

**Not for v1:** complete beginners, children, exam scores, or people who want a conversation partner.

## 3. What the technology can really do
These numbers shape the design. They come from [lab check 1](../research/lab-1-typed-text-check.md): 115 Takes by 23 adults.

| Question | What we measured | What the app does |
|---|---|---|
| Can it judge from typed text alone? | Yes, about as well as against a recording. | A Reference is optional. |
| When it suggests a word, is it a good choice? | 57% had a clear problem, 20% a smaller one, 23% none. A random word has a clear problem 16% of the time. | Says "listen again", never "wrong". |
| Does it find every problem? | No. It points to 1 in 5 problem words. | Never says "good" or "all correct". |
| How often does it suggest a word? | 3 in 10 learner Takes. | **Review must work without a hint.** |
| Does the hint stay on the same word? | Not reliably. A tiny change in the same recording moved or removed it in about 3 of 10 cases. | Keeps the focus word for the next Take and does not look for a new one. |
| Can it cut out one word cleanly? | The whole word is heard 97% of the time, but only 86% for badly said words. With the neighbouring words: 99% and 97%. | Plays the neighbours too when it is unsure. |
| Can it name the wrong sound? | The right sound 76% of the time, the exact swap 60%. | Teaches the expected sound. Never says "you said X". |

**Read these with care.**
- All 23 learners speak Mandarin. Our first users will speak many languages.
- The hint limit was chosen after seeing these results, so real results may be worse.
- The test lines had 10 words or fewer. Longer lines get more hints, and probably more false ones.
- A stricter limit gives fewer hints, not better ones.

**So Ichido is a listening tool with a careful hint.** If the hint fails its checks, we switch it off and everything else still works.

## 4. Promises
**We say:** practice the exact line you need. Hear your word before and now. Your recordings stay on your phone. No account, no ads, no subscription. Works in airplane mode.

**We never say:** a percentage, "perfect", "correct", "native-like", or that we find every mistake.

## 5. App flows
There are three screens: **Home**, **Practice** and **Settings**.

```mermaid
flowchart TD
  H[Home: type a line or open a Practice] --> P[Practice: one line, ready]
  P -->|Record| R[Recording]
  R -->|Stop| Q{Can Ichido match<br/>the Take to the line?}
  Q -->|No| W[Play the whole Take,<br/>or record again]
  W --> R
  Q -->|Yes| V[Review: tap any word]
  V -->|Pick a word, or accept a hint| F[Focus word]
  F -->|Try again| R2[Record the line,<br/>or only a part]
  R2 -->|Stop| T[Focus word:<br/>example, last Take, this Take]
  T -->|Again| R2
  T -->|Another word| V
  T -->|Next line| P
```

### Flow 1: Create a Practice
1. **Home** opens on a text box: "What do you want to say?" On the first visit there is also one sample line to tap.
2. Type or paste. A longer text becomes one Practice with its sentences as lines, in order. You work on one line at a time, and **Next line** moves on.
3. Ichido writes out numbers, money, dates and short forms: "40% in Q3" is read as "forty percent in Q three". Tap to correct it.
4. The line is ready. **Hear an example** and **Record** are both one tap away. Nothing makes a sound until you tap.

| If | Then |
|---|---|
| A line has more than 25 words | Suggest where to cut it. |
| A word is not in the dictionary, such as a name | Play and compare still work. That word never gets a hint. |
| The text is not English | Say that v1 works with English. Keep the text. |
| You change a line after recording | It stays in the same Practice. Old Takes keep their old words. Ichido only compares Takes with the same words. |

### Flow 2: Record a Take
1. Tap **Record**. The first time, one sentence explains why, then iOS asks for the microphone.
2. The button turns active only when sound is really coming in.
3. Say the line and tap **Stop**. The Take is saved before anything else happens.

**Microphone:** the iPhone's own microphone is the default, even with headphones on. This keeps the example in full quality and avoids the phone-call sound of most Bluetooth microphones. The microphone's name is on screen. Tap it to choose another one.

| If | Then |
|---|---|
| Microphone access is refused | Explain, with a button to Settings. The example still plays. |
| Silence, or far too quiet | "I couldn't hear you." Record again. |
| Too loud, or a poor Bluetooth microphone | Play and compare still work. No hint. Suggest what to change. |
| A call, or headphones connect or drop | Stop, save, and say why. |
| 30 seconds pass | Stop and save. |

### Flow 3: Review and try again
**After the first Take**
1. Tap any word to hear it in the example, then in your Take. Tap again to hear it with the words around it. Drag across words to hear a phrase.
2. Ichido may show **one hint**: "Listen to **really** again."
3. Without a hint, it offers a start based only on the text: "**really** has an *r* and an *l*. Many people work on these sounds." This says nothing about your Take, and the screen says so.
4. Tap **Work on this word** to make it your focus word. A word with a sound card shows it here, for example: "For *r*, the tongue does not touch the top of the mouth."

**After the next Take**

5. The focus word stays. You see three buttons: **Example, Last Take, This Take**. One tap plays all three. The line above asks: "Can you hear a difference?"
6. You decide: **Try again**, **Another word** or **Next line**. Ichido does not say whether you fixed it, and shows no new hint while you have a focus word.

**At any time**
- **Practice this part** records only the chosen words. One tap returns to the full line.
- **This is fine** removes a hint. Ichido does not suggest that word again in this Practice.

| What happened | What you see |
|---|---|
| You said something else | "This sounds different from your line." Play the whole Take or record again. |
| A longer word may be missing | "I'm not sure I heard **really**." Every other word still plays. |
| Ichido cannot match the words | Play the two full recordings. |

### Flow 4: Come back
1. **Home** lists Practices, newest first, with the date and number of Takes. Inside a Practice, lines keep their order.
2. **Say it from memory** hides the line until you stop. Then Ichido shows the line first, so you can see what you changed. If the words match, Review works as usual.
3. **Then and now** plays your first and latest Take of the same words, in full or word by word.
4. Delete a Take, a line or a Practice. Ichido asks once, then removes the audio.

### Adding a Reference
The iPhone voice is only an example. To learn from a real person, open the menu on a line and **record** them or **import** an audio file with the same words. It then replaces the example for that line. If the words do not match, Ichido says so and only plays it in full.

## 6. Requirements
**Must** = v1 does not ship without it. **Should** = built last, cut first.

| ID | Requirement | Level |
|---|---|---|
| P1 | Create a Practice from typed or pasted text, with ordered lines. | Must |
| P2 | Write out numbers, money, dates and short forms. Let the user correct them. | Must |
| P3 | Example in US English from the best voice on the phone. | Must |
| P4 | Add a Reference by recording or importing. | Must |
| T1 | Save the Take first, then analyze. | Must |
| T2 | Show and choose the microphone. Check for silence before running the model. | Must |
| R1 | Tap a word or drag a phrase to hear the example, then the Take. | Must |
| R2 | Keep a focus word and play it as example, last Take, this Take. | Must |
| R3 | Practice a part of the line. | Must |
| R4 | One hint, following section 7. **On by default only if it passes section 11.** | Must be built |
| R5 | Sound cards for 6 sounds: *r*, *l*, *s/sh*, *v*, short *i* / long *ee*, and word endings. | Must |
| C1 | List, reopen and delete. Say it from memory. Then and now. | Must |
| X1 | Works in airplane mode from the first launch. The model is inside the app. | Must |
| X2 | Works with VoiceOver and large text. Color is never the only signal. | Must |
| X3 | Backup switch (section 8), and credits for ZIPA, CMUdict and the tuning data. | Must |
| S1 | Slow playback at 0.75 speed. | Should |
| S2 | UK English example voice, once it passes the voice check in section 11. | Should |
| S3 | Save or share one recording. | Should |
| S4 | With a Reference: compare pauses and the rise and fall of the voice. | Should |

## 7. Rules for the hint
1. Check the audio first: loud enough, not distorted, good microphone, and more than half of the sounds fit the line.
2. Skip words under 3 letters, very short words, words not in the dictionary, and words marked "This is fine".
3. Accept every US pronunciation in the dictionary and common short forms. Add British forms before offering the UK voice. Today the app would give hints on its own UK voice.
4. Score the Take and four slightly changed copies of it, and use the middle result. This makes the hint steadier.
5. Suggest only the single weakest word, and only past the limit.
6. With a focus word chosen, show no new hint.
7. The same audio always gives the same result.

## 8. How it is built
- **App:** SwiftUI, iPhone only, **iOS 18 or later** instead of iOS 17. Both run on the same iPhones, and the model already converts for iOS 18.
- **Model:** ZIPA Small INT8 through Core ML, about 70 MB inside the app. Reuse the maths from the Mac engine, with typed text as the target.
- **Languages:** the dictionary, accepted forms, usual score per sound, number rules and sound cards sit behind one language boundary.
- **Unknown words:** a small spelling-to-sound step, used only to find where the word is.
- **Storage:** text in SwiftData, audio as files on the phone.
- **Backup:** an iCloud Backup copies app data to Apple. So Ichido leaves its data out of backups by default. A switch in Settings, "Include in iPhone backup", turns it on. Ichido explains this once, after your third Practice: without it, a lost phone means lost recordings.

## 9. Not in v1
Conversation, courses, streaks, scores, reminders, accounts, sync, Android, other languages, video import, a share-sheet extension, word lists, sound-pair drills, in-app purchases, and a downloaded AI voice (unless step 1 shows we need one).

## 10. Build steps
Each step is one PR with a working app and something the owner can check alone.

| Step | Build | The owner checks |
|---|---|---|
| 1. Prove it on the phone | Scoring engine as a Swift package, with a plain test screen. | Same answers as the lab. Speed and memory. The voice check and the repeat check from section 11. |
| 2. Record and play | Create, record, save, play, delete. Microphone choice. | 50 recordings, with calls and headphones. |
| 3. Hear one word | Example voice, numbers into words, tap a word. | 20 real work lines with names and numbers. |
| 4. The second Take | Focus word, three-way playback, practice a part. | Use it for a real line. Is it better than a voice memo? |
| 5. Help | Hint, sound cards, every "cannot judge" state. | Say the wrong line, skip a word, stay silent. |
| 6. Come back | Home list, lines in order, from memory, then and now. | Return to a line after some days. |
| 7. Reference | Record and import. | A clip from a real person. |
| 8. Ready for testers | First run, VoiceOver, backup, credits, privacy. Then TestFlight. | First launch to second Take, in airplane mode. |
| 9. Should items | S1, S2, S3, S4, in this order. | Each alone. |

**Stop point:** if step 4 is not clearly better than a voice memo for the owner's own lines, fix that before building more.

## 11. Checks
There is no tracking in the app. We use checks the owner can run, then testers.

| Check | Target | When |
|---|---|---|
| Stop to Review, for a 10-second Take | Under 1 second | Step 1 |
| **Voice check:** 20 examples from the basic iPhone voice, whole and word by word | Clear enough to copy. If not, try Kokoro, after its licence check. | Step 1 |
| **Own-voice check:** each example voice reads 200 lines (by script) | Hints on at most 2 lines | Step 1 |
| **Repeat check:** 10 lines, 5 Takes each, spoken the same way | No line gets hints on two different words in more than 1 of 10 lines | Step 1 |
| Takes lost in 50 recordings | 0 | Step 2 |
| **Word playback:** tap every word in 20 Takes | The whole word is heard at least 95% of the time | Step 3 |
| First launch to second Take, without help | Under 2 minutes | Step 8 |
| **Hints on new adult speakers**, from several first languages | At most 1 in 4 hints on a fine word. Hints on at most 1 in 20 clear Takes in any accent group. | Before the public release |
| Speed on the oldest supported iPhone | Under 2 seconds, or raise the minimum | Before the public release |

**What decides the hint:**
- If the own-voice or repeat check fails, hints stay off.
- If both pass, hints are on for TestFlight.
- For the public release, hints are on by default only after the new-speaker check passes. That check needs recordings and listeners we do not have yet. Until then the hint is a switch in Settings, off and marked "experimental".

## 12. What this PRD changes
Merging the PR accepts these changes. Each is in the [decision log](../decisions.md).

| Before | Now | Why |
|---|---|---|
| Labels: good / try again / not sure | One hint, or nothing | It points to only 1 in 5 problem words, so "good" would often be false. |
| Up to two issues | One focus word, kept across Takes | Hints jump too easily between words. |
| "Try again" needs two checks to agree | One score, from five copies of the Take | Both checks use the same model. Adding the lab's second method did not make hints more accurate. |
| Targets: 80% confirmed, 85% same across repeats | The checks in section 11 | The old targets were for a "wrong" label. A hint to listen again claims less. |
| US and UK voices at launch | US first, UK after its check | The app gives hints on its own UK voice. |
| Pauses and pitch comparison at launch | Should | It needs a Reference, which most Takes will not have. |
| iOS 17 | iOS 18 | Same iPhones, less work. |
| Nothing said about backups | Out of backups unless the user turns it on | Otherwise iCloud Backup copies recordings off the phone. |
| Tips hand-written, never by an AI | Six fixed cards, drafted from published sources and approved by the owner. The app never writes tips. | One person can finish it, and every card is still checked. |

## 13. Biggest risks
| Risk | What we do |
|---|---|
| Learners cannot hear the difference themselves. | Focus on one word, play it three ways, add a sound card. Ask the first testers this exact question. |
| The basic iPhone voice is too robotic to copy. | Find out in step 1. References are in v1. |
| Hints are wrong or jump around. | Keep the focus word. Hints stay off until they pass. |
| The public release has no hints and feels too thin. | Step 4 must be worth it alone. That is the stop point. |
