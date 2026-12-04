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

# Who stands where in the rooms Godot has built (FWI-257 stand-ins; the looks are built by scripts/npc_figure.gd).
# spot is [x, y, z] in the room's own metres; "face" is the [x, z] point they look at; residents.gd moves a spot
# that is not on a walkable cell to the nearest one. A real model/folk/<id>.glb replaces the stand-in.
STAGE = {
    "fenwright": ("library", [-6.0, 0, 4.8], [-8.0, 5.0], "reserved", "Library afternoons, in front of the fire he is half-asleep beside.",
        {"base": "man", "height": 1.86, "girth": 0.86, "clothes": "#8c7a62", "trousers": "#4a4540", "hair": "#e4e4e4", "hairstyle": "wispy", "glasses": 1, "coat_len": 0.55}),
    "park": ("library", [4.6, 0.5, 10.55], [4.6, 5.0], "reserved", "The library window seats, writing on the back of notes.",
        {"base": "woman", "height": 1.62, "girth": 0.92, "hair": "#2a2018", "clothes": "#2c2c34"}),
    "quist": ("library", [2.4, 0, 5.3], [2.9, 7.4], "affectionate", "The bindery in the old wing is not built; the library tables are where she works.",
        {"base": "woman", "height": 1.64, "girth": 1.0, "hair": "#3a2a22", "clothes": "#8a6a4a", "apron": 1}),
    "tolliver": ("entrance-hall", [8.6, 0, 4.6], [7.0, 5.5], "reserved", "Everywhere that needs fixing; the Entrance Hall lantern chain is his today.",
        {"base": "man", "height": 1.9, "girth": 1.14, "clothes": "#4e5560", "trousers": "#3a3328", "hair": "#b4b4b4", "beard": "#b4b4b4", "hat": "#6a2a2a", "apron": "#7a5a35"}),
    "ross": ("entrance-hall", [4.8, 0, 1.4], [4.0, 0.3], "reserved", "Wherever she has been told not to be: by the hidden stair.",
        {"base": "woman", "height": 1.52, "girth": 0.92, "hair": "#6a2a7a", "clothes": "#2a2a3a"}),
    "hesketh": ("dining-hall", [1.2, 0, 5.0], [4.0, 4.5], "affectionate", "The kitchen is behind the serving hatch; she waits at it with the plates.",
        {"base": "woman", "height": 1.56, "girth": 1.22, "hair": "#c8c8c8", "clothes": "#b8433a"}),
    "moreau": ("observatory", [1.6, 0, -1.2], [0.0, 0.0], "reserved", "The Observatory, on clear nights.",
        {"base": "man", "height": 1.88, "girth": 0.82, "clothes": "#3a4a5a", "trousers": "#2a2a30", "hair": "#2a1e18", "glasses": 1, "scarf": "#3a9a4a"}),
    "brandt": ("potion-lab", [-1.0, 0, -0.2], [-0.3, 0.2], "reserved", "Potion Lab, bench six.",
        {"base": "man", "height": 1.84, "girth": 1.16, "clothes": "#7a5a3a", "trousers": "#3a3020", "hair": "#2a1a10", "apron": "#6a4a2a"}),
    "reed": ("greenhouse", [-2.6, 0, -0.9], [-3.3, -1.1], "reserved", "Greenhouse and garden all day.",
        {"base": "man", "height": 1.92, "girth": 0.84, "clothes": "#6a7a52", "trousers": "#4a4030", "hair": "#4a3a28", "hat": "#5a4a30", "hatstyle": "wide"}),
    "osei": ("greenhouse", [2.0, 0, -1.5], [3.0, -1.5], "reserved", "The greenhouse glass, with a tool roll.",
        {"base": "man", "height": 1.8, "girth": 1.0, "clothes": "#a0a8b8", "trousers": "#3a3a40", "hair": "#2a2018", "apron": "#6a4a2a"}),
    "vale": ("garden", [22.5, 0, 9.0], [23.5, 9.0], "reserved", "The herb garden, sitting very still among the thyme (standing for now).",
        {"base": "man", "height": 1.9, "girth": 0.84, "clothes": "#8a8a5a", "trousers": "#5a5a40", "hair": "#6a4a2a", "glasses": 1}),
    "pike": ("entrance-hall", [3.4, 0, 9.4], [7.0, 5.5], "reserved", "Night lamps and the cliff path; in the Entrance Hall he checks the lantern.",
        {"base": "man", "height": 1.84, "girth": 0.8, "clothes": "#5a5e66", "trousers": "#3a3a3e", "hair": "#d0d0d0", "hairstyle": "wispy", "coat_len": 1.0}),
    "thorne": ("entrance-hall", [10.8, 0, 3.0], [7.0, 5.5], "reserved", "The observatory stair, autumn evenings; until then she waits in the Entrance Hall by the oak stair.",
        {"base": "woman", "height": 1.55, "girth": 1.05, "hair": "#d4d8e0", "clothes": "#3a5a8a"}),
    "ashworth": ("greenhouse", [0.3, 0, 1.6], [0.0, 0.0], "reserved", "The herbology benches and the terrarium with the glowing fern.",
        {"base": "man", "height": 1.76, "girth": 0.96, "clothes": "#6a7a4a", "trousers": "#4a4a50", "hair": "#b89a68"}),
    "sandoval": ("library", [-3.2, 0, 9.0], [-3.6, 9.3], "reserved", "Charms, and the library's globe and chart table between lessons.",
        {"base": "woman", "height": 1.6, "girth": 0.98, "hair": "#2a1e1a", "clothes": "#7a5a6a"}),
    "crane": ("library", [-4.6, 0.5, 10.55], [-4.6, 5.0], "reserved", "The gallery corridor with her diary; the library door to Elenwë's is close.",
        {"base": "woman", "height": 1.58, "girth": 0.92, "hair": "#d8d0b0", "clothes": "#4a7a52"}),
    "ambrose": ("library", [-1.8, 0, 0.6], [-2.4, -0.6], "affectionate", "The bell tower is not built; she checks the library clock instead.",
        {"base": "woman", "height": 1.64, "girth": 1.0, "hair": "#b8743a", "clothes": "#7a6a3a"}),
}
# Strolls: how far from home each one wanders, in metres, after standing a while (npc_idle.gd; routes from residents.gd).
SEATED = ["park", "crane"]          # sit on the library window seats (the y of the spot is the seat top)
PATROL = {"pike": 2.0, "thorne": 1.2, "ashworth": 1.5, "sandoval": 1.2, "crane": 1.5, "ambrose": 1.2, "tolliver": 3.0, "ross": 3.5, "hesketh": 2.5, "moreau": 2.0, "reed": 2.5, "fenwright": 2.0, "brandt": 1.2, "osei": 2.0, "park": 1.0, "quist": 1.2, "vale": 1.5}
for id_, (room, spot, face, tone, note, look) in STAGE.items():
    PLACE[id_] = {"room": room, "spot": spot, "face": face, "yaw": 0, "pose": "sit" if id_ in SEATED else "stand", "tone": tone, "note": note, "fallback": "", "look": look, "patrol": PATROL.get(id_)}

