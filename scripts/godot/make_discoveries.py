"""Builds godot/CircleRoom/data/discoveries.json: what can be found, read and tried in each Godot room.

    python scripts/godot/make_discoveries.py

Sources (all already in the repository): data/secrets.json (the room secrets), data/text/*.json (book titles, notes and
letters, potion labels, riddles, signs, graffiti, tea blends, weather thoughts), books/*.md (the written books),
data/recipes.json, data/herbarium.json, data/bestiary.json, data/star-atlas.json, data/tarot-readings.json, and
scripts/godot/discover_extra.json (notes, carvings, plaques, curios and 36 small secrets written for the built rooms).
New hand-written things (the castle's small working magic, the cross-room puzzle boxes, portraits) are below.

Placement is done in the game (scripts/discover.gd) on the places scripts/discover_bake.gd found, in the order listed
here, so what matters most in a room is listed first. Everything is seeded: the same build places the same things.
"""
import json
import zlib
import math
import random
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "godot/CircleRoom/data/discoveries.json"
SPOTS = ROOT / "godot/CircleRoom/data/discover_spots"

ROOMS = ["circle", "entrance-hall", "dining-hall", "library", "observatory", "potion-lab", "greenhouse", "garden"]
SECRET_ROOMS = {"Your Bedroom": "circle", "Entrance Hall": "entrance-hall", "Grand Dining Hall": "dining-hall",
                "The Library": "library", "Observatory": "observatory", "Potion Lab": "potion-lab",
                "Greenhouse": "greenhouse", "Courtyards": "garden"}
PLACE_WORDS = {
    "circle": ["bedroom", "wren tower", "attic", "window seat"],
    "entrance-hall": ["entrance", "coat rack", "clock above the stair", "great doors", "stair wall", "stairway", "stairwell", "gallery corridor"],
    "dining-hall": ["dining", "kitchen", "pantry", "stove"],
    "library": ["library", "lantern nook", "margin of", "archive", "study"],
    "observatory": ["observatory", "telescope", "star chart", "bell tower"],
    "potion-lab": ["potion"],
    "greenhouse": ["greenhouse", "herb drying", "herbology", "glass tower"],
    "garden": ["garden", "courtyard", "cliff", "lighthouse", "beach", "well", "tool shed", "herb beds"],
}
rng = random.Random(1203)


def load(p):
    return json.loads((ROOT / p).read_text(encoding="utf-8"))


def esc(s):
    return str(s).replace("[", "(").replace("]", ")")


def short(text, n=34):
    """an E prompt from a sentence: its first clause, lower case, without the full stop"""
    t = re.split(r"[.;:]|, (?:and|then|so|until|while)\b|\band (?:feel|watch|wait|look|listen|see)\b", text.strip())[0].strip()
    if len(t) > n:
        cut = re.split(r",| and | to | until | while | in time ", t)[0].strip()
        t = cut if 6 <= len(cut) <= n + 6 else t[: n].rsplit(" ", 1)[0]
    return t[:1].lower() + t[1:]


def where(loc):
    low = loc.lower()
    for room, words in PLACE_WORDS.items():
        if any(w in low for w in words):
            return room
    return None


def page_note(n):
    head = f"[i]From {esc(n['from'])}, to {esc(n['to'])}.[/i]\n\n" if n.get("from") else ""
    return head + "\n".join(esc(l) for l in n["lines"])


def md_pages(md, per=1500):
    """a book in books/ to pages: its own '--- page N ---' breaks, or every ~1500 characters"""
    text = md.split("\n", 1)[1] if md.startswith("#") else md
    title = md.splitlines()[0].lstrip("# ").strip()
    body = re.sub(r"^Location:.*$", "", text, flags=re.M)
    parts = re.split(r"^--- page \d+ ---$", body, flags=re.M)
    out = []
    for part in parts:
        p = part.strip()
        if not p:
            continue
        p = re.sub(r"\*\*(.+?)\*\*", r"[b]\1[/b]", p)
        p = re.sub(r"\*(.+?)\*", r"[i]\1[/i]", p)
        p = re.sub(r"^#+ (.+)$", r"[b]\1[/b]", p, flags=re.M)
        while len(p) > per * 1.4:
            cut = p.rfind("\n\n", 0, per)
            cut = cut if cut > 200 else per
            out.append(p[:cut].strip())
            p = p[cut:].strip()
        out.append(p)
    if out:
        out[0] = f"[font_size=24]{esc(title)}[/font_size]\n\n" + out[0]
    return title, out


# ---------------------------------------------------------------- the castle's small working magic

MAGIC = {
    "chime": ("a glass wind chime", "touch the wind chime", "wall", [
        "The chime plays three notes that were not there a moment ago, then a fourth, as if answering itself.",
        "It rings a little tune the castle seems to know. Somewhere far off, something hums it back.",
        "Five notes, then a pause, as if it is waiting for you to finish the song.",
        "The glass rods ring though there is no wind at all. It simply wanted to."]),
    "quill": ("a quill that writes by itself", "watch the quill", "surface", None),
    "teacup": ("a teacup that fills itself", "lift the empty teacup", "surface", None),
    "globe": ("a snow globe of the castle", "shake the snow globe", "surface", [
        "Snow whirls round a tiny Wrenhaven. In one tower window, a speck of light comes on.",
        "The flakes settle into the shape of a wren, then forget it.",
        "It snows inside the glass, though outside it never has. The tiny castle looks very pleased.",
        "Somewhere in the glass, a tiny door opens and shuts. You did not imagine it."]),
    "orrery": ("a small brass orrery", "give the orrery a push", "surface", [
        "The little planets hurry round, then slow, and settle exactly where the real ones are tonight.",
        "One of the planets hums as it passes the lamp. It has never been named.",
        "The arms swing round and click into a line, briefly, as if posing."]),
    "lamp": ("a lamp with a flame of many colours", "turn the lamp's little key", "surface", [
        "The flame wakes amber, like any honest lamp.", "Now rose, the colour of a good blush.",
        "Now blue, the colour of the sea at four o'clock.", "Now green, a greenhouse sort of light.",
        "Now violet. It seems proudest of this one.", "It goes out with a small polite puff."]),
    "bird": ("a folded paper bird", "unfold the paper bird's wing", "surface", [
        "The paper bird shakes out its wings, flies a loop round you and lands again, a little crumpled and very proud.",
        "It takes a turn about the room, inspecting the ceiling, then settles back as though it never moved.",
        "Off it goes, round and round, and comes back with a speck of dust on its beak like a trophy."]),
    "hourglass": ("an hourglass", "turn the hourglass over", "surface", [
        "The sand runs upward. The hourglass seems unbothered by this.",
        "The sand pours down again in the ordinary way. Probably.",
        "For a moment the rain outside seems to fall a little slower."]),
    "fern": ("a fern that leans toward you", "tickle the fern", "surface", [
        "The fern curls its fronds up tight, then unrolls them one by one, like a cat stretching.",
        "It shivers all over, delighted, and leans a little closer.",
        "The fronds tremble and give off a smell of rain on moss."]),
    "musicbox": ("a little music box", "wind the music box", "surface", [
        "The lid's tiny dancer turns, and a lullaby plays that someone in this castle once wrote for someone else.",
        "The tune wobbles on the high note, the way it always has. Nobody has ever wanted it fixed."]),
    "bell": ("a tiny brass bell", "ring the little bell", "surface", [
        "Ting. Somewhere in the walls, something small answers: ting.",
        "The note hangs in the air much longer than a bell that size should manage.",
        "Ting. Far below, a door you cannot see closes softly, as if it had been asked to."]),
    "key": ("a floating key", "touch the floating key", "surface", [
        "The key drifts off on its own errand, hovers somewhere for a moment, and comes back.",
        "It floats away, nudges at something, and returns looking expectant.",
        "The key points itself at something across the room, waits for you to notice, and comes home."]),
    "candles": ("three floating candles", "light the floating candles", "surface", [
        "One, two, three: the candles light themselves in turn, a little showily.",
        "They go out together, as if someone said goodnight.",
        "They light again. You get the feeling they enjoy it."]),
    "broom": ("a broom that sweeps by itself", "nudge the broom", "floor", [
        "The broom gives a start, sweeps a tidy circle round where you stand, and leans back against the wall.",
        "It sweeps a little, pauses to inspect your shoes, sweeps a little more, and props itself up again.",
        "Off it goes in a busy circle, then stops, embarrassed to be seen working."]),
    "inkwell": ("an inkwell", "dip a finger toward the ink", "surface", [
        "The ink rises in a tiny black wren that hops twice round the rim and sinks back home.",
        "A wren of ink climbs out, shakes itself, and dives back in without a splash.",
        "The ink makes a wren, then a smaller wren, then thinks better of it."]),
    "compass": ("a compass that points home", "look at the compass", "surface", [
        "The needle ignores north entirely. It points, steadily, toward Wren Tower and your bed.",
        "The needle trembles and points home. Someone engraved on the lid: it only knows one way.",
        "Home is that way, says the needle, very sure."]),
    "motejar": ("a jar of glow motes", "lift the lid of the jar", "surface", [
        "Little green lights drift out of the jar, wander round the room, and file back in one by one.",
        "The motes climb out, circle your head twice, and go home when they get cold.",
        "They spill out like slow sparks, have a look round, and settle back in the jar."]),
    "cloudjar": ("a little rain cloud in a jar", "tap the cloud jar", "surface", [
        "A tiny flash of lightning, and a thunder about the size of a cough.",
        "The cloud grumbles, rains harder for a moment, and sulks.",
        "It thunders, very small. Someone has written on the lid: found on the stair, 1903, still lost."]),
}

