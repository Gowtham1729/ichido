"""Scores a Take against its typed sentence. Reference code for lab check 1 (see the .md file).

Runs only next to the Mac app's sound lab, which holds the recordings and cached model output:

    LAB=<pron-lab>/proto  <pron-lab>/proto/engines/.venv/bin/python lab-1-typed-text-check.py cmudict.dict

cmudict.dict: https://github.com/cmusphinx/cmudict. Prints the "one hint per Take" table.
"""
import collections, hashlib, itertools, json, os, pickle, re, sys
from pathlib import Path

import numpy as np

LAB = Path(os.environ["LAB"])
sys.path.insert(0, str(LAB / "eng_final"))
import core  # noqa: E402  alignment, CTC likelihoods

TAG = "eng_final-zipacm-v1"  # cached ZIPA Small log-probabilities from the 16-bit Core ML model

# Dictionary sound -> accepted ZIPA spellings, most usual first.
SOUNDS = {
    "AA": ["ɑ", "ɔ", "ɒ"], "AE": ["æ"], "AH": ["ʌ", "ə"], "AO": ["ɔ", "ɑ", "ɒ"], "AW": ["aʊ"], "AY": ["aɪ"],
    "B": ["b"], "CH": ["tʃ"], "D": ["d"], "DH": ["ð"], "EH": ["ɛ"], "ER": ["ə˞", "ɜ˞", "ə", "ɜ"], "EY": ["eɪ"],
    "F": ["f"], "G": ["ɡ", "g"], "HH": ["h"], "IH": ["ɪ"], "IY": ["i"], "JH": ["dʒ"], "K": ["k"], "L": ["l"],
    "M": ["m"], "N": ["n"], "NG": ["ŋ"], "OW": ["oʊ", "əʊ"], "OY": ["ɔɪ"], "P": ["p"], "R": ["ɹ"], "S": ["s"],
    "SH": ["ʃ"], "T": ["t", "ɾ"], "TH": ["θ"], "UH": ["ʊ"], "UW": ["u"], "V": ["v"], "W": ["w"], "Y": ["j"],
    "Z": ["z"], "ZH": ["ʒ"],
}
# Near-equal sounds that never count as a rival.
SAME = {"ʌ": "ə", "ə": "ʌɪ", "ɪ": "ə", "ɔ": "ɑɒ", "ɑ": "ɔɒ", "t": "ɾʔ", "ɾ": "td"}


def read_dictionary(path):
    out = {}
    for line in open(path):
        parts = line.split("#")[0].split()
        out.setdefault(re.sub(r"\(\d+\)$", "", parts[0]), []).append([re.sub(r"\d", "", p) for p in parts[1:]])
    return out


def cached(wav):
    p = Path(wav).resolve()
    st = p.stat()
    key = hashlib.sha1(f"{TAG}|{p}|{st.st_size}|{st.st_mtime_ns}|{()!r}".encode()).hexdigest()[:20]
    return pickle.loads((LAB / "harness/cache/features" / TAG / f"{p.stem}.{key}.pkl").read_bytes())


def variants(word, dictionary, ids):
    prons = dictionary.get(re.sub(r"[^a-z']", "", word.lower()).strip("'"))
    if not prons:
        return None
    out = []
    for pron in prons[:4]:
        for combo in itertools.islice(itertools.product(*(SOUNDS[s] for s in pron)), 24):
            seq = [ids[t] for sound in combo for t in sound if t in ids]
            if seq not in out:
                out.append(seq)
    return out


