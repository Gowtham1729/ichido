# Open questions

The [PRD](product/prd.md) settles what v1 is. These are the questions it leaves open, in the order we can answer them. Move each answer to the [decision log](decisions.md). See the [synthesis](research/synthesis.md) and [lab check 1](research/lab-1-typed-text-check.md) for the evidence.

## The owner can answer alone, while building

### 1. Is the basic iPhone voice good enough to copy?
Build step 1. Listen to 20 examples, whole and word by word. If they are too robotic, compare Kokoro, after checking the licences of its code, weights and voices.

### 2. Is the scoring engine fast and light enough on a real iPhone?
Build step 1. Measure speed, memory and heat on the owner's phone, then the install size. Before the public release, repeat on the oldest iPhone that runs iOS 18, or raise the minimum.

### 3. Does the hint stay steady when one person repeats a line?
Build step 1. Run the repeat check and the own-voice check in the PRD. If either fails, the hint stays off.

### 4. How should the app read names and unusual words?
Build step 3. Try a small spelling-to-sound model such as [Leokani](https://huggingface.co/milliwattlabs/leokani-g2p) on 20 real lines. In v1 it only finds where the word is. These words never get a hint.

### 5. Is hearing one word "before and now" better than a voice memo?
The stop point after build step 4.

## Needs testers or recordings, after the first version

### 6. Can the hint be trusted on new speakers?
It needs adult recordings from several first languages, with clear and mistaken speech, and at least two trained listeners. Include people who learned British-style English. Never use customer Takes. Get written rights for commercial use. The targets are in the PRD. Until this passes, the public release has no hint.

### 7. Can learners hear the difference themselves?
Ask the first testers after their second Take, with and without a sound card.

### 8. Should a Japanese interface come early?
Launch in English in the US and Canada. Then let Japanese learners try the core flows in both languages. Bring Japanese forward if English instructions keep blocking them and a Japanese reviewer can check every sound card.

### 9. Which Bluetooth microphones are good enough for a hint?
Record the same lines with the iPhone microphone, AirPods and a basic headset. Compare *s*, *sh* and *th*, and the first and last sounds.

## After launch

### 10. Tip jar or one-time unlock?
Start with a tip jar unless returning users name an extra feature worth buying once. Keep practice and playback free. The final choice and price are the owner's call.
