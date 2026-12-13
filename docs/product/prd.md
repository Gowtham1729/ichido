# Ichido for iPhone: product requirements (v1)

**Status:** final for v1, after two devil's advocate rounds. Merging the PR accepts it.

**Words used here**
- **Practice:** something you want to say, saved as one line or several lines in order.
- **Take:** one recording of one line.
- **Reference:** a recording of the same line by someone you want to learn from. Optional.
- **Review:** listening to a Take next to the example, word by word.
- **Focus:** the word or short phrase you are working on now.
- **Hint:** Ichido suggesting one word to focus on.

## 1. The product in short
Ichido helps you say a real line better. Type the line you need, such as tomorrow's interview answer. Hear an example, record yourself, and pick one word to work on. Record again, then hear that word three ways: **the example, before, now**.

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
| Saycent, Phonema, Articulate (offline, own text) | They lead with a judgement of your speech. Learners often complain about such judgements in other apps. |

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
| Does the hint stay on the same word? | Not reliably. A tiny change in the same recording moved or removed it in about 3 of 10 cases. | Keeps your focus for the next Take and does not look for a new word. |
| Can it cut out one word cleanly? | The whole word is heard 97% of the time, but only 86% for badly said words. With the words around it: 99% and 97%. | Plays the words around it too when the match is weak. |
| Can it name the wrong sound? | The right sound 76% of the time, the exact swap 60%. | Teaches the expected sound. Never says "you said X". |

**Read these with care.**
- All 23 learners speak Mandarin. Our first users will speak many languages.
- One clear Indian English speaker got a hint in 5% of Takes, against 1% for US speakers. People who learned British-style English may get more wrong hints.
- The hint limit was chosen after seeing these results, so real results may be worse.
- The test lines had 10 words or fewer. Longer lines get more hints, and probably more false ones.
- A stricter limit gives fewer hints, not better ones.

**So Ichido is a listening tool with a careful hint.** If the hint fails its checks, we switch it off and everything else still works.

## 4. Promises
**We say:** practice the exact line you need. Hear your word before and now. Your recordings stay on your phone unless you share them or turn on backup. No account, no ads, no subscription. Works in airplane mode.

**We never say:** a percentage, "perfect", "correct", "native-like", or that we find every mistake.

## 5. App flows
There are three screens: **Home**, **Practice** and **Settings**.

```mermaid
flowchart TD
  H[Home: type a line or open a Practice] --> P[Practice: one line, ready]
  P -->|Record| R[Recording]
  R -->|Stop| Q{Can Ichido match<br/>the Take to the line?}
  Q -->|No| W[Play the two full recordings]
  W -->|Record again| R
  Q -->|Yes, no focus yet| V[Review: tap any word]
  Q -->|Yes, with a focus| T[Focus: Example, Before, Now]
  V -->|Choose a focus| T
  V -->|Record again| R
  T -->|Record again: whole line or only this part| R
  T -->|Another word| V
  V -->|Next line| P
  T -->|Next line| P
```

### Flow 1: Create a Practice
1. **Home** opens on a text box: "What do you want to say?" On the first visit there is also one sample line to tap.
2. Type or paste. A longer text becomes one Practice with its sentences as lines, in order. You work on one line at a time, and **Next line** moves on.
3. Ichido writes out numbers, money, dates and short forms: "40% in Q3" is read as "forty percent in Q three". Tap to correct it. You can also change how a name is read, for example *Priya* as *pree-ya*.
4. The line is ready. **Hear an example** and **Record** are both one tap away. Nothing makes a sound until you tap.
5. Ichido may mark one word to watch, based only on the text: "**think** has a *th*. Many people work on this sound." Tap it to see the sound card. Tap **Not for me** and Ichido stops marking that sound.