QUILL_LINES = [t["text"] for t in load("data/text/weather_thoughts.json")["items"]]
TEA = load("data/text/tea_blends.json")["items"]

ROOM_MAGIC = {
    "circle": ["teacup", "quill", "bird", "motejar", "compass"],
    "entrance-hall": ["chime", "candles", "broom", "key", "compass", "bell"],
    "dining-hall": ["teacup", "candles", "bell", "musicbox", "broom", "key", "hourglass"],
    "library": ["quill", "candles", "inkwell", "bird", "key", "hourglass", "lamp", "orrery", "cloudjar", "globe"],
    "observatory": ["orrery", "globe", "compass", "lamp", "key", "quill", "chime"],
    "potion-lab": ["cloudjar", "motejar", "inkwell", "lamp", "key", "hourglass", "fern"],
    "greenhouse": ["fern", "motejar", "cloudjar", "chime", "key", "broom"],
    "garden": ["chime", "fern", "motejar", "bird", "key", "lamp", "globe", "musicbox"],
}

PORTRAITS = {
    "entrance-hall": [("Founder Wren", [0.22, 0.28, 0.22], ["Mm? Oh. Wipe your feet. No, the other feet.", "Is it raining? It is always raining. Good.", "I founded this school to have somewhere dry to read. It did not work."]),
                      ("Headmistress Ilse Moran", [0.32, 0.16, 0.2], ["Hush. The stair is asleep.", "In my day the lanterns lit themselves only for prefects. Standards.", "You have the look of someone who opens drawers. Carry on."])],
    "dining-hall": [("Cook Abigail Thrush", [0.3, 0.22, 0.12], ["Has anyone fed the hearth today? It sulks.", "Second helpings are a kindness, not a sin.", "Whoever keeps taking the honey spoon: I know. I have always known."])],
    "library": [("Librarian Oswin Gale", [0.18, 0.2, 0.28], ["Shh. Shh. Oh, it is you. Shh anyway.", "Third floor, left, behind the atlas. No, I shall not say what.", "Books returned late are forgiven. Books returned wet are discussed."])],
    "observatory": [("Astronomer Petra Vane", [0.12, 0.14, 0.25], ["Is it night yet? Wake me at night.", "The dome hums in a key nobody can sing.", "Count the stars in the swan. Then count them again. One hides."])],
}

# ---------------------------------------------------------------- cross-room puzzle boxes: the code is in another room

CHAINS = [
    {"id": "chain_moon", "box_room": "observatory", "clue_room": "library", "title": "The moon box",
     "dials": [["wren", "moon", "tide", "fern"], ["wren", "moon", "tide", "fern"], ["wren", "moon", "tide", "fern"]], "code": [2, 1, 0],
     "clue": "[i]A slip of paper used as a bookmark, in a hand that slants like rain.[/i]\n\nThe box under the dome is lazy and only opens for the right three words.\n\nThe sea comes first, because it always does. Then the one that pulls it. Then the small brown bird who sings over both.\n\n[i]— P. V., astronomer[/i]",
     "reward": {"name": "silver moon pendant", "text": "A crescent moon on a fine chain, warm as if someone had just been holding it. On the back, very small: for nights you cannot sleep.", "tint": [0.85, 0.87, 0.95]}},
    {"id": "chain_bread", "box_room": "dining-hall", "clue_room": "potion-lab", "title": "Mother Hesketh's bread tin",
     "dials": [["salt", "honey", "rain", "thyme"], ["salt", "honey", "rain", "thyme"], ["salt", "honey", "rain", "thyme"]], "code": [3, 0, 1],
     "clue": "[i]Pinned among the potion recipes, in floury pencil.[/i]\n\nWhoever keeps moving my bread tin into the potion lab: stop it. If you want the good recipe, my tin opens on herb, then salt, then sweet. Same as the bread.\n\n[i]— M. H.[/i]",
     "reward": {"name": "the good bread recipe", "text": "Mother Hesketh's honey and thyme loaf, in her own hand, with a note at the bottom: share the heel with whoever is sad.", "tint": [0.85, 0.7, 0.4]}},
    {"id": "chain_lantern", "box_room": "library", "clue_room": "entrance-hall", "title": "The lantern-keeper's box",
     "dials": [["one", "two", "three", "four"], ["one", "two", "three", "four"], ["one", "two", "three", "four"]], "code": [3, 0, 2],
     "clue": "[i]Scratched very small on the brass of the lantern bracket.[/i]\n\nFOR THE BOX ON THE THIRD SHELF: LANTERNS BY THE DOOR, THEN THE HEARTHS IN THE HALL, THEN THE TOWERS.\n\n[i]Someone has added below, in pencil: four, one, three. You are welcome.[/i]",
     "reward": {"name": "lantern-keeper's tinderbox", "text": "A brass tinderbox with a wren worked into the lid. It is not empty: inside is a single match, very old, labelled for the last lamp.", "tint": [0.8, 0.55, 0.25]}},
    {"id": "chain_seed", "box_room": "garden", "clue_room": "greenhouse", "title": "Tobiah's seed box",
     "dials": [["rose", "bean", "moss", "oak"], ["rose", "bean", "moss", "oak"], ["rose", "bean", "moss", "oak"]], "code": [1, 3, 0],
     "clue": "[i]A seed packet, empty, with writing on the back.[/i]\n\nNote to self (Tobiah): the old seed box by the garden wall. Plant order, same as every spring. The one that climbs, the one that waits a hundred years, the one that pricks.\n\nDo not tell Gerald.",
     "reward": {"name": "packet of moon seeds", "text": "Pale seeds that glow faintly through the paper. The packet says: plant at night, water with tea, expect nothing and you will be pleased.", "tint": [0.7, 0.9, 0.7]}},
    {"id": "chain_star", "box_room": "potion-lab", "clue_room": "observatory", "title": "The star-salt drawer",
     "dials": [["swan", "fish", "lantern", "crown"], ["swan", "fish", "lantern", "crown"], ["swan", "fish", "lantern", "crown"]], "code": [2, 0, 1],
     "clue": "[i]Chalked on the edge of the star chart, then half rubbed out.[/i]\n\nStar-salt, for brewing, kept in the lab's brass box. It opens the way the stars rise in winter: the lantern first, then the swan, then the fish.",
     "reward": {"name": "jar of star-salt", "text": "Salt that glitters even in the dark. A pinch in any tea makes it taste faintly of a clear night.", "tint": [0.6, 0.7, 1.0]}},
    {"id": "chain_home", "box_room": "circle", "clue_room": "dining-hall", "title": "Your own box",
     "dials": [["tea", "rain", "book", "bed"], ["tea", "rain", "book", "bed"], ["tea", "rain", "book", "bed"]], "code": [1, 0, 2],
     "clue": "[i]A note left under your plate, in two hands, one tall and neat, one small and loopy.[/i]\n\nWe made you a box and put it in your room. It opens on your three favourite things, in the order you do them every evening.\n\nRain on the window. Then the kettle. Then the book.\n\n[i]— E. and J.[/i]",
     "reward": {"name": "pressed violet", "text": "A violet pressed flat in wax paper, with a little card: for the person who makes our tower feel like home. Two signatures, and one small drawn heart that someone has tried to rub out.", "tint": [0.6, 0.45, 0.8]}},
]

