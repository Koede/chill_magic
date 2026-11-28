#!/usr/bin/env python3
"""Checks the companion packs: valid JSON, known placeholders, banned words,
guilt phrases, exact and near repeats, and voice rules. Run from anywhere:
  python3 web/shared/companions/tools/check.py
Exit code 1 if anything is an error; warnings do not fail."""
import json, os, re, sys, difflib, itertools
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
FILES = ["elenwe", "juniper", "duo", "memory"]
PH = {"{you}", "{pet}", "{other}", "{said}", "{t}"}
BANNED = r"\b(sex|sexy|sexual|naked|nude|undress|strip|erotic|horny|aroused|orgasm|breast|breasts|bust|nipple|thigh|thighs|groin|lingerie|moan|moaning|jiggle|bare skin|bedroom eyes)\b"
GUILT = ["i missed you so much", "why were you gone", "you never visit", "you left me", "don't leave", "dont leave", "you neglected", "i was so lonely without", "don't go", "dont go", "you promised you'd stay"]
BAD_NAME = ["meleth"]
errs, warns = [], []

def walk(o, path=""):
    if isinstance(o, str):
        yield path, o
    elif isinstance(o, dict):
        for k, v in o.items():
            yield from walk(v, f"{path}/{k}")
    elif isinstance(o, list):
        for i, v in enumerate(o):
            yield from walk(v, f"{path}[{i}]")

data = {}
for f in FILES:
    p = os.path.join(D, f + ".json")
    try:
        data[f] = json.load(open(p, encoding="utf-8"))
    except Exception as e:
        errs.append(f"{f}.json: invalid JSON: {e}")
if errs:
    print("\n".join(errs)); sys.exit(1)

# text pass
skip_keys = {"about", "note", "notes", "summary", "does", "avoids", "lineFormat", "placeholders", "format", "exchange", "when", "pace", "how", "dedupe", "whoAcks", "noGuess", "private", "rule", "avoid", "limits", "capNote", "both", "heightening", "source", "key", "fields", "Fact", "bothNeverDo", "contrast", "kindsMix", "order", "timeOfDay", "away", "which", "who", "expire", "answers", "answerMap", "afterAnswer", "tone", "outsideNudge", "lateNudge", "prefer", "playerName", "asking", "gotName", "skippedName", "voices", "scenes", "menu", "levels", "pointsToNext", "earn", "dailyCap", "neverLose", "noRepeatMinutes", "schema", "id", "name", "fullName", "kind", "action", "target", "keywords", "ttlDays", "callbackAfterHours", "minHearts", "text", "list_"}
texts = []  # (file, path, text)
for f, d in data.items():
    for path, t in walk(d):
        parts = path.split("/")
        if any(p.split("[")[0] in ("about","note","summary","does","avoids","lineFormat","placeholders","format","fields","Fact","voices","bothNeverDo","contrast","avoid","limits","capNote","source","how","dedupe","whoAcks","noGuess","private","when","which","who","expire","afterAnswer","tone","order","timeOfDay","away","key","rule","playerName","outsideNudge","lateNudge","both","heightening","kindsMix","menu","answers","pointsToNext","earn","pace","exchange","placeholders","id","action","kind","target","keywords") for p in parts):
            # still scan these for banned words
            if re.search(BANNED, t, re.I) and "avoids" not in path and "bothNeverDo" not in path and "limits" not in path:
                errs.append(f"{f}{path}: banned word in doc text: {t[:60]}")
            continue
        texts.append((f, path, t))

for f, path, t in texts:
    for ph in re.findall(r"\{[a-z]+\}", t):
        if ph not in PH:
            errs.append(f"{f}{path}: unknown placeholder {ph}")
    if re.search(BANNED, t, re.I):
        errs.append(f"{f}{path}: banned word: {t[:80]}")
    low = t.lower()
    for g in GUILT:
        if g in low:
            errs.append(f"{f}{path}: guilt phrase '{g}'")
    for n in BAD_NAME:
        if n in low:
            errs.append(f"{f}{path}: old pet name '{n}'")
    if len(t) > 400:
        warns.append(f"{f}{path}: long line ({len(t)} chars)")
    if t != t.strip() or "  " in t:
        warns.append(f"{f}{path}: stray spaces")

# voice rules
def speaker_of(f, path):
    if f == "elenwe": return "elenwe"
    if f == "juniper": return "juniper"
    m = re.search(r"/(elenwe|juniper)(/|$)", path)
    return m.group(1) if m else None
for f, path, t in texts:
    sp = speaker_of(f, path)
    if sp == "elenwe" and t.count("!") > 1 and "/stories" not in path:
        warns.append(f"{f}{path}: Elenwë line has {t.count('!')} exclamation marks: {t[:70]}")
    if sp == "juniper" and len(t) > 240 and "/stories" not in path:
        warns.append(f"{f}{path}: Juniper line is long ({len(t)}): {t[:60]}")

# duo beats: speaker and shape
for ex in data["duo"]["banter"]:
    for b in ex["beats"]:
        if b[0] not in ("elenwe", "juniper"):
            errs.append(f"duo banter {ex['id']}: bad speaker {b[0]}")
    if len({b[0] for b in ex["beats"]}) < 2:
        errs.append(f"duo banter {ex['id']}: only one speaker")
ids = [e["id"] for e in data["duo"]["banter"]]
if len(ids) != len(set(ids)): errs.append("duo banter: duplicate ids")
dids = [e["id"] for e in data["duo"]["dares"]["list"]]
if len(dids) != len(set(dids)): errs.append("duo dares: duplicate ids")

# repeats
seen = {}
for f, path, t in texts:
    k = re.sub(r"\W+", " ", t.lower()).strip()
    if len(k) < 25: continue
    if k in seen and seen[k][0] != (f, path):
        errs.append(f"exact repeat: {f}{path} == {seen[k][1]}{seen[k][2]}: {t[:60]}")
    seen.setdefault(k, ((f, path), f, path))
lst = [(f, p, re.sub(r"\W+", " ", t.lower()).strip()) for f, p, t in texts if len(t) > 50]
for (f1, p1, a), (f2, p2, b) in itertools.combinations(lst, 2):
    if abs(len(a) - len(b)) > 25: continue
    if difflib.SequenceMatcher(None, a, b).quick_ratio() > 0.95 and difflib.SequenceMatcher(None, a, b).ratio() > 0.9:
        warns.append(f"near repeat: {f1}{p1} ~ {f2}{p2}: {a[:50]}")

# counts
print({f: sum(1 for ff, _, _ in texts if ff == f) for f in FILES})
print("dares:", len(dids), {k: sum(1 for d in data["duo"]["dares"]["list"] if d["kind"] == k) for k in ("sweet", "silly", "cozy")})
print("banter exchanges:", len(ids))
for w in warns: print("WARN ", w)
for e in errs: print("ERROR", e)
print(f"{len(errs)} errors, {len(warns)} warnings")
sys.exit(1 if errs else 0)