| If | Then |
|---|---|
| A line has more than 25 words | Suggest where to cut it. |
| A word is not in the dictionary, such as a name | Play and compare still work. That word never gets a hint. |
| The text is not English | Say that v1 works with English. Keep the text. |
| You change a line after recording | It stays in the same Practice. Old Takes keep their old words. Ichido can compare any word that is in both Takes, even if the rest of the line changed. |

### Flow 2: Record a Take
1. Tap **Record**. The first time, one sentence explains why, then iOS asks for the microphone.
2. The button turns active only when sound is really coming in.
3. Say the line and tap **Stop**. The Take is saved before anything else happens.

**Microphone:** the iPhone's own microphone is the default, even with headphones on. This keeps the example in full quality and avoids the phone-call sound of most Bluetooth microphones. The microphone's name is on screen. Tap it to choose another one.

| If | Then |
|---|---|
| Microphone access is refused | Explain, with a button to Settings. The example still plays. |
| Silence, or far too quiet | "I couldn't hear you." Record again. This is the only kind of Take that is not kept. |
| Too loud, or a poor Bluetooth microphone | Play and compare still work. No hint. Suggest what to change. |
| A call comes in, or the microphone in use changes | Stop, save, and say why. |
| 30 seconds pass | Stop and save. |

### Flow 3: Review and try again
**Record again** is always the main button and **Next line** is always on screen. You never need a focus to use them.

**Without a focus**
1. Tap any word to hear it in the example, then in your Take. Drag across words to hear a phrase.
2. Ichido may show **one hint**: "Listen to **really** again." If there is no hint, it only says "Tap any word to compare."
3. Tap **Work on this** to make a word or phrase your focus. If one of its sounds has a card, one card shows here, for example: "For *r*, the tongue does not touch the top of the mouth." After a hint, it is the card for the weakest sound, or no card if that sound has none. Otherwise it is the first matching sound in the word.

**With a focus**

4. Record the **whole line** or **only this part**. Both are Takes.
5. Three buttons play your focus: **Example, Before, Now**. One more button plays all three. The line above asks: "Can you hear a difference?"
6. **Before** is the newest earlier Take that contains your focus. If there is none, you see only **Example** and **Now**. With two or more earlier Takes, you can switch **Before** to the first one, because that is where progress is easiest to hear.
7. Ichido does not say whether you fixed it, and shows no new hint. Your focus ends when you choose another word, go to the next line or leave the Practice.

**This is fine** removes a hint. Ichido does not suggest that word again in this Practice.

| What happened | What you see |
|---|---|
| You said something else | "This sounds different from your line." Play the whole Take or record again. |
| A longer word may be missing | "I'm not sure I heard **really**." Tapping it plays that part of the Take with the words around it. All other words play as usual. |
| A word would get a hint and "not sure I heard it" | Only "not sure I heard it". |
| The match for a word is weak (the starting limit is in the [lab note](../research/lab-1-typed-text-check.md)) | The first tap already plays the words around it too. |
| Ichido cannot match the words at all | Play the two full recordings. |

### Flow 4: Come back
1. **Home** lists Practices, newest first, with the date and number of Takes. Inside a Practice, lines keep their order.
2. **Say it from memory** hides the line until you stop. Then Ichido shows the line and plays your Take, so you can notice what you changed. Review works for the words it can match.
3. **Then and now** plays your first and latest Take of the whole line, in full or word by word.
4. Delete a Take, a line or a Practice. Ichido asks once, then removes the audio.

### Adding a Reference
The iPhone voice is only an example. To learn from a real person, open the menu on a line and **record** them or **import** an audio file with the same words: one line per file, no trimming in v1. It then replaces the example for that line. If the words do not match, Ichido says so and only plays it in full.

## 6. Requirements
**Must** = v1 does not ship without it. **Should** = built last, cut first.