# ---------------------------------------------------------------- the rooms built later (5 Dec 2026, the lived-in pass)
# Their own notes, curios, plaques, carvings, two secrets and a riddle each are in scripts/godot/discover_rooms.json; the
# castle's working magic and a Finding Charm are given here. They are made after everything above, with their own random
# numbers, so the eight first rooms come out exactly as before.
NEW_ROOMS = ["kitchen", "laundry", "infirmary", "headmaster-office", "bell-tower", "boathouse", "post-room", "cove-hut",
             "fountain-court", "tree-court", "apiary-court", "cloister-walk", "west-corridor", "lantern-alcoves", "herb-garth",
             "orchard-court", "founders-court", "washing-court", "sea-terrace", "cliff-garden", "moonwell-pavilion"]
NEW_MAGIC = {
    "kitchen": ["teacup", "broom", "candles", "hourglass"], "laundry": ["broom", "cloudjar", "chime"], "infirmary": ["motejar", "musicbox", "teacup"],
    "headmaster-office": ["orrery", "quill", "inkwell", "hourglass", "key"], "bell-tower": ["bell", "hourglass", "compass"],
    "boathouse": ["compass", "lamp", "chime"], "post-room": ["bird", "quill", "inkwell"], "cove-hut": ["teacup", "lamp", "compass"],
    "fountain-court": ["chime", "globe", "bird"], "tree-court": ["chime", "motejar", "bird"], "apiary-court": ["motejar", "fern", "chime"],
    "cloister-walk": ["candles", "lamp", "musicbox"], "west-corridor": ["compass", "lamp", "hourglass"], "lantern-alcoves": ["lamp", "candles", "bird"],
    "herb-garth": ["fern", "cloudjar", "broom"], "orchard-court": ["teacup", "musicbox", "bird"], "founders-court": ["hourglass", "chime", "globe"],
    "washing-court": ["broom", "cloudjar", "bird"], "sea-terrace": ["compass", "chime", "globe"], "cliff-garden": ["fern", "compass", "chime"],
    "moonwell-pavilion": ["orrery", "globe", "motejar", "musicbox"],
}
NEW_PORTRAITS = {
    "headmaster-office": [("Headmaster Cornelius Strand", [0.25, 0.18, 0.12], ["Is that the bell? It is never the bell. Go back to sleep.", "The sea has been in that window for four hundred years. It has not once asked to leave.", "Fenwright keeps my chair warm. Badly, but warm."])],
    "cloister-walk": [("Sister Agathe of the Lamps", [0.2, 0.22, 0.3], ["Walk softly. The stones remember every footstep, and they gossip.", "Third window seat from the end. The warm one. You are welcome.", "In my day we lit these by hand. Now they light themselves and take the credit."])],
}


# ---------------------------------------------------------------- small wonders (6 Dec 2026, open wandering)
# Things that answer to the hour and the weather, with nothing to finish: a saucer for whoever drinks from it, a dish of
# wishing coins, a shell that holds the castle's far-off talk, a door for someone very small, a snail on the sill. Some
# leave a small keepsake the first time you meet them in the right light (the "gift"): no one says so, it just is there.
# Keys under "by": fog, snow, storm, rain (any wet sky), then the hour's band: dawn, day, golden, night, then any.
TALES = {
    "saucer": {"name": "a saucer on the floor", "label": "look at the saucer", "spot": "floor", "journal": "A saucer of milk, set out for someone small.",
        "by": {"dawn": ["Fresh milk, still faintly warm, and one very small pawprint in the dust beside it. Too small for Pip."],
               "day": ["A saucer, scrubbed clean and set by the wall. Whoever it is for has not come yet, and is in no hurry."],
               "golden": ["Someone has set out the evening milk. It smells of honey and, somehow, a little of thunder."],
               "night": ["The saucer is licked clean, and where the milk was lies a faint curl of mist, like a sigh."],
               "rain": ["The saucer has been moved in under the shelf, out of the wet. Whoever it is for is sheltering nearby, and too polite to show themselves."]},
        "gift": {"when": "night", "name": "smooth grey pebble", "tint": [0.6, 0.62, 0.66],
                 "say": "Something small has left you a pebble beside the saucer. It is still warm.",
                 "text": "Left in the saucer by whatever drinks from it, warm from being held. A thank-you, in the only coin it has."}},
    "coins": {"name": "a dish of old coins", "label": "look at the dish of coins", "spot": "surface", "journal": "A dish of wishing coins.",
        "by": {"any": ["Coins from no country you know, worn smooth as tide-stones. A card in the dish says: one wish each, no returns, nothing cruel."],
               "dawn": ["A new coin lies on top this morning. Nobody will say whose it is."],
               "golden": ["The low sun finds the dish and throws a small gold disc across the ceiling. It wobbles, like a smile."],
               "night": ["The coins hum very quietly, like a held note. You think of something you want, and it feels small and reasonable and entirely possible."],
               "rain": ["Rain on the glass, coins in the dish. You wish for the rain to last exactly as long as the tea. The coins ring once, in agreement."],
               "snow": ["The coins are cold as the sky. You wish for something warm, and a draught-stopper of a feeling settles round your ankles."]},
        "gift": {"when": "night", "name": "wishing coin", "tint": [0.85, 0.7, 0.35],
                 "say": "One coin has slid to the edge of the dish, as if offered. You take it, and nothing in the room objects.",
                 "text": "A coin from no country, worn smooth. Holding it, you remember something you were once sure you wanted. It is yours to spend, or not, whenever."}},
    "shell": {"name": "a whorled shell", "label": "hold the shell to your ear", "spot": "surface", "journal": "A shell that carries the castle's far-off talk.",
        "by": {"any": ["Only the sea, for a moment. Then, very far off, somebody laughing in a room you have not been to yet."]}},
    "mousedoor": {"name": "a very small door", "label": "knock on the very small door", "spot": "wall", "journal": "A very small door, and someone behind it.",
        "by": {"day": ["You knock with one knuckle. Nobody answers, but the tiny doormat straightens itself."],
               "dawn": ["Something small is just going to bed in there and does not wish to be disturbed. A tiny sign, hand-lettered: back at dusk."],
               "golden": ["The door opens a crack on a glow like a very small lamp. 'Is it the big one? Put the kettle on, Ferris.' The door closes."],
               "night": ["Three soft knocks. A light comes on behind the keyhole, and a voice no bigger than a teaspoon says: not tonight, thank you, but kind of you to ask."],
               "rain": ["The door opens a hand's width on a warm smell of toast, then shuts. Whoever lives there is staying in, and has the right idea."]},
        "gift": {"when": "golden", "name": "acorn-cap cup", "tint": [0.55, 0.38, 0.2],
                 "say": "As you turn away, something is set on the floor behind you: a very small cup, still warm.",
                 "text": "A cup made from an acorn cap, no bigger than your thumbnail, set outside the very small door as you left. It smells of toast."}},
    "snail": {"name": "a snail on the sill", "label": "look at the snail", "spot": "surface", "journal": "A snail with a route.",
        "by": {"rain": ["The snail is out, very pleased with the weather. It has a route. It has been following that route since before the third tower was built."],
               "day": ["A snail, retired into its shell to wait out the sunshine, with a small and perfect do-not-disturb of dried silver."],
               "golden": ["The snail is just setting out, its silver trail gleaming. It is going somewhere, slowly, and you are welcome to wish it luck."],
               "night": ["The snail has made it to the very edge of the sill and is looking at the stars, or at whatever snails look at. You decide not to ask."],
               "dawn": ["A new silver line runs across the sill, from the left edge nearly to the right. The snail sleeps at the end of it, looking accomplished."],
               "snow": ["No snail today: only a round shell-shaped dent in a drift of frost and, if you hold your breath, a very small snore."],
               "fog": ["In the fog the snail looks enormous, a hill with a small house on its back. It seems very much at home."]}},
}
TALE_ROOMS = {
    "circle": ["saucer", "coins"], "entrance-hall": ["mousedoor", "coins", "snail"], "dining-hall": ["saucer", "mousedoor", "shell"],
    "library": ["snail", "shell", "mousedoor"], "observatory": ["coins", "shell"], "potion-lab": ["saucer", "snail"],
    "greenhouse": ["snail", "shell"], "garden": ["coins", "snail", "mousedoor", "saucer"],
}
TALE_ORDER = ["mousedoor", "snail", "coins", "shell", "saucer"]


