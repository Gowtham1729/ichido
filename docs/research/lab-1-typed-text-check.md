# Lab check 1: can we judge a Take from the typed sentence alone?

Run on 2026-12-12 on a Mac, using recordings that already existed in the Mac app's sound lab. No new recordings, no listeners, no iPhone.

## Why
The Mac lab only ever compared a Take with **another recording**. Ichido's first Take often has no Reference, so it must compare the Take with the **typed sentence**. Nobody had measured that.

## How
The script is [lab-1-typed-text-check.py](lab-1-typed-text-check.py). It prints the main table below.

1. Look up each word in CMUdict. Allow its listed variants, plus common swaps such as the two "o" sounds in *caught* and *cot*.
2. Line those sounds up with the Take, using ZIPA Small (the Core ML build from the Mac lab, 16-bit).
3. Score how well the audio supports each expected sound against its best rival. Subtract the usual score for that sound, learned from the tuning half of the data.
4. The word's score is its weakest sound. Show at most one word per Take, and only above a cut-off.

Words under 3 letters or 0.12 seconds never count. Tuning and test speakers are different people.

## Results: one hint per Take
Learner data is SpeechOcean762: 115 test Takes by 23 adults whose first language is Mandarin, rated by five experts. "Clear problem" means the experts marked a sound or the word as wrong. "Smaller problem" means at least one rater took something off. "Nothing wrong" means full marks from all five.

| Cut-off | Takes with a hint | On a clear problem | On a smaller problem | On nothing wrong | Takes with a clear problem where the hint found one |
|---|---|---|---|---|---|
| 12 (looser) | 54 of 115 (47%) | 27 (50%) | 17 (31%) | 10 (19%) | 27 of 46 (59%) |
| **14 (proposed)** | 35 of 115 (30%) | 20 (57%) | 7 (20%) | 8 (23%) | 20 of 46 (43%) |
| 16 (stricter) | 20 of 115 (17%) | 11 (55%) | 4 (20%) | 5 (25%) | 11 of 46 (24%) |

How often a hint appears on clear speech, where every hint is a mistake:

| Speakers (read sentences) | Takes | At 12 | At 14 | At 16 |
|---|---|---|---|---|
| US English, several voices | 146 | 1.4% | 0.7% | 0% |
| Indian English, one man | 94 | 14.9% | 5.3% | 2.1% |
| Scottish English, one man | 95 | 4.2% | 1.1% | 0% |

**Typed text against a recording.** Telling problem words from fine words, the typed-text method scores 0.87 and the lab's recording method 0.85 (1.0 is perfect, 0.5 is guessing). They are about equal. Adding the two together did not help enough to matter.

**Naming the sound.** On computer-made mistakes with one known wrong sound, the weakest sound was the right one in 44 of 58 hinted words (76%). The exact swap ("you said *s*") was right in 35 of 58 (60%).

**Wrong sentence.** If more than half the sounds look weak, refuse to judge. That caught 91% of wrong sentences and refused 2% of correct learner Takes.

**Skipped word.** Found in 64% of cases. 1.2% of spoken words were wrongly called skipped.

**Silence and noise.** The model "hears" a vowel in pure silence, hum and taps. A loudness check must come before the model.

**Word playback.** We compared word positions with a second aligner, on the 115 adult test Takes. The last two columns show how often the played audio contains the whole word.

| Words | Start and end both within 0.15 s | Word plus 0.15 s each side | With the words around it |
|---|---|---|---|
| Rated fine (485) | 92% | 97% | 99% |
| Clear problem (113) | 74% | 86% | 97% |

The words that matter most are the hardest to cut out. The second aligner can be wrong too.

Starting rule for the app: if a word's score is above 6 (the hint limit is 14), play the words around it too. On these Takes that covers 45% of words and raises problem words from 86% to 97%.

**Does the hint stay put?** Same recordings, slightly changed, at cut-off 14. Of the Takes with a hint before or after the change, the hint stayed on the same word in:

| Change | One pass | Middle of five altered copies |
|---|---|---|
| Faint noise | 74% | 91% |
| Moderate noise | 63% | 70% |
| 0.01 s cut from the start | 69% | 81% |
| 3% faster | 64% | 76% |

On the tuning speakers the five-copy version helped less (52% to 76%). It did not change how many hints were right. Real repeats will vary more than this. These changes are similar to the ones used to make the five copies, so the real gain is probably smaller.

**Example voices.** On 16 work sentences chosen for British-sounding words, the US Mac voice got 0 hints and the UK voice 3 (*schedule*, *after* twice). Adding the British "ah" and *schedule* with "sh" did not fix the UK voice. CMUdict is a US dictionary, so UK English needs its own work.

**False "missing word" messages.** Learners who said every word would see one in 4% of Takes if only words of 4 letters or more count, and in 17% if all words count.

**Does a second check help?** No. Requiring the lab's recording method to agree did not raise the share of correct hints. Requiring ZIPA's free reading (what it hears without knowing the line) to agree gave 34 hints instead of 35: 19 clear, 6 smaller, 9 fine.

**Which sounds.** Over all 280 adult Takes, *th* in *think* and *n* were the sounds hints pointed to most often (7 of 73 each). All these speakers have the same first language, so this is not a ranking for everyone.

## What this does not tell us
- The numbers are small. 35 hints from 23 people, all with the same first language, can easily move by 15 points.
- The cut-off of 14 was picked after seeing the test results, so treat that row as hopeful until it is checked on new speakers.
- The recordings are short, read aloud and clean. Real Takes on an iPhone will differ.
- Nothing here measures a person repeating a line. The test above only alters one recording.
- Takes with a word outside the dictionary were left out, so names are untested.
- The test lines were short: up to 10 words for learners. Takes with more than 7 words got hints twice as often (39% against 21%), so longer lines will probably get more.
- The Indian and Scottish results come from one voice each.

At word level, the hint points to 20 of 113 clear-problem words (18%). A random word in these Takes has a clear problem 16% of the time, against 57% for hinted words.

Data: [SpeechOcean762](https://www.openslr.org/101/) and [CMU ARCTIC](http://festvox.org/cmu_arctic/). Dictionary: [CMUdict](https://github.com/cmusphinx/cmudict).