| ID | Requirement | Level |
|---|---|---|
| P1 | Create a Practice from typed or pasted text, with ordered lines. | Must |
| P2 | Write out numbers, money, dates and short forms. Let the user correct them, and change how a name is read. | Must |
| P3 | US English example from the best voice on the phone. | Must |
| P4 | Add a Reference by recording or importing. | Must |
| T1 | Save the Take first, then analyze. Record again and Next line are always available. | Must |
| T2 | Show and choose the microphone. Check for silence before running the model. | Must |
| R1 | Tap a word or drag a phrase to hear the example, then the Take. | Must |
| R2 | Keep a focus (word or phrase) and play it as Example, Before, Now. | Must |
| R3 | Record only the focus, or the whole line. | Must |
| R4 | One hint, following section 7. **Must be built. Released only if it passes section 11.** | Must |
| R5 | Seven sound cards: *r*, *l*, *th*, *s/sh*, *v*, short *i* / long *ee*, and word endings. | Must |
| C1 | List, reopen and delete. Say it from memory. Then and now. | Must |
| X1 | Works in airplane mode from the first launch. The model is inside the app. | Must |
| X2 | Works with VoiceOver and large text. Color is never the only signal. | Must |
| X3 | Backup switch (section 8), and credits for ZIPA, CMUdict and the tuning data. | Must |
| S1 | Slow playback at 0.75 speed. | Should |
| S2 | Save or share one recording. | Should |

## 7. Rules for the hint
1. Check the audio first: loud enough, not distorted, good microphone, and more than half of the sounds fit the line.
2. Skip words under 3 letters, very short words, words not in the dictionary, and words marked "This is fine".
3. Accept every pronunciation in the dictionary and common short forms. The dictionary is American. Until British forms work, also skip a short list of common words that British English says differently, such as *schedule* and *after*.
4. Suggest only the single weakest word, and only past the limit.
5. With a focus chosen, show no new hint.
6. The same audio always gives the same result.
7. Score each Take once. If the repeat check fails, score five slightly changed copies and use the middle result, then check again. In the lab this made hints a little steadier, not more correct.

## 8. How it is built
- **App:** SwiftUI, iPhone only, **iOS 18 or later** instead of iOS 17. Both run on the same iPhones, and the model already converts for iOS 18.
- **Model:** ZIPA Small INT8 through Core ML, about 70 MB inside the app. Reuse the maths from the Mac engine, with typed text as the target.
- **Languages:** the dictionary, accepted forms, usual score per sound, number rules and sound cards sit behind one language boundary.
- **Unknown words:** a small spelling-to-sound step, used only to find where the word is.
- **Storage:** text in SwiftData, audio as files on the phone.
- **Backup:** an iCloud Backup copies app data to Apple. So Ichido leaves its data out of backups by default, from the first build. A switch in Settings, "Include in iPhone backup", turns it on. Ichido explains this once, after your tenth Take: without it, a lost or new phone can mean lost recordings.

## 9. Not in v1
Conversation, courses, streaks, scores, reminders, accounts, sync, Android, other languages, video import, a share-sheet extension, UK example voice, comparing pauses and pitch, word lists, sound-pair drills, in-app purchases, and a downloaded AI voice (unless step 1 shows we need one).

## 10. Build steps
Each step is one PR with a working app and something the owner can check alone.

| Step | Build | The owner checks |
|---|---|---|
| 1. Prove it on the phone | Scoring engine as a Swift package, with a plain test screen. | Same answers as the [lab script](../research/lab-1-typed-text-check.py). Every "Step 1" check in section 11. |
| 2. Record and play | Create, record, save, play, delete. Microphone choice. Files left out of backup. | 50 recordings, with calls and headphones. |
| 3. Hear one word | Example voice, numbers into words, tap a word. | 20 real work lines with names and numbers. |
| 4. The second Take | Focus, Example / Before / Now, record only a part. | The stop point below. |
| 5. Help | Hint, sound cards, every "cannot judge" state. | Say the wrong line, skip a word, stay silent. |
| 6. Come back | Home list, lines in order, from memory, then and now. | Return to a line after some days. |
| 7. Reference | Record and import. | A clip from a real person. |
| 8. Ready for testers | First run, VoiceOver, backup switch, credits, privacy. Then TestFlight. | First launch to second Take, in airplane mode. |
| 9. Should items | S1, then S2. | Each alone. |

