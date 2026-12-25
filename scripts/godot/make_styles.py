#!/usr/bin/env python3
"""The castle's fifteen building styles (FWI-325, milestone 3): one table every part of the build reads.

Wrenhaven grew over a thousand years, one addition at a time, each made in the magic of its day. A room names a style
and the style kit (godot/CircleRoom/scripts/style.gd) gives it the style's shape dressing, wall/floor/trim materials,
light colour and behaviour, sound bed and echo, footsteps and its one play change. Other generators import this module
(`import make_styles as S`; S.STYLES[slug], S.style_of(room_id)) so nobody keeps a second copy of the numbers.

Writes godot/CircleRoom/data/styles.json (rooms[id] is the room's style; castle.json is left alone, since three
generators already write it). Re-run after editing:

    python3 scripts/godot/make_styles.py

The style cards (what each style is for, in words) are in docs/styles.md, written from the same tables below.
Era index 0-14 matches the blueprint editor's "Built in era" field (layout/main rooms[id].era); an era Forest set there
wins over ROOMS below (pass --layout=<file> holding the editor's saved JSON)."""
import json, pathlib, sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
GAME = ROOT / "godot/CircleRoom"
OUT = GAME / "data/styles.json"
CASTLE = GAME / "data/castle.json"
DOC = ROOT / "docs/styles.md"


def hexc(h):
    h = h.lstrip("#")
    return [round(int(h[i:i + 2], 16) / 255.0, 4) for i in (0, 2, 4)]


