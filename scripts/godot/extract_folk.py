#!/usr/bin/env python3
"""Pull the bath people's GLBs out of web/shared/folk/*.glb.js (base64 in JS) into godot/CircleRoom/model/folk/.
Usage: python3 scripts/godot/extract_folk.py [wynn maren ...]"""
import base64, re, sys, pathlib
root = pathlib.Path(__file__).resolve().parents[2]
srcs = [root / "web/shared/folk", root / "web/bedroom"]
out = root / "godot/CircleRoom/model/folk"
out.mkdir(parents=True, exist_ok=True)
names = sys.argv[1:] or ["wynn", "maren", "elenwe"]
for n in names:
    for part in ("body", "head"):
        f = next((d / f"{n}-{part}.glb.js" for d in srcs if (d / f"{n}-{part}.glb.js").exists()), srcs[0] / f"{n}-{part}.glb.js")
        if not f.exists():
            print("missing", f); continue
        m = re.search(r'=\s*"([A-Za-z0-9+/=]+)"', f.read_text())
        data = base64.b64decode(m.group(1))
        assert data[:4] == b"glTF"
        (out / f"{n}-{part}.glb").write_bytes(data)
        print(n, part, len(data) // 1024, "KB")