def tale(room, kind):
    t = TALES[kind]
    it = {"id": f"tale_{room}_{kind}", "kind": "tale", "prop": kind, "spot": t["spot"], "label": t["label"], "name": t["name"],
          "by": t["by"], "journal": t["journal"]}
    if "gift" in t:
        it["gift"] = t["gift"]
    return it


def add_tales(rooms, caps):
    walled = lambda r: caps[r].get("wall", 0) >= 5
    for room, kinds in TALE_ROOMS.items():
        for k in kinds:
            if k == "mousedoor" and not walled(room):
                continue
            rooms[room].append(tale(room, k))
    for i, room in enumerate(NEW_ROOMS):
        if room not in rooms:
            continue
        for k in sorted({TALE_ORDER[i % 5], TALE_ORDER[(i + 2) % 5]}):
            if k == "mousedoor" and not walled(room):
                k = "snail"
            if not any(x["id"] == f"tale_{room}_{k}" for x in rooms[room]):
                rooms[room].append(tale(room, k))


def new_rooms(rooms, caps):
    rng2 = random.Random(1205)
    text = load("scripts/godot/discover_rooms.json")["rooms"]
    for room in NEW_ROOMS:
        ex = text.get(room)
        if ex is None:
            continue
        rooms[room] = []
        f = SPOTS / f"{room}.json"
        sp = json.loads(f.read_text()) if f.exists() else {"surface": [], "wall": [], "floor": []}
        caps[room] = {k: len(v) for k, v in sp.items()}
        add = rooms[room].append
        for i, sec in enumerate(ex.get("secrets", [])):
            it = extra_secret(sec, 0)
            it["id"] = f"N_{room}_{i}"
            add(it)
        rd = ex.get("riddle")
        if rd:
            words = list(rd["decoys"][:3]) + [rd["answer"]]
            rng2.shuffle(words)
            add({"id": f"riddle_{room}", "kind": "secret", "title": "A riddle box", "mech": "riddlebox",
                 "dials": [words], "code": [words.index(rd["answer"])], "dial_after": 1,
                 "journal": f"Answered a riddle box: {rd['answer']}.", "opens": "The dial settles on the answer with a satisfied click, and the lid springs.",
                 "steps": [{"on_mech": True, "label": "read the riddle on the lid", "again": "read the riddle again", "say": "",
                            "pages": [f"[i]Engraved on the brass lid:[/i]\n\n[b]{esc(rd['riddle'])}[/b]\n\n[i]And scratched underneath, by someone who gave up: {esc(rd['hint'])}[/i]"]}],
                 "reward": {"name": rng2.choice(["glass marble", "silver button", "brass token", "lucky pebble", "sea-glass bead", "small crystal"]),
                            "text": f"The answer was {rd['answer']}. Inside the box, on a scrap of velvet, the prize every riddle box in Wrenhaven holds: something small, kept because someone thought you might like it."}})
        add({"id": f"charm_{room}", "kind": "charm", "prop": "scroll", "spot": "surface", "label": "unroll the little scroll",
             "say": "A Finding Charm, for the curious. You read it under your breath, and small hidden things nearby glint for a moment, as if caught.",
             "journal": "Learned the Finding Charm: it makes hidden things glint, briefly."})
        nice = room.replace("-", " ")
        for m in NEW_MAGIC.get(room, []):
            name, label, spot, lines = MAGIC[m]
            it = {"id": f"magic_{room}_{m}", "kind": "magic", "prop": m, "spot": spot, "label": label, "name": name,
                  "journal": f"In the {nice}: {name}."}
            if m == "quill":
                it["lines"] = rng2.sample(QUILL_LINES, 8)
            elif m == "teacup":
                it["lines"] = [f"The cup fills itself with {t['name']}. {t['tasting_note']}" for t in rng2.sample(TEA, 6)]
            else:
                it["lines"] = lines
            if m in ("lamp", "teacup"):
                it["tint"] = [0.85, 0.88, 0.95]
            add(it)
        for name, tint, lines in NEW_PORTRAITS.get(room, []):
            add({"id": f"portrait_{room}_{name.split()[-1].lower()}", "kind": "magic", "prop": "portrait", "spot": "wall",
                 "label": "wake the portrait", "text3d": name, "tint": tint, "lines": [f"{name}, yawning: {l}" for l in lines],
                 "journal": f"Woke the portrait of {name}."})
        for j, n in enumerate(ex.get("notes", [])):
            add({"id": f"xnote_{room}_{j}", "kind": "read", "prop": "letter" if j % 3 == 2 else "note", "spot": "surface",
                 "label": "read the letter" if j % 3 == 2 else "read the note", "pages": [page_note(n)]})
        for j, c in enumerate(ex.get("curios", [])):
            add({"id": f"curio_{room}_{j}", "kind": "curio", "prop": "curio", "spot": "surface", "name": c["name"], "label": c["label"].lower(),
                 "say": c["text"], "journal": f"Found {c['name']}."})
        for j, pq in enumerate(ex.get("plaques", [])):
            add({"id": f"plaque_{room}_{j}", "kind": "read", "prop": "plaque" if j % 2 == 0 else "sign", "spot": "wall", "text3d": pq,
                 "label": "read the plaque" if j % 2 == 0 else "read the sign", "pages": [f"[i]Engraved:[/i]\n\n[b]{esc(pq)}[/b]"]})
        for j, g in enumerate(ex.get("graffiti", [])):
            prop = "carving" if j % 2 == 0 else "chalk"
            add({"id": f"graf_{room}_{j}", "kind": "read", "prop": prop, "spot": "wall", "text3d": g,
                 "label": "read the carving" if prop == "carving" else "read the chalk", "pages": [f"[i]{'Carved' if prop == 'carving' else 'Chalked'}, a long time ago:[/i]\n\n{esc(g)}"]})


# ---------------------------------------------------------------- fewer, better (milestone 4, FWI-326, 10 Dec 2026)
# Forest: "Make sure the secrets aren't just randomly placed objects for everything, it's too cluttered." "Fewer, better
# discoveries, mostly rooms or room features, not random items." So each room keeps a few things that belong to its own
# story, hidden in its architecture or behind a clue, and the castle's general paper goes. What is always kept: the real
# books, the clues and boxes of the cross-room chains, the riddle boxes, the Finding Charm, tarot, the keepsake shelf and the
# sleepy portraits (a confirmed decision). The library's own quests (library_quests.gd) are not in this list and are untouched.
# Every verdict and its reason goes to REVIEW, which docs/discoveries_m4.md and the review page are written from.

# per room: the secrets that are its architecture (a panel, a loose stone, a stair tread, the room's own furniture), the one
# working magic that belongs there, and the one small tale that fits (the rest of the room's tales were a shared template)
CURATE = {
    "circle": {"secrets": ["S035"], "magic": ["teacup"], "tales": ["saucer", "coins"],
               "why": "home: the tea that pours itself, the mirror writing, your own box from E. and J., the tarot deck"},
    "entrance-hall": {"secrets": ["X010", "X011", "S021"], "magic": [], "tales": ["mousedoor"],
                      "why": "the loose stone under the third step, the panel behind the umbrella stand, the clock's pendulum; the sleepy portraits stay"},
    "dining-hall": {"secrets": ["X016", "X013", "S013"], "magic": ["candles"], "tales": ["saucer"],
                    "why": "the warm far chair, the long table's drawer, the goblets that chime; floating candles, because it is the candle hall"},
    "library": {"secrets": ["S002", "X017", "S051"], "magic": ["quill"], "tales": ["snail"],
                "why": "the bookends that lean together, the bent-cornered book that is a lever, the poem that answers back in a storm; the quill that writes the weather"},
    "observatory": {"secrets": ["X023", "S053", "X024"], "magic": [], "tales": ["coins"],
                    "why": "the sealed star chart, the new moon's silver stars (only at night), Bartleby's double hoot at the shutter"},
    "potion-lab": {"secrets": ["X026", "X028", "S008"], "magic": ["cloudjar"], "tales": [],
                   "why": "the singing cauldron, the teapot's slip, the rainbow vials; the rain cloud in a jar, because it is a lab"},
    "greenhouse": {"secrets": ["X029", "X030", "S052"], "magic": ["fern"], "tales": ["snail"],
                   "why": "under Gerald's pot, the misting pipe's valve, the fog that writes on the glass; the fern that leans to you"},
    "garden": {"secrets": ["X034", "X033", "S054"], "magic": ["chime"], "tales": ["snail"],
               "why": "the hedge gap, the sundial's shadow, the frost lily that only blooms in snow; a wind chime in the old tree"},
}
# the newer rooms keep both of their own two secrets (written for each room: the seventh rivet, the mangle's drawer) and
# their riddle; their template magic goes except where the magic is the room's own trade
NEW_KEEP_MAGIC = {"laundry": ["broom"], "post-room": ["bird"], "lantern-alcoves": ["lamp"], "boathouse": ["compass"],
                  "headmaster": ["orrery"], "cove-hut": ["teacup"]}