# Field guide (all colours are "#rrggbb" here and [r,g,b] 0-1 in the json):
#   arch    shape: trilithon|cave|round|lancet|pointed|tudor|timber|segmental|moongate|ellipse|patch|floating
#           spring: fraction of the opening height where the curve starts; reveal: depth of the opening, metres
#   frame   arch/window frame colour and roughness; rail: gallery rail type; muntin: window bar pattern
#   accent  emissive colour of the style's glow (runes, seams, crystals...), or None
#   wall/floor/ceil/trim  stylised materials: base colour, roughness, metallic, and a procedural "grain" the kit's
#           shader paints (none|stone|blocks|rock|leaf|ashlar|plaster|planks|boards|tile|grate|quilt|patch|raw)
#   light   tint (multiplies the room's lights), ambient (sky/ambient colour), energy (x room light energy),
#           and "does": the light behaviour the kit runs (see style.gd)
#   sound   bed: ambience loop kind; reverb: room_size/damping/wet for the room's reverb bus; rain: x rain volume;
#           steps: footstep set; step_vol: dB added to footsteps
#   play    walk: x walk speed; gravity: x gravity; eye: metres added to eye height; plus the style's own rule "does"
#   dress   the kit pieces the style adds to the room's shell (shape and ceiling)
STYLES = {
    "standing-stones": dict(
        era=0, name="Singing standing stones",
        arch=dict(shape="trilithon", spring=1.0, reveal=0.6), frame=dict(rgb="#7d8577", rough=0.95),
        rail="stone", muntin="none", accent="#9fd8c0",
        wall=dict(rgb="#6f766c", rough=0.95, grain="stone"), floor=dict(rgb="#6b6252", rough=0.98, grain="flags"),
        ceil=dict(rgb="#5e645b", rough=0.95, grain="stone"), trim=dict(rgb="#7d8577", rough=0.95, grain="stone"),
        light=dict(tint="#dfe9ef", ambient="#8a9aa0", energy=0.9, does="rune_near"),
        sound=dict(bed="stones", reverb=dict(room_size=0.55, damping=0.6, wet=0.22), rain=0.9, steps="earth", step_vol=-4.0),
        play=dict(walk=1.0, gravity=1.0, eye=0.0, does="stones_sing"),
        dress=["monoliths", "lintels", "corbel_dome"]),
    "crystal-cave": dict(
        era=1, name="Glowing crystal cave",
        arch=dict(shape="cave", spring=0.5, reveal=0.8), frame=dict(rgb="#3a3d48", rough=0.9),
        rail="rock", muntin="none", accent="#7fd6e0",
        wall=dict(rgb="#3b3d46", rough=0.55, grain="rock"), floor=dict(rgb="#8d8270", rough=0.9, grain="pebble"),
        ceil=dict(rgb="#2f313a", rough=0.6, grain="rock"), trim=dict(rgb="#3a3d48", rough=0.7, grain="rock"),
        light=dict(tint="#bfe8f0", ambient="#3a5a70", energy=0.7, does="follow_glow"),
        sound=dict(bed="drips", reverb=dict(room_size=0.9, damping=0.25, wet=0.38), rain=0.35, steps="wet_stone", step_vol=-1.0),
        play=dict(walk=0.9, gravity=1.0, eye=0.0, does="crystals_light"),
        dress=["crystal_clusters", "rough_walls", "pools"]),
    "moss-keep": dict(
        era=2, name="Moss-grown wizard keep",
        arch=dict(shape="round", spring=0.62, reveal=0.9), frame=dict(rgb="#5f6e4a", rough=0.92),
        rail="stone", muntin="lattice", accent=None,
        wall=dict(rgb="#8a8270", rough=0.9, grain="ashlar"), floor=dict(rgb="#6e6658", rough=0.95, grain="flags"),
        ceil=dict(rgb="#5c4a36", rough=0.85, grain="beams"), trim=dict(rgb="#5f6e4a", rough=0.95, grain="moss"),
        light=dict(tint="#ffe2b8", ambient="#6a6050", energy=1.0, does="shafts"),
        sound=dict(bed="keep", reverb=dict(room_size=0.45, damping=0.7, wet=0.16), rain=0.45, steps="flag", step_vol=0.0),
        play=dict(walk=1.0, gravity=1.0, eye=0.0, does="window_seats"),
        dress=["deep_reveals", "barrel_ribs", "moss_joints"]),
    "vine-wall": dict(
        era=3, name="Living-vine curtain wall",
        arch=dict(shape="round", spring=0.6, reveal=0.3), frame=dict(rgb="#4f7a3a", rough=0.9),
        rail="vine", muntin="branch", accent="#cfe88a",
        wall=dict(rgb="#56703e", rough=0.85, grain="leaf"), floor=dict(rgb="#4d5a32", rough=0.95, grain="moss"),
        ceil=dict(rgb="#3f5a2e", rough=0.85, grain="leaf"), trim=dict(rgb="#6b6252", rough=0.95, grain="stone"),
        light=dict(tint="#e4f2c8", ambient="#5a7048", energy=1.0, does="dapple"),
        sound=dict(bed="leaves", reverb=dict(room_size=0.25, damping=0.8, wet=0.08), rain=0.8, steps="moss", step_vol=-6.0),
        play=dict(walk=1.0, gravity=1.0, eye=0.0, does="vines_part"),
        dress=["vine_curtains", "leaf_canopy", "stone_footings"]),
    "star-glass": dict(
        era=4, name="Star-glass round towers",
        arch=dict(shape="lancet", spring=0.7, reveal=0.35), frame=dict(rgb="#2a3f7a", rough=0.4),
        rail="iron_star", muntin="lancet", accent="#ffd27a",
        wall=dict(rgb="#d9d3c4", rough=0.6, grain="limestone"), floor=dict(rgb="#c9c2b2", rough=0.35, grain="starmap"),
        ceil=dict(rgb="#1c2a55", rough=0.5, grain="stars"), trim=dict(rgb="#2a3f7a", rough=0.4, grain="none"),
        light=dict(tint="#d6e0ff", ambient="#40507a", energy=1.0, does="star_windows"),
        sound=dict(bed="glass_wind", reverb=dict(room_size=0.6, damping=0.3, wet=0.2), rain=0.9, steps="stone_hard", step_vol=-1.0),
        play=dict(walk=1.0, gravity=1.0, eye=0.0, does="night_through_glass"),
        dress=["cone_ceiling", "lancets", "star_floor"]),
    "whisper-cloister": dict(
        era=5, name="Whispering cloister",
        arch=dict(shape="pointed", spring=0.6, reveal=0.5), frame=dict(rgb="#d8c9a6", rough=0.85),
        rail="balustrade", muntin="tracery", accent=None,
        wall=dict(rgb="#d8c9a6", rough=0.85, grain="sandstone"), floor=dict(rgb="#cbbd9c", rough=0.7, grain="checker"),
        ceil=dict(rgb="#cdbf9e", rough=0.85, grain="sandstone"), trim=dict(rgb="#bba984", rough=0.85, grain="none"),
        light=dict(tint="#fff0d6", ambient="#9a8a70", energy=1.0, does="arcade_stripes"),
        sound=dict(bed="whispers", reverb=dict(room_size=0.8, damping=0.35, wet=0.3), rain=0.8, steps="soft_stone", step_vol=-7.0),
        play=dict(walk=0.92, gravity=1.0, eye=0.0, does="overhear"),
        dress=["arcade", "rib_vault"]),
    "candle-hall": dict(
        era=6, name="Floating-candle great hall",
        arch=dict(shape="tudor", spring=0.75, reveal=0.45), frame=dict(rgb="#4a2e1c", rough=0.6),
        rail="oak", muntin="square", accent="#ffb45a",
        wall=dict(rgb="#4a2e1c", rough=0.55, grain="panel"), floor=dict(rgb="#7a7062", rough=0.6, grain="flags"),
        ceil=dict(rgb="#2a1c12", rough=0.8, grain="beams"), trim=dict(rgb="#3a2416", rough=0.5, grain="none"),
        light=dict(tint="#ffd29a", ambient="#4a3a2a", energy=1.0, does="candles_gather"),
        sound=dict(bed="hall", reverb=dict(room_size=0.85, damping=0.45, wet=0.26), rain=0.6, steps="flag", step_vol=0.0),
        play=dict(walk=1.0, gravity=1.0, eye=0.0, does="candles_follow"),
        dress=["hammerbeams", "floating_candles", "panelling"]),
    "rune-library": dict(
        era=7, name="Rune-carved library",
        arch=dict(shape="pointed", spring=0.62, reveal=0.55), frame=dict(rgb="#3b2a1e", rough=0.55),
        rail="carved", muntin="diamond", accent="#ffb35a",
        wall=dict(rgb="#3b2a1e", rough=0.6, grain="carved"), floor=dict(rgb="#2f4a3a", rough=0.95, grain="carpet"),
        ceil=dict(rgb="#33251a", rough=0.6, grain="coffer"), trim=dict(rgb="#4a3424", rough=0.5, grain="none"),
        light=dict(tint="#ffe0b0", ambient="#3a3020", energy=0.95, does="rune_trail"),
        sound=dict(bed="hush", reverb=dict(room_size=0.2, damping=0.9, wet=0.06), rain=0.5, steps="carpet", step_vol=-9.0),
        play=dict(walk=1.0, gravity=1.0, eye=0.0, does="runes_guide"),
        dress=["rune_bands", "coffers"]),
    "crooked-timber": dict(
        era=8, name="Crooked timber, tea-stained",
        arch=dict(shape="timber", spring=1.0, reveal=0.2, lean=3.0), frame=dict(rgb="#5a3b22", rough=0.75),
        rail="timber", muntin="crooked", accent=None,
        wall=dict(rgb="#e2d2b0", rough=0.9, grain="plaster"), floor=dict(rgb="#6b4a2e", rough=0.75, grain="boards"),
        ceil=dict(rgb="#d8c6a2", rough=0.9, grain="plaster"), trim=dict(rgb="#5a3b22", rough=0.75, grain="timber"),
        light=dict(tint="#ffcf96", ambient="#6a5038", energy=1.0, does="warm_low"),
        sound=dict(bed="kettle", reverb=dict(room_size=0.2, damping=0.75, wet=0.08), rain=0.85, steps="creak", step_vol=1.0),
        play=dict(walk=0.95, gravity=1.0, eye=0.0, does="duck_and_creak"),
        dress=["crooked_beams", "braces", "low_beams"]),
    "greenhouse-glass": dict(
        era=9, name="Enchanted greenhouse glass",
        arch=dict(shape="round", spring=0.7, reveal=0.1), frame=dict(rgb="#3f5f48", rough=0.45),
        rail="iron", muntin="greenhouse", accent="#b6f0a0",
        wall=dict(rgb="#cfe3d6", rough=0.1, grain="glass"), floor=dict(rgb="#b0683e", rough=0.8, grain="tile"),
        ceil=dict(rgb="#d8eee0", rough=0.1, grain="glass"), trim=dict(rgb="#3f5f48", rough=0.45, grain="none"),
        light=dict(tint="#f4ffe8", ambient="#9ab88a", energy=1.15, does="humid_haze"),
        sound=dict(bed="greenhouse", reverb=dict(room_size=0.5, damping=0.3, wet=0.14), rain=1.6, steps="tile", step_vol=-1.0),
        play=dict(walk=1.0, gravity=1.0, eye=0.0, does="blooms"),
        dress=["iron_ribs", "glass_vault"]),
    "clockwork": dict(
        era=10, name="Clockwork bell works",
        arch=dict(shape="segmental", spring=0.8, reveal=0.3), frame=dict(rgb="#b08a38", rough=0.35, metal=0.6),
        rail="iron_grate", muntin="gear", accent="#ffc870",
        wall=dict(rgb="#5a4a3a", rough=0.7, grain="brick"), floor=dict(rgb="#2a2a2c", rough=0.5, grain="grate", metal=0.4),
        ceil=dict(rgb="#3a3028", rough=0.7, grain="beams"), trim=dict(rgb="#b08a38", rough=0.35, metal=0.6, grain="none"),
        light=dict(tint="#ffd9a0", ambient="#4a4030", energy=1.0, does="gear_shadows"),
        sound=dict(bed="ticking", reverb=dict(room_size=0.6, damping=0.4, wet=0.2), rain=0.7, steps="grate", step_vol=0.0),
        play=dict(walk=1.0, gravity=1.0, eye=0.0, does="hour_works"),
        dress=["gear_trains", "grating", "bell_frame"]),
    "moon-silver": dict(
        era=11, name="Moon-silver observatory",
        arch=dict(shape="moongate", spring=0.5, reveal=0.4), frame=dict(rgb="#c8d0dc", rough=0.3, metal=0.5),
        rail="silver", muntin="radial", accent="#dfe8ff",
        wall=dict(rgb="#24304e", rough=0.7, grain="plaster"), floor=dict(rgb="#1a1f2e", rough=0.15, grain="polished"),
        ceil=dict(rgb="#1c2540", rough=0.7, grain="dome"), trim=dict(rgb="#c8d0dc", rough=0.3, metal=0.5, grain="none"),
        light=dict(tint="#d0dcff", ambient="#3a4a70", energy=0.85, does="moon_phase"),
        sound=dict(bed="shimmer", reverb=dict(room_size=0.7, damping=0.2, wet=0.22), rain=0.7, steps="stone_hard", step_vol=-3.0),
        play=dict(walk=1.0, gravity=1.0, eye=0.0, does="moon_writing"),
        dress=["dome_ribs", "silver_inlay", "dome_slit"]),
    "cloud-soft": dict(
        era=12, name="Cloud-soft attic nooks",
        arch=dict(shape="ellipse", spring=0.7, reveal=0.25), frame=dict(rgb="#e8e2d6", rough=0.9),
        rail="padded", muntin="round", accent=None,
        wall=dict(rgb="#efe8dc", rough=0.95, grain="plaster"), floor=dict(rgb="#e6ddd0", rough=1.0, grain="quilt"),
        ceil=dict(rgb="#f2ece2", rough=0.95, grain="plaster"), trim=dict(rgb="#c8b89a", rough=0.8, grain="timber"),
        light=dict(tint="#fff6ea", ambient="#b8b0a4", energy=1.05, does="soft_even"),
        sound=dict(bed="eaves", reverb=dict(room_size=0.1, damping=0.95, wet=0.03), rain=1.3, steps="none", step_vol=-60.0),
        play=dict(walk=0.9, gravity=1.0, eye=-0.04, does="sit_anywhere"),
        dress=["eaves", "cushions", "round_dormers"]),
    "patchwork": dict(
        era=13, name="Patchwork spell-mended",
        arch=dict(shape="patch", spring=0.62, reveal=0.4), frame=dict(rgb="#7a6a58", rough=0.8),
        rail="mixed", muntin="mixed", accent="#ffcc55",
        wall=dict(rgb="#9a8a74", rough=0.85, grain="patch"), floor=dict(rgb="#7a6248", rough=0.85, grain="patch"),
        ceil=dict(rgb="#8a7a66", rough=0.85, grain="patch"), trim=dict(rgb="#e0b050", rough=0.4, grain="none"),
        light=dict(tint="#ffe6c0", ambient="#6a5a48", energy=1.0, does="seams_glow"),
        sound=dict(bed="crackle", reverb=dict(room_size=0.4, damping=0.55, wet=0.14), rain=0.9, steps="mixed", step_vol=0.0),
        play=dict(walk=1.0, gravity=1.0, eye=0.0, does="mend_seams"),
        dress=["patches", "gold_seams"]),
    "wild-magic": dict(
        era=14, name="Fresh wild magic",
        arch=dict(shape="floating", spring=0.6, reveal=0.4), frame=dict(rgb="#d8d0e8", rough=0.5),
        rail="floating", muntin="none", accent="#c890ff",
        wall=dict(rgb="#e4dcd0", rough=0.6, grain="raw"), floor=dict(rgb="#d0c8bc", rough=0.6, grain="raw"),
        ceil=dict(rgb="#e8e0d4", rough=0.6, grain="raw"), trim=dict(rgb="#c890ff", rough=0.3, grain="none"),
        light=dict(tint="#f0e8ff", ambient="#7a6a9a", energy=1.05, does="hue_drift"),
        sound=dict(bed="wild", reverb=dict(room_size=0.65, damping=0.3, wet=0.24), rain=0.9, steps="chime", step_vol=-5.0),
        play=dict(walk=1.05, gravity=0.55, eye=0.0, does="float_steps"),
        dress=["floating_blocks", "sparks", "open_patches"]),
}
ORDER = sorted(STYLES, key=lambda s: STYLES[s]["era"])

