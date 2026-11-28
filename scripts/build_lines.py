import csv, os, collections, sys
sys.path.insert(0, os.path.dirname(__file__))
from lines_common import ROWS, COLUMNS
import lines_p1_basics, lines_p2_comfort, lines_p3_talk, lines_p4_world, lines_p5_unprompted, lines_p6_variety  # noqa: F401

OUT = os.path.join(os.path.dirname(__file__), "..", "data", "lines.csv")
counters = collections.Counter()
with open(OUT, "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=COLUMNS)
    w.writeheader()
    for n, r in enumerate(ROWS):
        key = f"{r['intent'].upper()}_{(r['entity'] or 'ANY').upper()}_{r['part'].upper()}"
        counters[key] += 1
        r["line_id"] = f"{key}_{counters[key]:03d}"
        r["---"] = r["line_id"]
        w.writerow(r)

by_intent = collections.Counter(r["intent"] for r in ROWS)
print(len(ROWS), "lines across", len(by_intent), "intents")
for k, v in sorted(by_intent.items(), key=lambda x: -x[1]):
    print(f"  {k}: {v}")
