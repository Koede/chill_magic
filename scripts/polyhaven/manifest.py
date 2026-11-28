"""Rewrite assets/textures/MANIFEST_polyhaven.md from picks.json, with authors from the mirror READMEs."""
import json, os, re, urllib.request
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
d = json.load(open(os.path.join(HERE, "picks.json")))
auth = {}
for repo in sorted({t[0] for t in d["textures"]}):
    txt = urllib.request.urlopen(f"https://raw.githubusercontent.com/zuujis-cc0/{repo}/main/README.md").read().decode()
    for folder, by in re.findall(r'<b><a href="([^"]+)">[^<]*</a></b><br><sub>by ([^<]+?) ·', txt):
        auth[folder] = by.strip()
RECOL = {"floral_jacquard": "rose_damask", "velour_velvet": "moss_velvet", "clay_plaster": "limewash_plaster"}
rows = []
for repo, a, room, why in d["textures"]:
    acg = repo.startswith("ambientcg")
    src = f"[ambientcg.com/view?id={a}](https://ambientcg.com/view?id={a})" if acg else f"[polyhaven.com/a/{a}](https://polyhaven.com/a/{a})"
    extra = f" Recoloured copy: `{RECOL[a]}/`." if a in RECOL else ""
    rows.append(f"| `{a.lower()}/` | {room} | {why}.{extra} | {auth.get(a, 'ambientCG (Lennart Demes)' if acg else 'Poly Haven')} | {src} |")
open(os.path.join(ROOT, "assets/textures/MANIFEST_polyhaven.md"), "w").write("""# Found photo textures for the hero rooms

Scanned PBR materials from [Poly Haven](https://polyhaven.com) and two papers from [ambientCG](https://ambientcg.com), all **CC0**. Fetched through the zuujis-cc0 GitHub mirror and checksum-verified by `scripts/polyhaven/fetch.py`.
Every folder is a full PBR set for reflections: `albedo.jpg`, `normal.jpg` (OpenGL, green up), `rough.jpg` (white = rough, drives how sharp reflections are), and `ao.jpg` (the papers have none). None of these is metal, so metalness is 0. Use `ao.jpg` with three.js `aoMap` and a `uv1` attribute. 1024 px, tiling.

`rose_damask/`, `moss_velvet/` and `limewash_plaster/` are recoloured from `floral_jacquard/`, `velour_velvet/` and `clay_plaster/` by `scripts/polyhaven/recolour.py` to match the design bible.

| Folder | Room | Use | Author | Source |
| --- | --- | --- | --- | --- |
""" + "\n".join(rows) + "\n")
print(len(rows), "rows")
