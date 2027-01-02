"""How likely a fill-in-the-blank model finds each word of the trial in its gap.

Python, because the model's tokenizer and runtime need it. Nothing is
downloaded here: give it the folder with model_int8.onnx and tokenizer.json.

    python -I tool/scribbles/also/fill.py MODEL_FOLDER [--whole]

For each word two numbers, and with --whole a third:
  blank  the word's pieces, all hidden at once: the mean log likelihood of a piece
  each   one piece hidden at a time: the mean
  whole  one piece of the whole sentence hidden at a time: the sum (slow: only the half kept apart)
"""
import json
import pathlib
import sys
import time

import numpy as np
import onnxruntime as ort
from tokenizers import Tokenizer

folder, trial = pathlib.Path(sys.argv[1]), pathlib.Path(__file__).parent / "trial"
WAYS = ("blank", "each", "whole")[: 3 if "--whole" in sys.argv else 2]
LANGS = ("en", "es", "fr", "ar", "ko")
tok = Tokenizer.from_file(str(folder / "tokenizer.json"))
options = ort.SessionOptions()
options.intra_op_num_threads = 6 if len(WAYS) > 2 else 1  # one, as in the app's worker; the slow way is not timed
t = time.time()
net = ort.InferenceSession(str(folder / "model_int8.onnx"), options, providers=["CPUExecutionProvider"])
print("loaded in %.1f s," % (time.time() - t), [i.name for i in net.get_inputs()], file=sys.stderr)
MASK = tok.token_to_id("<mask>") or tok.token_to_id("[MASK]")
assert MASK is not None
names = {i.name for i in net.get_inputs()}


def likely(ids, hide):
    """Log likelihood of each hidden piece; one row of the batch for each list in hide."""
    rows = np.array([ids] * len(hide), dtype=np.int64)
    for r, places in enumerate(hide):
        rows[r, places] = MASK
    feed = {"input_ids": rows, "attention_mask": np.ones_like(rows)}
    logits = net.run(None, {k: v for k, v in feed.items() if k in names})[0]
    out = []
    for r, places in enumerate(hide):
        for p in places:
            x = logits[r, p].astype(np.float64)
            out.append(float(x[ids[p]] - x.max() - np.log(np.exp(x - x.max()).sum())))
    return out


def judge(text, word):
    a = text.index("{}")
    e = tok.encode(text.replace("{}", word))
    mine = [i for i, (x, y) in enumerate(e.offsets) if y > x and x < a + len(word) and y > a]
    inner = [i for i, (x, y) in enumerate(e.offsets) if y > x]
    times = [time.perf_counter()]
    score = []
    for hide, total in (([mine], np.mean), ([[i] for i in mine], np.mean), ([[i] for i in inner], np.sum))[: len(WAYS)]:
        score.append(float(total(likely(e.ids, hide))))
        times.append(time.perf_counter())
    return score, [y - x for x, y in zip(times, times[1:])], len(mine)


kept = folder / ("scores-%s.jsonl" % WAYS[-1])  # a run that was stopped goes on where it was
known = {}
if kept.exists():
    for line in kept.read_text("utf-8").splitlines():
        try:
            k, v = json.loads(line)
            known[tuple(k)] = v
        except ValueError:
            pass
cases, gap = [], 0
for lang in LANGS:
    nth = 0
    for line in (trial / (lang + ".txt")).read_text("utf-8").splitlines():
        if line.startswith("@"):
            text, _ = (x.strip() for x in line[1:].split("|"))
            gap, nth = gap + 1, nth + 1
        elif line:
            for w in line[2:].replace("\u3001", ",").split(","):
                if w.strip() and (len(WAYS) < 3 or nth % 2 == 0):
                    key = (text, w.strip())
                    if key not in known:
                        known[key] = judge(text, w.strip())
                        with kept.open("a", encoding="utf-8") as f:
                            f.write(json.dumps([key, known[key]], ensure_ascii=False) + "\n")
                    score, took, pieces = known[key]
                    cases.append(dict(lang=lang, gap=gap, apart=nth % 2 == 0, sort=line[0], word=w.strip(), score=score, took=took, pieces=pieces))
print(len(cases), "answers")

for only in (True, False)[: 1 if len(WAYS) > 2 else 2]:
    print("\n" + ("the half kept apart" if only else "all answers"))
    print("| way | " + " | ".join(LANGS + ("all",)) + " | ms, middle | ms, slowest 5% |\n|---|" + "---|" * 8)
    for i, way in enumerate(WAYS):
        cells = []
        for lang in LANGS + (None,):
            won = n = 0
            some = [c for c in cases if lang in (None, c["lang"]) and (c["apart"] or not only)]
            for a in some:
                for b in some:
                    if a["sort"] in "=+" and b["sort"] not in "=+" and a["gap"] == b["gap"]:
                        n += 1
                        won += 1 if a["score"][i] > b["score"][i] else 0.5 if a["score"][i] == b["score"][i] else 0
            cells.append("%.0f%% of %d" % (100 * won / n, n))
        ms = sorted(1000 * c["took"][i] for c in cases)
        print("| %s | %s | %.0f | %.0f |" % (way, " | ".join(cells), ms[len(ms) // 2], ms[int(len(ms) * 0.95)]))