NEW_TALES = {"kitchen": "saucer", "post-room": "mousedoor", "cove-hut": "shell", "sea-terrace": "shell", "herb-garth": "snail",
             "moonwell-pavilion": "coins", "cloister-walk": "mousedoor", "orchard-court": "snail"}
# the two rooms whose names changed when the castle was rebuilt round the hall (hub_rooms.py): their things move with them
RENAMED = {"headmaster-office": "headmaster", "bell-tower": "bell-gallery"}
# a few of the castle's written things that are the room's own: kept, at most this many of each per room
READ_CAPS = {"recipe_": {"dining-hall": 2}, "star_": {"observatory": 3, "library": 1}, "herb_": {"greenhouse": 3, "garden": 1},
             "PL": {"potion-lab": 4}, "beast_": {"garden": 1}, "SP": {"entrance-hall": 1, "library": 1, "garden": 1, "greenhouse": 1}}
REVIEW = []      # {room, id, what, verdict, why}


def _what(it):
    if it["kind"] == "secret":
        return it.get("title", it["id"])
    if it["kind"] in ("magic", "curio"):
        return it.get("name") or it.get("text3d") or it["id"]
    if it["kind"] == "tale":
        return it["name"]
    p = (it.get("pages") or [""])[0]
    head = re.sub(r"\[/?[a-z_=0-9]+\]", "", p).strip().split("\n")[0][:70]
    return (it.get("text3d") or head or it["label"])[:70]


def _verdict(room, it, keep_n):
    """(keep?, why) for one thing in one room"""
    i, k = it["id"], it["kind"]
    cur = CURATE.get(room)
    if k == "shelf":
        return True, "the keepsake shelf at home, where every secret's keepsake goes"
    if i.startswith("book_"):
        return True, "a real written book: the game's readable books are a confirmed decision"
    if i.endswith("_clue"):
        return True, "the clue to a puzzle box in another room: the chain needs it"
    if i.startswith("chain_"):
        return True, "a puzzle box whose code is in another room"
    if i.startswith("riddle_"):
        return True, "this room's riddle box, written for it"
    if k == "charm":
        return True, "the Finding Charm, which makes hidden things glint"
    if k == "tarot":
        return True, "the tarot deck (Elenwë reads it with you)"
    if it.get("prop") == "portrait":
        return True, "a sleepy portrait that rarely speaks (a confirmed decision)"
    if k == "secret":
        if cur:
            if i in cur["secrets"]:
                return True, "hidden in the room's own architecture or furniture, with its clue: " + it.get("title", "")
            return False, "one of %d secrets here; the %d that are the room's own architecture stay" % (keep_n["secret"], len(cur["secrets"]))
        return True, "one of this room's two secrets, written for it"
    if k == "magic":
        allowed = cur["magic"] if cur else NEW_KEEP_MAGIC.get(room, [])
        if it.get("prop") in allowed:
            return True, "working magic that is this room's own"
        return False, "castle-wide working magic set out the same way in every room; it has no tie to this one"
    if k == "tale":
        allowed = cur["tales"] if cur else [NEW_TALES.get(room)]
        if it.get("prop") in allowed:
            return True, "a small tale that fits this room"
        return False, "the same five small tales were dealt out to every room; this one does not belong here"
    if k == "curio":
        return False, "a loose object with nothing to do: clutter (the rooms' own props already carry the story)"
    for pre, caps in READ_CAPS.items():
        if i.startswith(pre):
            n = caps.get(room, 0)
            if keep_n.setdefault(pre, 0) < n:
                keep_n[pre] += 1
                return True, "written for this room's trade (kept to %d)" % n
            return False, "one of many of these; the room keeps %d" % n if n else "belongs to another room's trade"
    if i.startswith("BT"):
        return False, "a flavour title with a blurb, not a book you can read: clutter"
    if i.startswith("TB"):
        return False, "a tea tin label: the kettles and tea tables already do tea"
    if i.startswith(("xnote_", "NL")):
        return False, "a general note or letter from the castle, set in whatever room had space"
    if i.startswith(("plaque_", "SG", "graf_")) or it.get("prop") in ("plaque", "sign", "carving", "chalk"):
        return False, "a plaque or a carving set at a free spot on the wall: filler"
    return False, "filler"


def thin(rooms, caps):
    for old, new in RENAMED.items():
        if old in rooms:
            for it in rooms.pop(old):
                it = json.loads(json.dumps(it).replace(old, new))
                rooms.setdefault(new, []).append(it)
            caps.pop(old, None)
            f = SPOTS / f"{new}.json"      # baked with --discoverbake in the room as it is now
            caps[new] = {k: len(v) for k, v in json.loads(f.read_text()).items()} if f.exists() else {"surface": 0, "wall": 0, "floor": 0}
    for room in list(rooms):
        items = rooms[room]
        keep_n = {"secret": sum(1 for x in items if x["kind"] == "secret" and not x["id"].startswith(("chain_", "riddle_")))}
        kept = []
        for it in items:
            ok, why = _verdict(room, it, keep_n)
            REVIEW.append({"room": room, "id": it["id"], "kind": it["kind"], "what": _what(it), "verdict": "keep" if ok else "cut", "why": why})
            if ok:
                kept.append(it)
        rooms[room] = kept


# riddle boxes: a riddle on the lid, one dial of words
RIDDLE_ROOMS = ["circle", "entrance-hall", "dining-hall", "library", "observatory", "potion-lab", "greenhouse", "garden"]
REWARD_BY_KIND = {"story": ("folded letter", [0.9, 0.85, 0.7]), "view": ("little painted view", [0.5, 0.65, 0.8]),
                  "recipe": ("recipe card", [0.9, 0.82, 0.6]), "tea": ("twist of tea", [0.4, 0.6, 0.35]),
                  "song": ("scrap of music", [0.9, 0.88, 0.8]), "candle": ("small candle", [0.92, 0.88, 0.78]),
                  "comfort": ("soft bundle", [0.75, 0.55, 0.5]), "pet": ("ribbon for Pip", [0.7, 0.25, 0.3])}
CAT_PROPS = {"hidden-door": (["note", "wren"], "panel"), "music": (["note", "bell"], "box"), "cipher": (["note", "carving"], "box"),
             "furniture": (["note", "knob"], "drawer"), "weather-time": (["note", "knob"], "stone"), "tea": (["tin", "knob"], "box"),
             "familiar-candle": (["note", "wren"], "stone")}
NEEDS = [("storm", "storm"), ("thunder", "storm"), ("rain", "rain"), ("night", "night"), ("moon", "night"),
         ("dawn", "dawn"), ("golden", "gold"), ("dusk", "gold"), ("drizzle", "drizzle")]
NEED_OK = {"library": ["drizzle", "rain", "storm", "gold"], "observatory": ["night", "drizzle"], "entrance-hall": ["drizzle", "rain", "storm", "dawn", "gold"],
           "dining-hall": ["drizzle", "rain", "storm", "dawn", "gold"], "greenhouse": ["storm", "rain"], "garden": ["dawn", "gold", "night", "drizzle", "storm"]}