**Stop point after step 4.** Do the same real line with a voice memo and with Ichido. In Ichido, hearing one word in the example, before and now must take one tap and under 5 seconds. Then ask: "Would I use this tomorrow if I had not built it?" If not, fix that before building more.

## 11. Checks
There is no tracking in the app. We use checks the owner can run, then testers.

| Check | Target | When |
|---|---|---|
| From Stop to words you can tap, for a 10-second Take | Under 1 second. The hint may come a moment later. | Step 1 |
| **Voice check:** 20 examples from the basic iPhone voice, whole and word by word | Clear enough to copy. If not, try Kokoro, after its licence check. | Step 1 |
| **Own-voice check:** each voice the app offers reads 200 lines (by script) | Hints on at most 2 lines. Also run UK and Indian voices, for information. | Step 1 |
| **Repeat check:** 10 lines, 5 Takes each. In each line, say one word wrong on purpose, the same way every time. | At least 5 lines get a hint in two or more Takes. At most 1 line gets hints on two different words. | Step 1 |
| Takes lost in 50 recordings | 0 | Step 2 |
| **Word playback:** tap every word in 20 Takes | The whole word is heard at least 95% of the time. Count badly said words separately: also 95%. | Step 3 |
| First launch to second Take, without help | Under 2 minutes | Step 8 |
| **Hints on new adult speakers**, from several first languages | At most 1 in 4 hints on a fine word. Hints on at most 1 in 20 clear Takes in any accent group. | Before the public release |
| Speed on the oldest supported iPhone | Under 2 seconds, or raise the minimum | Before the public release |

**What decides the hint:**
- If the own-voice or repeat check fails, the hint stays off.
- If both pass, it is on for TestFlight.
- It is in the public release only after the new-speaker check passes. That check needs recordings and listeners we do not have yet. **So the first public release may have no hint**, and the app must be worth using without it.

## 12. What this PRD changes
Merging the PR accepts these changes. Each is in the [decision log](../decisions.md), with the older entry left in place.

| Before | Now | Why |
|---|---|---|
| Labels: good / try again / not sure | One hint, or nothing | It points to only 1 in 5 problem words, so "good" would often be false. |
| Up to two issues | One hint. Your focus stays the same across Takes | Hints jump too easily between words. |
| "Try again" needs two checks to agree | One check | We tested it. Asking ZIPA for a free reading as well changed 35 hints to 34 and made none of them better. |
| Targets: 80% confirmed, 85% same across repeats | The checks in section 11 | The old targets were for a "wrong" label. A hint to listen again claims less. |
| US and UK voices at launch | US only. UK later, with British forms in the hint | The app gives hints on its own UK voice. |
| Accept clear variants in any accent | Still the goal. Common words with a British form are skipped for now | The dictionary is American. |
| Compare pauses and pitch with a Reference | After v1 | Most Takes will not have a Reference. |
| One sentence per Practice | One or more lines, still one line at a time | An interview answer is several sentences. |
| Show the active microphone | Also use the iPhone microphone by default | It keeps full sound quality with headphones on. |
| iOS 17 | iOS 18 | Same iPhones, less work. |
| Nothing said about backups | Out of backups unless the user turns it on | Otherwise iCloud Backup copies recordings off the phone. |
| Tips hand-written, never by an AI | Seven fixed cards, drafted from published sources and approved by the owner. The app never writes tips. | One person can finish it, and every card is still checked. |

## 13. Biggest risks
| Risk | What we do |
|---|---|
| Learners cannot hear the difference themselves. | One focus, played three ways, with a sound card. Ask the first testers this exact question. |
| The basic iPhone voice is too robotic to copy. | Find out in step 1. References are in v1. |
| Without hints, the app feels too thin. | The stop point after step 4 tests exactly this. |