# Every room's style and the one-line reason (shown in the blueprint editor and docs/styles.md).
ROOMS = {
    "tower-door": ("standing-stones", "The great stair grew up out of the castle's founding stone ring."),
    "catacomb": ("standing-stones", "The deepest, oldest chamber: the founders were laid to rest inside the stones."),
    "pillar-hall": ("standing-stones", "A forest of stone pillars that still hum: the stone ring roofed over."),
    "founders-court": ("standing-stones", "Where the founders' own stones still stand in the open."),
    "cliff-garden": ("standing-stones", "Old stones on the cliff edge, older than the walls behind them."),
    "bath": ("crystal-cave", "The Lantern Bath sits in a warm grotto where crystals light the pools."),
    "tide-cistern": ("crystal-cave", "A sea cave cistern; crystals grow just under the waterline."),
    "drip-passage": ("crystal-cave", "A wet tunnel through the rock, lit only by what grows there."),
    "boathouse": ("crystal-cave", "Built into a sea cave so boats could come in under the cliff."),
    "lamp-alcove": ("crystal-cave", "The alcove's 'lamp' is a crystal the size of a fist, still growing."),
    "entrance-hall": ("moss-keep", "The first keep; every other room was built onto it."),
    "west-corridor": ("moss-keep", "The keep's old west wall walk, roofed over long ago."),
    "undercroft": ("moss-keep", "The vaulted cellar under the keep, with walls you could sit inside."),
    "wine-cellar": ("moss-keep", "Barrel vaults of the old keep, cool and hushed."),
    "garden": ("vine-wall", "The living wall gave up being a wall here and became a garden."),
    "tree-court": ("vine-wall", "A court walled by woven living vine around its great tree."),
    "orchard-court": ("vine-wall", "Espaliered fruit trained into the vine wall itself."),
    "apiary-court": ("vine-wall", "Bees live in the woven wall; the flowers turn to the sun and to you."),
    "elenwes-room": ("vine-wall", "An elf's room: she asked the vines to grow her walls."),
    "circle": ("star-glass", "Your round tower room; star-glass above the bed shows the night sky at any hour."),
    "gull-turret": ("star-glass", "A slim round turret with tall glass, the sea on every side."),
    "charms": ("star-glass", "Divination is read in the stars, so the classroom was built of star-glass."),
    "cartographers-room": ("star-glass", "Charts of coast and sky, under a star-map floor."),
    "cloister-walk": ("whisper-cloister", "The scholars' walk: the founding academy's own cloister."),
    "fountain-court": ("whisper-cloister", "The cloister's garden court, its fountain murmuring into the vaults."),
    "whispering-passage": ("whisper-cloister", "A passage built to carry whispers, and it still does."),
    "portrait-hall": ("whisper-cloister", "Sleepy portraits mutter; the vaults carry it along the hall."),
    "clerestory-walk": ("whisper-cloister", "A high arcade under the clerestory windows where voices drift up."),
    "dining-hall": ("candle-hall", "The great hall: too tall to light, so the candles learned to float."),
    "lecture-hall": ("candle-hall", "Candles gather over whoever is speaking."),
    "lantern-alcoves": ("candle-hall", "A passage of alcoves where the hall's spare candles drift."),
    "candle-alcove": ("candle-hall", "Where floating candles go to rest."),
    "east-hall": ("candle-hall", "The hall's east wing, panelled in the same dark oak."),
    "trimmers-cell": ("candle-hall", "The lamp-trimmer's cell: the candles come here to be trimmed."),
    "library": ("rune-library", "Every shelf carved with a rune so the building remembers each book."),
    "library-balcony": ("rune-library", "The library's top gallery, runes along every rail."),
    "library-restricted": ("rune-library", "The deepest runes are cut here, and they watch."),
    "deep-stacks": ("rune-library", "The stacks the library grew downward into the rock."),
    "scriptorium": ("rune-library", "Where the runes were first drawn before they were carved."),
    "dungeon-archive": ("rune-library", "Old cells turned to archive shelves, runed to keep the damp out."),
    "copyists-chute": ("rune-library", "The copyists' hidden shortcut between the stacks."),
    "kitchen": ("crooked-timber", "The staff built it themselves from ship's timber; kettles stained it."),
    "study": ("crooked-timber", "A tea-stained timber study, wonky and warm."),
    "cove-hut": ("crooked-timber", "A fisher's hut by the cove, all leaning planks."),
    "crooked-stair": ("crooked-timber", "Its name says it: a stair built by eye, not by rule."),
    "tower-kettle": ("crooked-timber", "The Kettle landing, timber-framed around the stair."),
    "greenhouse": ("greenhouse-glass", "Charmed glass so it is summer all year."),
    "rain-room": ("greenhouse-glass", "A glass roof built just to hear the rain."),
    "herb-garth": ("moss-keep", "A walled garth: old mossy stone holds the day's warmth round the herb beds."),
    "tower-greenhouse": ("greenhouse-glass", "The tower's glass landing, green and warm."),
    "bell-gallery": ("clockwork", "The bell works themselves."),
    "ringers-nook": ("clockwork", "The bell ringers' nook inside the gear works."),
    "hall-of-hours": ("clockwork", "A hall of clocks, all driven from the bell works."),
    "post-room": ("clockwork", "Letters sorted by a clockwork machine that runs on the hour."),
    "headmaster": ("clockwork", "A clockmaker headmaster's office, full of his machines."),
    "observatory": ("moon-silver", "Silvered to hold the moonlight."),
    "moonwell-pavilion": ("moon-silver", "The moonwell's silver rim catches the moon on the roof."),
    "rooftops": ("moon-silver", "Silver leads and slates that shine under the moon."),
    "sea-terrace": ("moon-silver", "A terrace laid for watching the moon on the sea."),
    "attic": ("cloud-soft", "The first attic nook, the softest floor in the castle."),
    "infirmary": ("cloud-soft", "Soft floors and quiet for anyone who needs rest."),
    "common-room": ("cloud-soft", "Cushions everywhere; the rainiest, coziest room."),
    "owl-loft": ("cloud-soft", "A soft loft under the eaves; the owls approve."),
    "potion-lab": ("patchwork", "A century of small explosions, every one mended."),
    "bindery": ("patchwork", "Where books are mended; the room is mended too."),
    "laundry": ("patchwork", "Patched walls, patched sheets, patched everything."),
    "washing-court": ("patchwork", "A court rebuilt after a storm, in whatever was to hand."),
    "tower-coats": ("patchwork", "The Coat landing, patched together like an old coat."),
    "spell-gallery": ("wild-magic", "Practice spells soaked into the walls until the walls started growing."),
    "green-room": ("wild-magic", "A room the castle grew on its own, very recently."),
    "cartographers-closet": ("wild-magic", "A closet that wasn't there last year."),
}

