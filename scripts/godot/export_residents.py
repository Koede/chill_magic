#!/usr/bin/env python3
"""Write godot/CircleRoom/data/residents.json: who each castle resident is in the Godot port.

Joins data/npcs/<id>.json (name, age, personality, lines) with the placement table below (model file, room,
spot, pose, tone). The Godot loader (scripts/residents.gd) reads only this file, and skips any model that is not
yet in model/folk/, so figures appear as the model worker's files land.

Tones come from the lead's decisions: affectionate for Hesketh, Ambrose and Quist; tsundere for Lindqvist; the rest
reserved. Students and every other resident are 18 or over in data/npcs.

Usage: python scripts/godot/export_residents.py
"""
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
NPCS = ROOT / "data/npcs"
OUT = ROOT / "godot/CircleRoom/data/residents.json"

# Placement. Positions are in the circle room's own metres (model/CircleRoom.json: centre 1.36, 0, 1.2; radius 2.25).
# "room" names where they live. Rooms not built in Godot yet keep a note of the intended room, and the nearest
# built room is used until it exists (see "fallback").
PLACE = {
    "pip":       {"room": "circle", "spot": [0.16, 0.0, 0.3], "yaw": 53.1, "pose": "sit", "tone": "reserved", "ready": True,   # 1.5 m from the centre, clear of the room solids, facing the room; passed the residents check, talk and a room photo
                  "note": "Kitchen range and bed in the castle; in the circle room until the kitchen is built."},
    "bartleby":  {"room": "observatory", "spot": [0.0, 2.6, -1.0], "yaw": 0, "pose": "perch", "tone": "reserved",
                  "note": "Observatory perch; the library rafters are a second perch.", "ready": False,
                  "fallback": ""},
    "fenwright": {"room": "headmaster", "spot": None, "yaw": 0, "pose": "stand", "tone": "reserved",
                  "note": "Headmaster's office is not built in Godot; placed in the circle room's nearest free spot later.",
                  "fallback": "circle"},
    "brandt":    {"room": "potions", "spot": None, "yaw": 0, "pose": "stand", "tone": "reserved",
                  "note": "Potion lab (built on the web; placed in the circle room until the Godot lab exists).",
                  "fallback": "circle"},
    "hesketh":   {"room": "kitchen", "spot": None, "yaw": 0, "pose": "stand", "tone": "affectionate",
                  "note": "Kitchen is not built in Godot yet; the bubble kitchen in the circle room is the nearest.",
                  "fallback": "circle"},
    "ambrose":   {"room": "bell-tower", "spot": None, "yaw": 0, "pose": "stand", "tone": "affectionate",
                  "note": "Bell tower is not built in Godot; placed in the circle room until it is.",
                  "fallback": "circle"},
    "quist":     {"room": "library", "spot": None, "yaw": 0, "pose": "sit", "tone": "affectionate",
                  "note": "Library (wing_library.gd) is built in Godot; a bookbinder's bench there is the intended spot.",
                  "fallback": "circle"},
    "lindqvist": {"room": "laundry", "spot": None, "yaw": 0, "pose": "stand", "tone": "tsundere",
                  "note": "Laundry is not built in Godot yet; placed in the circle room until it is.",
                  "fallback": "circle"},
}
STUDENTS = ["ashworth", "ross", "crane", "moreau", "park", "sandoval"]
for s in STUDENTS:
    PLACE[s] = {"room": "student", "spot": None, "yaw": 0, "pose": "stand", "tone": "reserved",
                "note": "Student; dormitories and classrooms are not built in Godot yet.", "fallback": "circle"}


def main():
    out = {"schema_version": 1, "residents": []}
    for id_, p in PLACE.items():
        src = json.loads((NPCS / f"{id_}.json").read_text(encoding="utf-8"))
        age = src.get("age", "familiar")
        lines = [{"id": l["id"], "situation": l["situation"], "text": l["text"]} for l in src.get("lines", [])]
        out["residents"].append({
            "id": id_,
            "name": src["name"],
            "role": src.get("role", ""),
            "age": age,
            "model": f"res://model/folk/{id_}.glb",
            "room": p["room"],
            "fallback": p.get("fallback", ""),
            "spot": p["spot"],
            "yaw": p["yaw"],
            "pose": p["pose"],
            "tone": p["tone"],
            "ready": p.get("ready", True),   # false holds the figure back from the room until it passes its look check
            "note": p["note"],
            "personality": src.get("personality", ""),
            "lines": lines,
        })
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(out, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"wrote {OUT} with {len(out['residents'])} residents")


if __name__ == "__main__":
    main()