def score_sounds(feat, words, dictionary):
    """Returns (sound, word index, likelihood score, margin) per expected sound, or None."""
    vocab, blank = feat["vocab"], feat["blank"]
    ids = {t: i for i, t in enumerate(vocab)}
    lp = core.fold_specials(feat["lp"].astype(float), blank, core.fold_ids(vocab, blank))
    options = [variants(w, dictionary, ids) for w in words]
    if any(o is None for o in options):
        return None

    chosen = [o[0] for o in options]
    for attempt in range(2):  # align, pick each word's best accepted variant, align again
        seq = [t for c in chosen for t in c]
        word_of = [i for i, c in enumerate(chosen) for _ in c]
        spans = core.viterbi_align(lp, seq, blank)
        if spans is None:
            return None
        regions = core.regions(spans, len(lp))
        windows = core.word_windows_from_regions(regions, word_of)
        if attempt == 0:
            for i, opts in enumerate(options):
                lo, hi = windows[i]
                chosen[i] = opts[int(np.argmax(core.ctc_loglik_batch(lp[lo : hi + 1], opts, blank)))]

    out = [None] * len(seq)
    for w in range(len(words)):
        at = [k for k, x in enumerate(word_of) if x == w]
        lo, hi = windows[w]
        win = lp[lo : hi + 1]
        peak = win.max(0).copy()
        peak[blank] = core.NEG
        rivals = [int(c) for c in np.argsort(-peak)[: core.MAX_CAND] if peak[c] > core.CAND_LP]
        canon = [seq[k] for k in at]
        tries, owner = [canon], [None]
        for j, c in enumerate(canon):  # swap, add or drop one sound
            same = {ids[t] for t in SAME.get(vocab[c], "") if t in ids}
            for q in rivals:
                if q != c and q not in same:
                    tries.append(canon[:j] + [q] + canon[j + 1 :]); owner.append(j)
                tries.append(canon[: j + 1] + [q] + canon[j + 1 :]); owner.append(j)
            tries.append(canon[:j] + canon[j + 1 :]); owner.append(j)
        ll = core.ctc_loglik_batch(win, tries, blank)
        for j, k in enumerate(at):
            v = ll[[0] + [n for n, o in enumerate(owner) if o == j]]
            v = v[np.isfinite(v)]
            fit = max(core.GOP_FLOOR, min(0.0, ll[0] - np.logaddexp.reduce(v))) if np.isfinite(ll[0]) else core.GOP_FLOOR
            a, b = regions[k]
            part = lp[a : b + 1]
            others = part.copy()
            others[:, [seq[k], blank] + [ids[t] for t in SAME.get(vocab[seq[k]], "") if t in ids]] = core.NEG
            out[k] = (vocab[seq[k]], w, float(fit), float((part[:, seq[k]] - others.max(1)).max()))
    return out


def usual_scores(takes):
    """Average score per sound on tuning speakers' fine words, pulled towards the overall average."""
    seen = collections.defaultdict(list)
    for t in takes:
        if t["split"] == "tune":
            for sound, w, fit, margin in t["sounds"]:
                if t["set"] == "ts2" or t["labels"][w] == "same":
                    seen[sound].append((fit, margin))
    overall = np.concatenate([np.array(v) for v in seen.values()]).mean(0)
    return {s: (np.array(v).sum(0) + 20 * overall) / (len(v) + 20) for s, v in seen.items()}, overall


def weakest_word(t, usual, overall):
    best = (-np.inf, None)
    for i, w in enumerate(t["take_words"]):
        gaps = np.array([usual.get(s, overall) - np.array([f, m]) for s, j, f, m in t["sounds"] if j == i])
        long_enough = len(re.sub("[^A-Za-z]", "", w["word"])) >= 3 and w["start"] is not None and w["end"] - w["start"] >= 0.12
        if len(gaps) and long_enough:
            best = max(best, (float(gaps[:, 0].max() + gaps[:, 1].max()), i))
    return best


def main():
    dictionary = read_dictionary(sys.argv[1])
    takes, seen = [], set()
    for name in ("ts1", "ts2"):
        for line in open(LAB / f"harness/sets/{name}.jsonl"):
            t = json.loads(line)
            if name == "ts1" and t["take_wav"] in seen:
                continue  # same Take listed once per example voice
            seen.add(t["take_wav"])
            t["sounds"] = score_sounds(cached(t["take_wav"]), [w["word"] for w in t["take_words"]], dictionary)
            if t["sounds"]:
                takes.append(t)
    usual, overall = usual_scores(takes)
    groups = {
        "adult learners": [t for t in takes if t["set"] == "ts1" and t["split"] == "test" and t["meta"]["age"] >= 16],
        "clear US speech": [t for t in takes if t["set"] == "ts2" and t["split"] == "test"],
    }
    for limit in (12, 14, 16):
        for name, group in groups.items():
            hits = collections.Counter()
            for t in group:
                score, word = weakest_word(t, usual, overall)
                if score > limit:
                    hits[t["labels"][word]] += 1
            print(f"limit {limit} {name}: {sum(hits.values())} of {len(group)} Takes", dict(hits))


if __name__ == "__main__":
    main()