# The great stair's landings, bottom to top (stair thread, FWI-319). Keyed by the stair table's landing names.
LANDINGS = {
    "Round Door": "standing-stones", "Hall": "moss-keep", "Kettle": "crooked-timber", "Greenhouse": "greenhouse-glass",
    "Coats": "patchwork", "Wren": "vine-wall", "Attic": "cloud-soft", "Bell": "clockwork", "Star": "star-glass",
    "Wind": "whisper-cloister", "Cloud": "wild-magic", "Lighthouse": "crystal-cave", "Crown": "moon-silver",
}
FIRST_FIVE = ["star-glass", "clockwork", "moon-silver", "cloud-soft", "crooked-timber"]  # brief step 4: built first


def style_of(room_id, layout=None):
    """The style slug of a room: Forest's era pick in the blueprint editor wins, else ROOMS, else moss-keep."""
    if layout:
        era = (layout.get("rooms", {}).get(room_id) or {}).get("era")
        if era not in (None, ""):
            return ORDER[int(era)]
    return ROOMS.get(room_id, ("moss-keep", ""))[0]


def older(a, b):
    """Of two style slugs, the older one (lower era), which owns the arch between them."""
    return a if STYLES[a]["era"] <= STYLES[b]["era"] else b


def arch_profile(slug, w, h, n=24):
    """The inside line of a style's arch, w wide and h high: [(x, y), ...] from the left foot over the top to the right
    foot (x across the opening from -w/2 to w/2, y up from the floor). The same shapes as style.gd arch_points(), so an
    arch baked into a room's model and one built at run time agree."""
    import math
    a = STYLES[slug]["arch"]
    shape, sh = a["shape"], h * a.get("spring", 0.62)
    rise, hw = h - sh, w / 2.0
    if shape in ("trilithon", "timber"):
        lean = math.tan(math.radians(a.get("lean", 0.0)))
        return [(-hw, 0.0), (-hw + lean * h, h), (hw + lean * h, h), (hw, 0.0)]
    if shape == "moongate":
        r = max(hw, min(h * 0.5, 1.25))      # a moon gate is as wide as it is tall: wider than the door it frames
        cy = r + 0.02
        a0 = math.asin(max(-1.0, min(1.0, (0.14 - cy) / r)))
        return [(math.cos(t) * r, cy + math.sin(t) * r) for t in [(math.pi - a0) + (a0 - (math.pi - a0)) * i / n for i in range(n + 1)]]
    out = [(-hw, 0.0)]
    for i in range(n + 1):
        u = -1.0 + 2.0 * i / n
        if shape in ("lancet", "pointed", "patch"):
            k = 2.2 if shape == "lancet" else 1.0
            if shape == "patch" and u < 0.0:
                y = math.sqrt(max(0.0, 1.0 - u * u))
            else:
                rr = 1.0 + k
                y = math.sqrt(max(0.0, rr * rr - (abs(u) + k) ** 2)) / math.sqrt(rr * rr - k * k)
        elif shape == "tudor":
            y = 0.72 * max(0.0, 1.0 - abs(u) ** 2.6) ** 0.5 + 0.28 * (1.0 - abs(u))
        elif shape == "segmental":
            y = (math.sqrt(max(0.0, 1.0 - u * u * 0.84)) - 0.4) / 0.6
        elif shape == "ellipse":
            y = max(0.0, 1.0 - abs(u) ** 2.8) ** (1.0 / 2.8)
        elif shape == "cave":
            y = math.sqrt(max(0.0, 1.0 - u * u)) * (1.0 + 0.07 * math.sin(u * 9.0 + 1.3) + 0.05 * math.sin(u * 23.0))
        else:
            y = math.sqrt(max(0.0, 1.0 - u * u))
        x = u * hw * ((1.0 + 0.04 * math.sin(u * 13.0 + 0.4)) if shape == "cave" else 1.0)
        out.append((x, sh + y * rise))
    out.append((hw, 0.0))
    return out