def imported_secret(s, room):
    props, mech = CAT_PROPS[s["category"]]
    kind, tint = REWARD_BY_KIND.get(s["reward"]["kind"], ("small keepsake", [0.8, 0.7, 0.5]))
    hints = s.get("hints", [])
    clue = f"[i]{esc(s['title'])}.[/i]\n\n{esc(s['trigger'])}\n\n" + ("[i]Someone has pencilled underneath: " + esc(hints[0]) + "[/i]" if hints else "")
    it = {"id": s["id"], "kind": "secret", "title": s["title"], "mech": mech,
          "journal": f"{s['title']}: {s['reward']['description']}",
          "opens": s["steps"][2],
          "steps": [
              {"prop": props[0], "spot": "surface" if props[0] != "carving" else "wall", "label": "read the scrap of paper" if props[0] == "note" else "look at the tea tin",
               "text3d": short(s["title"], 18) if props[0] == "tin" else "", "say": "", "pages": [clue], "again": "read the scrap of paper again" if props[0] == "note" else "look at the tea tin again"},
              {"prop": props[1], "spot": "wall" if props[1] in ("wren", "knob", "carving") else "surface", "label": short(s["steps"][0]),
               "idle": "", "say": s["steps"][0], "text3d": "~" if props[1] == "carving" else ""},
              {"on_mech": True, "label": short(s["steps"][1]), "say": s["steps"][1]},
          ],
          "reward": {"name": kind, "text": s["reward"]["description"], "tint": tint}}
    low = (s["trigger"] + " " + " ".join(s["steps"])).lower()
    if s["category"] == "weather-time":
        for word, need in NEEDS:
            if word in low and need in NEED_OK.get(room, []):
                it["needs"] = need
                it["not_now"] = "Nothing yet. " + s["trigger"]
                break
    if s["category"] == "cipher":
        words = ["wren", "moon", "tide", "fern"]
        code = [rng.randrange(4) for _ in range(3)]
        it["dials"] = [words, words, words]
        it["code"] = code
        it["dial_after"] = 3
        it["steps"][0]["pages"][0] += f"\n\n[i]In the margin, very small: {', then '.join(words[c] for c in code)}.[/i]"
    return it


def extra_secret(s, i):
    label_prop = lambda l: "knob" if any(w in l for w in ["press", "turn", "twist", "pull", "push", "tug", "tap"]) else "wren"
    clue_prop = {"note": "note", "carving": "carving", "chalk": "chalk"}[s["clue_prop"]]
    first = s["steps"][0]
    second = s["steps"][1]
    r = s["reward"]
    return {"id": f"X{i:03d}", "kind": "secret", "title": s["title"], "mech": s["mechanism"],
            "journal": f"{s['title']}: {r['text'].split('.')[0]}.", "opens": second["say"],
            "steps": [
                {"prop": clue_prop, "spot": "surface" if clue_prop == "note" else "wall",
                 "label": {"note": "read the folded note", "carving": "look at the carving", "chalk": "read the chalk marks"}[clue_prop],
                 "text3d": short(s["clue"], 60) if clue_prop != "note" else "", "say": "",
                 "pages": [f"[i]{esc(s['title'])}[/i]\n\n{esc(s['clue'])}"],
                 "again": {"note": "read the folded note again", "carving": "look at the carving again", "chalk": "read the chalk marks again"}[clue_prop]},
                {"prop": label_prop(first["label"]), "spot": "wall", "label": first["label"], "say": first["say"]},
                {"on_mech": True, "label": second["label"], "say": second["say"]},
            ],
            "reward": {"name": r["name"].removeprefix("a ").removeprefix("an ").removeprefix("the "), "text": r["text"]}}