# Rainy days (castle-wide weather: godot/CircleRoom/scripts/rainy_day.gd). When it rains people come indoors: the library
# fills, the dining hall gets its tea table, the Entrance Hall keeps only the one who minds the drips, the garden empties
# and the observatory is shut. Each entry replaces that person's room, spot, facing and stroll while the rain lasts, and
# "line" is the first thing they say about it. Nobody shares a spot with anybody (the Entrance Hall must not crowd).
# Lines name no room other than the one they are said in (residents.gd drops a line that does).
RAIN = {
    "moreau": ("library", [5.6, 0, 7.0], [7.9, 7.0], "stand", 0.8,
        "The dome is shut when it rains, so I have brought my charts down to these shelves. Mind the damp pages."),
    "thorne": ("library", [-4.7, 0, 5.5], [-8.0, 4.8], "stand", 0.8,
        "A cold hall is no place for old knees on a day like this. The fire here suits me better."),
    "ross": ("library", [0.2, 0, 9.8], [0.2, 11.0], "stand", 1.0,
        "I like to watch the rain on the long windows. Nobody has told me not to, yet."),
    "pike": ("dining-hall", [6.0, 0, 5.9], [6.0, 4.4], "stand", 1.0,
        "No lamps to trim until dusk. Mother Hesketh keeps the pot going on days like this, and I keep her company."),
    "osei": ("dining-hall", [10.0, 0, 0.8], [10.0, 2.3], "stand", 1.0,
        "The glass house is too loud in a downpour. I am drying my tool roll by the long table."),
    "vale": ("greenhouse", [-1.2, 0, 2.0], [0.0, 0.0], "stand", 1.0,
        "The garden is all mist and puddles today. The herbs can manage without me, but I miss them."),
}
# They also have something to say when they stay put in the rain.
RAIN_STAY = {
    "tolliver": "Somebody has to mind the drip by the front doors. I have put a bucket under it, and I talk to the bucket.",
}


def rain_for(id_):
    """What changes for this person on a rainy day: null, or the replaced placement (room, spot, face, pose, wander) and the line."""
    if id_ in RAIN:
        room, spot, face, pose, wander, line = RAIN[id_]
        return {"room": room, "spot": spot, "face": face, "pose": pose, "wander": wander, "line": line}
    if id_ in RAIN_STAY:
        return {"line": RAIN_STAY[id_]}
    return None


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
            "face": p.get("face"),
            "look": p.get("look"),
            "wander": p.get("patrol"),
            "rain": rain_for(id_),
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