def link_style(a, b, layout=None):
    """The style of the arch between rooms a and b: the older room's (the newer was built onto it)."""
    return older(style_of(a, layout), style_of(b, layout))


def _json_style(slug):
    s = json.loads(json.dumps(STYLES[slug]))
    s["slug"] = slug

    def conv(o):
        if isinstance(o, dict):
            return {k: conv(v) for k, v in o.items()}
        if isinstance(o, str) and o.startswith("#") and len(o) == 7:
            return hexc(o)
        return o
    return conv(s)


def main():
    layout = None
    for a in sys.argv[1:]:
        if a.startswith("--layout="):
            raw = json.loads(pathlib.Path(a.split("=", 1)[1]).read_text())
            layout = json.loads(raw["data"]) if isinstance(raw.get("data"), str) else raw
    castle = json.loads(CASTLE.read_text())
    rooms = {rid: style_of(rid, layout) for rid in castle["rooms"]}
    missing = [r for r in castle["rooms"] if r not in ROOMS]
    if missing:
        print("rooms without a style in ROOMS (given moss-keep):", missing)
    links = {}
    for rid, r in castle["rooms"].items():
        for d in r.get("doors", {}).values():
            to = (d.get("to") or "").split("/")[0]
            if to in rooms and rooms[to] != rooms[rid]:
                a, b = sorted([rid, to])
                links[a + "|" + b] = older(rooms[a], rooms[b])
    data = {
        "about": "Generated by scripts/godot/make_styles.py (FWI-325). Do not hand-edit. Colours are linear-ish 0-1 rgb.",
        "order": ORDER,
        "styles": {s: _json_style(s) for s in ORDER},
        "rooms": rooms,
        "why": {rid: ROOMS[rid][1] for rid in rooms if rid in ROOMS},
        "links": links,
        "landings": LANDINGS,
        "first_five": FIRST_FIVE,
    }
    OUT.write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n")
    count = {s: sum(1 for v in rooms.values() if v == s) for s in ORDER}
    print("styles.json:", len(rooms), "rooms,", len(links), "style joins;", count)


if __name__ == "__main__":
    main()