def main():
    secrets = load("data/secrets.json")["secrets"]
    T = {k: load(f"data/text/{k}.json")["items"] for k in
         ["book_titles", "notes_and_letters", "potion_labels", "secret_riddles", "signs_and_plaques", "student_graffiti", "tea_blends", "weather_thoughts"]}
    extra = load("scripts/godot/discover_extra.json")
    recipes = load("data/recipes.json")["recipes"]
    herbs = load("data/herbarium.json")["plants"]
    beasts = load("data/bestiary.json")["creatures"]
    stars = load("data/star-atlas.json")["constellations"]
    tarot = load("data/tarot-readings.json")
    books = sorted((ROOT / "books").glob("*.md"))

    rooms = {r: [] for r in ROOMS}
    caps = {}
    for r in ROOMS:
        f = SPOTS / f"{r}.json"
        s = json.loads(f.read_text()) if f.exists() else {"surface": [], "wall": [], "floor": []}
        caps[r] = {k: len(v) for k, v in s.items()}

    def add(room, it):
        rooms[room].append(it)

    # ---- 1. secrets first: they need their places most
    for s in secrets:
        room = SECRET_ROOMS.get(s["room"])
        if room:
            add(room, imported_secret(s, room))
    for i, s in enumerate(extra["secrets"]):
        if s["room"] in rooms:
            add(s["room"], extra_secret(s, i + 1))
    for c in CHAINS:
        add(c["clue_room"], {"id": c["id"] + "_clue", "kind": "read", "prop": "letter" if c["clue_room"] != "observatory" else "chart",
                             "spot": "surface" if c["clue_room"] != "observatory" else "wall", "label": "read the slip of paper" if c["clue_room"] != "observatory" else "look at the star chart's edge",
                             "pages": [c["clue"]], "journal": f"A clue to {c['title'].lower()}, found in the {c['clue_room'].replace('-', ' ')}."})
        add(c["box_room"], {"id": c["id"], "kind": "secret", "title": c["title"], "mech": "puzzlebox", "dials": c["dials"], "code": c["code"], "dial_after": 1,
                            "journal": f"{c['title']} opened: {c['reward']['name']}.", "opens": "The last dial clicks home, and the lid lifts by itself.",
                            "steps": [{"on_mech": True, "label": "look at the puzzle box", "again": "", "say": "A box with three brass dials, each with four words. It will not open as it is.",
                                       "pages": [f"[b]{c['title']}[/b]\n\nThree brass dials, four words on each. Someone made this box to be opened by someone who knows the words. The clue, if there is one, is not in this room."]}],
                            "reward": c["reward"]})
    riddles = T["secret_riddles"][:]
    rng.shuffle(riddles)
    for r, room in zip(riddles, RIDDLE_ROOMS):
        others = [x["answer"] for x in T["secret_riddles"] if x["answer"] != r["answer"] and len(x["answer"]) < 12]
        words = rng.sample(others, 3) + [r["answer"]]
        rng.shuffle(words)
        add(room, {"id": "riddle_" + r["id"], "kind": "secret", "title": "A riddle box", "mech": "riddlebox",
                   "dials": [words], "code": [words.index(r["answer"])], "dial_after": 1,
                   "journal": f"Answered a riddle box: {r['answer']}.", "opens": "The dial settles on the answer with a satisfied click, and the lid springs.",
                   "steps": [{"on_mech": True, "label": "read the riddle on the lid", "again": "read the riddle again", "say": "",
                              "pages": [f"[i]Engraved on the brass lid:[/i]\n\n[b]{esc(r['riddle'])}[/b]\n\n[i]And scratched underneath, by someone who gave up: {esc(r['hint'])}[/i]"]}],
                   "reward": {"name": rng.choice(["glass marble", "silver button", "brass token", "lucky pebble", "sea-glass bead", "small crystal"]),
                              "text": f"The answer was {r['answer']}. Inside the box, on a scrap of velvet, the prize every riddle box in Wrenhaven holds: something small, kept because someone thought you might like it."}})

    # ---- 2. the working magic, one finding charm each, portraits
    for room in ROOMS:
        add(room, {"id": f"charm_{room}", "kind": "charm", "prop": "scroll", "spot": "surface", "label": "unroll the little scroll",
                   "say": "A Finding Charm, for the curious. You read it under your breath, and small hidden things nearby glint for a moment, as if caught.",
                   "journal": "Learned the Finding Charm: it makes hidden things glint, briefly."})
        for k, m in enumerate(ROOM_MAGIC[room]):
            name, label, spot, lines = MAGIC[m]
            it = {"id": f"magic_{room}_{m}", "kind": "magic", "prop": m, "spot": spot, "label": label, "name": name,
                  "journal": f"In the {room.replace('-', ' ').replace('circle', 'tower room')}: {name}."}
            if m == "quill":
                it["lines"] = rng.sample(QUILL_LINES, 8)
            elif m == "teacup":
                ts = rng.sample(TEA, 6)
                it["lines"] = [f"The cup fills itself with {t['name']}. {t['tasting_note']}" for t in ts]
            else:
                it["lines"] = lines
            if m in ("lamp", "teacup"):
                it["tint"] = [0.85, 0.88, 0.95]
            add(room, it)
        for name, tint, lines in PORTRAITS.get(room, []):
            add(room, {"id": f"portrait_{room}_{name.split()[-1].lower()}", "kind": "magic", "prop": "portrait", "spot": "wall",
                       "label": f"wake the portrait", "text3d": name, "tint": tint, "lines": [f"{name}, yawning: {l}" for l in lines],
                       "journal": f"Woke the portrait of {name}."})

    # ---- 3. tarot
    cards = [[c["name"], esc(c["upright"]), esc(c["reversed"])] for c in tarot["cards"]]
    spreads = [[esc(s["name"]), esc(s.get("intro", "")), [p if isinstance(p, str) else p.get("name", "") for p in s["positions"]][:3], esc(s.get("closing", ""))]
               for s in tarot["spreads"] if len(s["positions"]) >= 3]
    for room in ["circle", "observatory"]:
        add(room, {"id": f"tarot_{room}", "kind": "tarot", "prop": "deck", "spot": "surface", "label": "draw three tarot cards",
                   "cards": cards, "spreads": spreads, "journal": "Drew a tarot reading."})

    # ---- 4. what is written: room text, books, notes, signs, carvings, labels
    books_rooms = {"library": 20, "circle": 3, "observatory": 2, "dining-hall": 3, "entrance-hall": 2, "potion-lab": 2, "greenhouse": 2, "garden": 2}
    bi = 0
    order = books[:]
    for room, n in books_rooms.items():
        for _ in range(n):
            if bi >= len(order):
                break
            title, pages = md_pages(order[bi].read_text(encoding="utf-8"))
            add(room, {"id": "book_" + order[bi].stem[:24], "kind": "read", "prop": "openbook" if bi % 3 == 0 else "book", "spot": "surface",
                       "label": f"read {title}" if len(title) < 30 else "read the book left here", "pages": pages,
                       "sound": "wings/paper/page_riffle.ogg", "journal": f"Read {title}."})
            bi += 1
    for room in ROOMS:
        ex = extra["rooms"].get(room, {})
        for j, n in enumerate(ex.get("notes", [])):
            add(room, {"id": f"xnote_{room}_{j}", "kind": "read", "prop": "letter" if j % 3 == 2 else "note", "spot": "surface",
                       "label": "read the letter" if j % 3 == 2 else "read the note", "pages": [page_note(n)]})
        for j, c in enumerate(ex.get("curios", [])):
            add(room, {"id": f"curio_{room}_{j}", "kind": "curio", "prop": "curio", "spot": "surface", "name": c["name"], "label": c["label"].lower(),
                       "say": c["text"], "journal": f"Found {c['name']}."})
        for j, p in enumerate(ex.get("plaques", [])):
            add(room, {"id": f"plaque_{room}_{j}", "kind": "read", "prop": "plaque" if j % 2 == 0 else "sign", "spot": "wall", "text3d": p,
                       "label": "read the plaque" if j % 2 == 0 else "read the sign", "pages": [f"[i]Engraved:[/i]\n\n[b]{esc(p)}[/b]"]})
        for j, g in enumerate(ex.get("graffiti", [])):
            prop = "carving" if j % 2 == 0 else "chalk"
            add(room, {"id": f"graf_{room}_{j}", "kind": "read", "prop": prop, "spot": "wall", "text3d": g,
                       "label": "read the carving" if prop == "carving" else "read the chalk", "pages": [f"[i]{'Carved' if prop == 'carving' else 'Chalked'}, a long time ago:[/i]\n\n{esc(g)}"]})
    for s in T["signs_and_plaques"]:
        r = where(s["location"])
        if r:
            add(r, {"id": s["id"], "kind": "read", "prop": "sign", "spot": "wall", "text3d": s["text"], "label": "read the sign",
                    "pages": [f"[i]{esc(s['location'])}.[/i]\n\n[b]{esc(s['text'])}[/b]"]})
    for g in T["student_graffiti"]:
        r = where(g["location"]) or rng.choice(ROOMS[1:])
        prop = "chalk" if "chalk" in g.get("style", "") else "carving"
        add(r, {"id": g["id"], "kind": "read", "prop": prop, "spot": "wall", "text3d": g["text"], "label": f"read the {prop}",
                "pages": [f"[i]{esc(g['location'])}, {esc(g.get('style', 'scratched'))}:[/i]\n\n{esc(g['text'])}"]})
    for j, p in enumerate(T["potion_labels"]):
        room = "potion-lab" if j < 20 else ("greenhouse" if j < 25 else None)
        if room:
            add(room, {"id": p["id"], "kind": "read", "prop": "jar", "spot": "surface", "text3d": p["name"], "tint": [rng.random() * 0.7 + 0.2, rng.random() * 0.6 + 0.2, rng.random() * 0.7 + 0.2],
                       "label": f"read the jar's label", "pages": [f"[b]{esc(p['name'])}[/b]\n[i]{esc(p['kind'])}[/i]\n\n{esc(p['label'])}\n\n[i]{esc(p['note'])}[/i]"]})
    for j, t in enumerate(TEA[:14]):
        room = ["circle", "dining-hall", "circle", "dining-hall", "library", "garden", "greenhouse"][j % 7]
        add(room, {"id": t["id"], "kind": "read", "prop": "tin", "spot": "surface", "text3d": t["name"], "label": "read the tea tin",
                   "pages": [f"[b]{esc(t['name'])}[/b]\n[i]For when you feel {esc(t['mood'])}.[/i]\n\n{esc(t['tasting_note'])}\n\n[i]{esc(t['brew_note'])}[/i]"]})
    for j, r in enumerate(recipes):
        room = {"potion": "potion-lab", "tea": "dining-hall", "baking": "dining-hall", "meal": "dining-hall"}.get(r["type"], "dining-hall")
        if sum(1 for x in rooms[room] if x["id"].startswith("recipe_")) >= 8:
            continue
        ing = "\n".join("• " + esc(i if isinstance(i, str) else i.get("name", "")) for i in r["ingredients"])
        stp = "\n".join(f"{k + 1}. {esc(s)}" for k, s in enumerate(r["steps"]))
        add(room, {"id": "recipe_" + r["id"], "kind": "read", "prop": "note", "spot": "surface", "label": "read the recipe card",
                   "pages": [f"[b]{esc(r['name'])}[/b]\n[i]{esc(r.get('flavour', ''))}[/i]\n\n{ing}\n\n{stp}"], "journal": f"Found a recipe: {r['name']}."})
    for j, h in enumerate(herbs):
        room = "greenhouse" if j < 8 else ("garden" if j < 14 else ("potion-lab" if j < 17 else None))
        if room:
            body = f"[b]{esc(h['name'])}[/b], [i]{esc(h['latin'])}[/i]\n\n{esc(h['look'])}\n\n[i]As tea:[/i] {esc(h.get('tea', ''))}"
            add(room, {"id": "herb_" + h["id"], "kind": "read", "prop": "frame", "spot": "wall", "text3d": h["name"], "label": "look at the pressed plant",
                       "pages": [body], "tint": [0.25 + rng.random() * 0.2, 0.4 + rng.random() * 0.2, 0.18]})
    bplaces = {"garden": 5, "greenhouse": 3, "library": 3, "observatory": 2, "circle": 1, "entrance-hall": 2, "dining-hall": 2}
    bk = 0
    for room, n in bplaces.items():
        for _ in range(n):
            c = beasts[bk]
            bk += 1
            habits = " ".join(esc(x) for x in c.get("habits", [])[:3])
            add(room, {"id": "beast_" + c["id"], "kind": "read", "prop": "note", "spot": "surface", "label": "read the field note",
                       "pages": [f"[i]A page torn from someone's field journal.[/i]\n\n[b]{esc(c['name'])}[/b] ({esc(c.get('kind', ''))})\n\n{esc(c.get('habitat', ''))}\n\n{habits}\n\n[i]Befriending:[/i] {esc(c.get('befriending', ''))}"],
                       "journal": f"Read about the {c['name']}."})
    splaces = {"observatory": 10, "library": 2, "circle": 1}
    sk = 0
    for room, n in splaces.items():
        for _ in range(n):
            c = stars[sk]
            sk += 1
            add(room, {"id": "star_" + c["id"], "kind": "read", "prop": "chart", "spot": "wall", "text3d": c["name"], "label": f"look at the star chart",
                       "pages": [f"[b]{esc(c['name'])}[/b]\n[i]{esc(c['meaning'])}. {esc(c['season'])}, {esc(c['months'])}.[/i]\n\n{esc(c['story'])}"],
                       "journal": f"Learned the constellation {c['name']}."})
    # notes and letters from the castle: the rest of the room's room after everything above
    notes = T["notes_and_letters"][:]
    rng.shuffle(notes)
    for j, n in enumerate(notes):
        room = ROOMS[j % len(ROOMS)]
        add(room, {"id": n["id"], "kind": "read", "prop": ["note", "letter", "tent"][j % 3], "spot": "surface",
                   "label": ["read the note", "read the letter", "read the folded card"][j % 3], "pages": [page_note(n)]})
    titles = T["book_titles"][:]
    rng.shuffle(titles)
    for j, b in enumerate(titles):
        room = "library" if j % 3 else ROOMS[(j // 3) % len(ROOMS)]
        if room == "library" and j > 150:
            continue
        add(room, {"id": b["id"], "kind": "read", "prop": "books" if j % 5 == 0 else "book", "spot": "surface" if j % 5 else "floor",
                   "label": "look at the book" if j % 5 else "look at the stack of books", "sound": "book_close.ogg",
                   "pages": [f"[b]{esc(b['title'])}[/b]\n[i]{esc(b['author'])}[/i]\n\n{esc(b['blurb'])}"]})

    # ---- the curio shelf at home, on the free stretch of wall by the desk (bearings 19 to 33 degrees)
    th = math.radians(26.0)
    a = math.pi / 2 - th
    z = 2.25 - 0.17
    rooms["circle"].insert(0, {"id": "curio_shelf", "kind": "shelf", "shelf": True, "label": "",
                               "at": [round(1.36 + z * math.cos(a), 3), 1.05, round(1.2 - z * math.sin(a), 3), round(math.atan2(-math.cos(a), math.sin(a)), 4)]})

    new_rooms(rooms, caps)
    add_tales(rooms, caps)
    thin(rooms, caps)

    # what makes a room itself comes before the castle's general paper
    def rank(it):
        if it["kind"] in ("secret", "magic", "charm", "tarot", "shelf", "tale"):
            return 0
        if it.get("prop") in ("jar", "frame", "chart", "tin", "portrait") or it["id"].startswith(("recipe_", "beast_", "book_")):
            return 1
        if it["kind"] == "curio" or it.get("prop") in ("plaque", "sign"):
            return 2
        return 3
    for room in rooms:
        rooms[room].sort(key=rank)

    # the tower room is small: its own working magic and a reading first, then only a few of its secrets
    def circle_rank(it):
        if it["kind"] == "shelf":
            return 0
        if it["kind"] in ("magic", "tarot", "tale"):
            return 1
        if it["id"] in ("chain_home", "charm_circle") or it["id"].startswith("riddle_"):
            return 2
        return 3
    secs = [it for it in rooms["circle"] if it["kind"] == "secret" and not it["id"].startswith(("chain_", "riddle_"))]
    drop = {it["id"] for it in secs[1:4]} | {it["id"] for it in secs[5:]}
    rooms["circle"] = sorted([it for it in rooms["circle"] if it["id"] not in drop], key=circle_rank)

    # a room with almost no wall to hang things on (the greenhouse is glass): what would hang stands or lies instead
    for room, items in rooms.items():
        if caps[room].get("wall", 0) >= 5:
            continue
        for it in items:
            if it["kind"] == "secret":
                if it["mech"] in ("panel", "stone"):
                    it["mech"] = "drawer"
                for st in it["steps"]:
                    if st.get("spot") == "wall":
                        st["spot"] = "surface"
                        if st.get("prop") == "knob":
                            st["prop"] = "wren"
            elif it.get("spot") == "wall":
                it["spot"] = "surface"
                if it["prop"] in ("plaque", "sign", "frame", "chart", "portrait"):
                    it["prop"] = "tent"
                elif it["prop"] == "chime":
                    pass

    # paper never lies on the floor: it would look like litter
    for room, items in rooms.items():
        for it in items:
            if it.get("prop") in ("note", "letter", "tent", "openbook", "deck", "scroll", "quill", "teacup", "inkwell", "compass", "jar", "tin") and it.get("spot") == "surface":
                it["spot"] = "surface_only"
            for st in it.get("steps", []):
                if st.get("prop") == "note":
                    st["spot"] = "pinned"        # a clue is pinned up where there is wall, else laid down
                elif st.get("prop") == "tin" and st.get("spot") == "surface":
                    st["spot"] = "surface_only"
            if it.get("prop") == "note" and room in ("library", "observatory", "potion-lab", "entrance-hall", "dining-hall") and zlib.crc32(it["id"].encode()) % 3 == 0:
                it["spot"] = "pinned"

    # trim each room to its places: what does not fit is left out, from the end of the list (the most plentiful kinds)
    out = {}
    for room, items in rooms.items():
        cap = dict(caps[room])
        keep = []
        for it in items:
            need = {"surface": 0, "wall": 0, "floor": 0, "surface_only": 0, "pinned": 0}
            if it.get("at") is not None or it["kind"] == "shelf":
                keep.append(it)
                continue
            if it["kind"] == "secret":
                for st in it["steps"]:
                    if not st.get("on_mech"):
                        need[st.get("spot", "surface")] += 1
                need["wall" if it["mech"] in ("panel", "stone") else "surface"] += 1
            else:
                need[it.get("spot", "surface")] += 1
            # a surface thing may lie on the floor's edge; a floor thing on a surface
            fits = True
            take = dict(cap)
            for k, v in need.items():
                for _ in range(v):
                    order = {"surface": ["surface"], "floor": ["floor"], "wall": ["wall"], "surface_only": ["surface"], "pinned": ["wall", "surface"]}[k]
                    for o in order:
                        if take.get(o, 0) > 0:
                            take[o] -= 1
                            break
                    else:
                        fits = False
            if fits:
                cap = take
                keep.append(it)
        out[room] = keep
        kinds = {}
        for it in keep:
            kinds[it["kind"]] = kinds.get(it["kind"], 0) + 1
        print(f"{room}: {len(keep)} of {len(items)} placed {kinds}  places left {cap}")
    OUT.write_text(json.dumps({"rooms": out}, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print("wrote", OUT.relative_to(ROOT), OUT.stat().st_size // 1024, "KB")
    write_review(out)


def write_review(out):
    """docs/discoveries_review.json: every thing that was in a room, with its verdict and reason (one line each);
    docs/discoveries_m4.md: the short version, room by room"""
    placed = {it["id"] for items in out.values() for it in items}
    for r in REVIEW:
        if r["verdict"] == "keep" and r["id"] not in placed:
            r["verdict"], r["why"] = "cut", "no room for it in this room (" + r["why"] + ")"
    (ROOT / "docs/discoveries_review.json").write_text(json.dumps(REVIEW, ensure_ascii=False, indent=0), encoding="utf-8")
    rooms = []
    for r in REVIEW:
        if r["room"] not in rooms:
            rooms.append(r["room"])
    before = len(REVIEW)
    after = sum(1 for r in REVIEW if r["verdict"] == "keep")
    lines = ["# Discoveries, milestone 4: fewer, better (FWI-326)", "",
             f"Generated by scripts/godot/make_discoveries.py. Every one of the {before} things that were placed, with its verdict and one line of",
             "reason, is in docs/discoveries_review.json. Here: what each room keeps, and why the rest went.", "",
             f"**The generator offered {before} things (the rooms had space for 1,022 of them, PR #189). Now {after}.**", "", "| Room | Offered before | Kept |", "|---|---|---|"]
    for room in rooms:
        rs = [r for r in REVIEW if r["room"] == room]
        lines.append(f"| {room} | {len(rs)} | {sum(1 for r in rs if r['verdict'] == 'keep')} |")
    lines += ["", "## Why things were cut", ""]
    whys = {}
    for r in REVIEW:
        if r["verdict"] == "cut":
            k = re.sub(r"\d+", "N", r["why"])
            whys[k] = whys.get(k, 0) + 1
    for k, n in sorted(whys.items(), key=lambda x: -x[1]):
        lines.append(f"- {n} x {k}")
    lines += ["", "## What each room keeps", ""]
    for room in rooms:
        lines.append(f"### {room}")
        if room in CURATE:
            lines.append(f"_{CURATE[room]['why']}_")
        for r in REVIEW:
            if r["room"] == room and r["verdict"] == "keep":
                lines.append(f"- `{r['id']}` {r['what']}: {r['why']}")
        lines.append("")
    (ROOT / "docs/discoveries_m4.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"review: {before} -> {after}")


if __name__ == "__main__":
    main()
