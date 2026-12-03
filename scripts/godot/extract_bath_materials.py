#!/usr/bin/env python3
"""Writes godot/CircleRoom/model/LanternBath_materials.json: the Lantern Bath's material names, as { "material_<n>": "<name>" }.

The exporter names each material in the model's glTF extras ("curly_teddy_natural"); Godot calls them material_<n> once it
imports the file. An exported game has only the imported scene, not the raw .glb, so scripts/bath_cloth.gd reads this map
instead of the file.
Run: python3 scripts/godot/extract_bath_materials.py [path/to/LanternBath.glb]
"""
import json
import os
import struct
import sys

root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
src = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "godot/CircleRoom/model/LanternBath.glb")
dst = os.path.join(root, "godot/CircleRoom/model/LanternBath_materials.json")

with open(src, "rb") as f:
    f.seek(12)
    size = struct.unpack("<I", f.read(4))[0]
    f.read(4)  # chunk type, "JSON"
    doc = json.loads(f.read(size).decode("utf-8"))

out = {}
for i, m in enumerate(doc.get("materials", [])):
    out["material_%d" % i] = str(m.get("extras", {}).get("name", ""))

with open(dst, "w", encoding="utf-8") as f:
    json.dump(out, f, indent=1)
    f.write("\n")
print("wrote %s (%d materials)" % (dst, len(out)))
