#!/usr/bin/env python3
"""Writes godot/CircleRoom/data/corvain.json: Corvain's sockets (stand-ins), its optional interactables and its overheard talk.

Run:  python3 scripts/godot/make_corvain.py   (then:  godot --headless --path godot/CircleRoom res://scenes/corvain_check.tscn)

Sockets are named spots the alley builder places as Marker3D nodes called `socket_<id>`; until those exist the game uses the
stand-in positions below (a corkscrew: radius 14 m, 1.1 m down per 30 degrees, shops facing outward). Nothing here is required
of the player: every interactable is an optional choice, and every overheard talk may be walked away from.
"""
import json, math, os

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "godot", "CircleRoom", "data", "corvain.json")

# --- sockets: id -> (kind, step along the corkscrew in 30-degree steps, radius offset, height offset)
SOCKETS = [
    ("rail_wand", "scaffold", 1, 0.0), ("roof_cloak", "scaffold", 2, 0.0), ("lamp_upper", "lantern", 2.5, -1.0),
    ("sign_wand", "sign", 1, 1.5), ("window_cauldron", "window", 3, 1.0), ("window_cloak", "window", 4, 1.0),
    ("awning_bakery", "stall", 4.5, 0.5), ("box_inn", "window", 6, 1.0), ("cat_inn", "perch", 6, 0.0),
    ("kid_square", "street", 5, -1.0), ("busker_corner", "street", 7, -1.0), ("tea_table", "stall", 8, 0.5),
    ("board_square", "notice", 5.5, 1.0), ("puddle_steps", "ground", 9, -1.0), ("rope_bell", "mechanism", 11, 0.0),
    ("bench_pavilion", "seat", 12, 0.0), ("lamp_landing", "lantern", 9.5, -1.5), ("chimney_row", "roof", 7.5, 4.0), ("talk_gate", "talk", 1.5, -1.0),
    ("talk_stairs", "talk", 3.5, -1.0), ("talk_bakery", "talk", 4.8, -1.0), ("talk_inn", "talk", 6.5, -1.0),
    ("talk_pier", "talk", 11.5, -1.0), ("talk_market", "talk", 8.5, -1.0),
]

def pos(step, dr, dy):
    a = -math.radians(30 * step)      # down and to the right
    r = 14.0 + dr
    return [round(r * math.cos(a), 2), round(-1.1 * step + dy, 2), round(r * math.sin(a), 2)]

def mk(shape, color, text=""):
    m = {"shape": shape, "color": color}
    if text:
        m["text"] = text
    return m

# --- interactables. kind "choice": options leave a mark that stays; kind "play": it reacts and nothing is kept.
# `when`: optional {"hours": [a, b], "wet": true/false}. `journal`: a line for the journal the first time.
THINGS = [
    {"id": "rail_curl", "socket": "rail_wand", "kind": "choice", "prompt": "Look at the railing", "ask": "The carpenter has left the wand shop's balcony rail plain, and a chisel on the scaffold. A curl, perhaps?",
     "options": [
        {"label": "Leave it plain and honest", "line": "You pat the rail. It is a good rail.", "mark": mk("rail", "#8a6a45")},
        {"label": "One neat curl at the end", "line": "The chisel is lighter than it looks. A curl unrolls like a fern.", "mark": mk("curl", "#8a6a45", "single"), "journal": "Gave the wand shop's balcony rail one neat curl."},
        {"label": "A wild double spiral", "line": "You get a little carried away. A spiral, then another. The carpenter will have opinions.", "mark": mk("curl", "#8a6a45", "double"), "journal": "Carved a wild double spiral on the wand shop's balcony rail."}]},
    {"id": "roof_scales", "socket": "roof_cloak", "kind": "choice", "prompt": "Look at the roof tiles", "ask": "A basket of fish-scale roof tiles sits at the cloak shop's eave, three glazes to choose from.",
     "options": [
        {"label": "Sea-green", "line": "Green, like the harbour on a calm morning.", "mark": mk("scales", "#4f8f86")},
        {"label": "Rose clay", "line": "Rose clay. The seamstress will pretend not to notice, and notice.", "mark": mk("scales", "#b86f6a")},
        {"label": "Slate blue", "line": "Slate blue, to match the weather.", "mark": mk("scales", "#55688a"), "journal": "Chose slate blue tiles for the cloak shop's roof."}]},
    {"id": "wand_sign", "socket": "sign_wand", "kind": "choice", "prompt": "Look at the shop sign", "ask": "The wandmaker's sign hangs blank, a pot of paint beside the door. He says you may choose, if you promise not to ask him about the last one.",
     "options": [
        {"label": "\"Please do not wave anything\"", "line": "He reads it and laughs for rather a long time.", "mark": mk("sign", "#d9c9a0", "Please do not wave anything"), "journal": "Painted the wand shop's sign: Please do not wave anything."},
        {"label": "\"Wands, mostly\"", "line": "Honest. He nods slowly, as one who respects honesty.", "mark": mk("sign", "#d9c9a0", "Wands, mostly")},
        {"label": "\"Ask about the one that hums\"", "line": "From inside, something hums, as if it has been waiting for this.", "mark": mk("sign", "#d9c9a0", "Ask about the one that hums")}]},
    {"id": "inn_box", "socket": "box_inn", "kind": "choice", "prompt": "Look at the window box", "ask": "The innkeeper's window box is empty, and she has a tray of seedlings she cannot decide between.",
     "options": [
        {"label": "Lavender", "line": "Lavender. The whole inn will smell of calm by the weekend.", "mark": mk("windowbox", "#9a82c8", "lavender")},
        {"label": "Kitchen herbs", "line": "Thyme, sage, parsley. The soup of the day improves at once.", "mark": mk("windowbox", "#6fa05a", "herbs"), "journal": "Planted the inn's window box with kitchen herbs."},
        {"label": "Nothing, only a snail", "line": "A small snail is placed with great ceremony. It looks pleased.", "mark": mk("windowbox", "#6a5a48", "snail")}]},
    {"id": "alley_lamp", "socket": "lamp_upper", "kind": "choice", "prompt": "Look at the lantern", "when": {"hours": [17, 7]}, "ask": "The lamplighter's brass rod leans against the post. A jellyfish of light drifts in the glass bell, half asleep. You may choose which kind.",
     "options": [
        {"label": "A slow amber jelly", "line": "Amber, the colour of toast. It rises, sinks, rises, as if breathing.", "mark": mk("lantern", "#ffc16b")},
        {"label": "A sea-green jelly with long tails", "line": "Green, trailing thread-thin light that sways when you do.", "mark": mk("lantern", "#6fe0c8"), "journal": "Woke a sea-green jelly in the upper alley's lantern."},
        {"label": "A small moon-white jelly", "line": "Pale and steady, a coin of light turning over. The mist gathers to look.", "mark": mk("lantern", "#dfe8ff")}]},
    {"id": "bakery_awning", "socket": "awning_bakery", "kind": "choice", "prompt": "Look at the awning", "ask": "The baker has three rolls of canvas and no patience. \"Whichever you like, dear, the bread will not mind.\"",
     "options": [
        {"label": "Cream and rose stripes", "line": "Pretty, and a little like a cake.", "mark": mk("awning", "#e8c8c0")},
        {"label": "Blue and white", "line": "Sailor stripes. The gulls take it as an invitation.", "mark": mk("awning", "#7a9ac8")},
        {"label": "Sunset orange", "line": "Loud. The baker is delighted.", "mark": mk("awning", "#e2884a")}]},
    {"id": "landing_lamp", "socket": "lamp_landing", "kind": "choice", "prompt": "Look at the landing lantern", "ask": "A hanging lantern at the quarter landing. You could hang something from its hook.",
     "options": [
        {"label": "A string of shells", "line": "They knock together softly, like tiny wind chimes.", "mark": mk("charm", "#f0e6d6", "shells"), "journal": "Hung a string of shells from the landing lantern."},
        {"label": "A ribbon", "line": "A blue ribbon, tied in a bow that does not entirely hold.", "mark": mk("charm", "#4f6fbf", "ribbon")},
        {"label": "Nothing, it is fine", "line": "It looks complete as it is.", "mark": mk("charm", "#00000000", "none")}]},
    {"id": "notice_pin", "socket": "board_square", "kind": "choice", "prompt": "Read the noticeboard", "ask": "Notes, rumours, a lost sock. A pin and a blank card wait at the corner.",
     "read": ["LOST: one sock, left, striped. Reward: the other sock.", "Whoever keeps moving the harbour bench, please stop. It is very heavy.", "Night swimmers: the tide is not on your side. -- H. Master", "Choir practice cancelled. The choir is in the cellar and the cellar is damp."],
     "options": [
        {"label": "Pin: \"Thank you, Corvain\"", "line": "You pin it up. Within a minute someone has added a small heart.", "mark": mk("note", "#f2e8c4", "Thank you, Corvain"), "journal": "Pinned a thank-you on Corvain's noticeboard."},
        {"label": "Pin: \"Found: one sock\"", "line": "A kind of answer. The board approves.", "mark": mk("note", "#f2e8c4", "Found: one sock")},
        {"label": "Only read", "line": "You read them all again. The sock is still lost.", "mark": mk("note", "#00000000", "none")}]},
    {"id": "chimney_smoke", "socket": "chimney_row", "kind": "choice", "prompt": "Look up at the chimney", "ask": "The sweep has left a tin of powders on the chimney ledge, one for each trade. Which does this house burn?",
     "options": [
        {"label": "Violet, with sparks", "line": "A thread of violet unspools into the dusk and pops, twice, like a small joke.", "mark": mk("smoke", "#9a6ad8", "sparks"), "journal": "Turned a Corvain chimney's smoke violet, with sparks."},
        {"label": "Rose from the dye-vats", "line": "Pink as the inside of a shell. Someone downwind sneezes happily.", "mark": mk("smoke", "#e08ea0")},
        {"label": "Amber, like the inn", "line": "Amber, thick and lazy, smelling faintly of soup.", "mark": mk("smoke", "#e0a050")}]},
    # --- play: reacts, keeps nothing
    {"id": "cauldron_window", "socket": "window_cauldron", "kind": "play", "prompt": "Watch the cauldron", "lines": ["A small cauldron stirs itself behind the glass. A ladle waves hello.", "It bubbles pink, then green, then a polite grey. A sign says: Not for drinking.", "The ladle stirs the other way. The steam makes a small cat, then an even smaller one."]},
    {"id": "cloak_dance", "socket": "window_cloak", "kind": "play", "prompt": "Look at the cloak", "lines": ["A midnight cloak dances alone in the window, swirling to music only it can hear.", "It bows. You bow back. Nobody saw, you think.", "It tries a spin and catches on a hanger. It pretends this was part of it."]},
    {"id": "juggling_kid", "socket": "kid_square", "kind": "play", "prompt": "Watch the juggler", "lines": ["Four apples, a candle and a very serious expression. \"Do not talk, I'm at six.\"", "\"Throw me something!\" You do not, but the thought is enough: the apple loops back up.", "A tiny bow. \"Seven. Seven! Did you see seven?\""]},
    {"id": "busker_tune", "socket": "busker_corner", "kind": "play", "prompt": "Ask for a tune", "lines": ["A lazy, rocking tune, the kind boats keep time to.", "A quick bright one. Someone nearby starts to dance and pretends not to.", "A slow low tune for the rain, even though it is not raining."]},
    {"id": "tea_leaves", "socket": "tea_table", "kind": "play", "prompt": "Take a teacup", "lines": ["The leaves say: you will find something you were not looking for. They also say this to everyone.", "A circle, and a long leaf. \"A friend is nearer than you think,\" says the teller. She does not look at the door, deliberately.", "\"Hm,\" she says, and no more. She turns the cup so you cannot see."], "journal": "Had my tea leaves read in Corvain. They were vague."},
    {"id": "pavilion_bench", "socket": "bench_pavilion", "kind": "play", "prompt": "Sit and look out", "lines": ["The sea goes on and on. A gull walks past on business.", "The lighthouse light turns, slow as a thought.", "Rain on the roof, and you are dry. The pavilion was built well."], "dusk_line": "The lighthouse light comes on, one slow sweep at a time. It feels like being waved at."},
    {"id": "inn_cat", "socket": "cat_inn", "kind": "play", "prompt": "Pet the cat", "lines": ["The cat allows this. It also allows the sun, the breeze and the butter dish.", "A purr, like a small engine. One eye opens, judges you, closes.", "It rolls over, and you are expected to know what that means."]},
    {"id": "harbour_bell", "socket": "rope_bell", "kind": "play", "prompt": "Pull the bell rope", "lines": ["Dong. Somewhere out on the water a boat answers.", "Dong, dong. A gull startles, then reconsiders.", "The bell is wiser than you. It rings once and stops."]},
    {"id": "puddle", "socket": "puddle_steps", "kind": "play", "prompt": "Stamp in the puddle", "when": {"wet": True}, "lines": ["Splash. The sea-glass ripples go all the way to the wall.", "A small boy applauds from a doorway.", "The puddle holds a shop sign upside down, and for a moment so do you."]},
]

# --- overheard talk. Pairs of villagers stand at a talk socket. Walk by and you catch a line, linger and you hear the rest,
# step in and you may answer, or decide for someone ("take over"). Nothing is required and nobody waits.
def step(prompt, options):
    return {"prompt": prompt, "options": options}

TALKS = [
    {"id": "gate_gull", "socket": "talk_gate", "who": [["orla", "Orla"], ["dunn", "Dunstan"]], "hours": [6, 20], "wet": "any",
     "lines": [["orla", "That gull took a whole loaf off my cart this morning."], ["dunn", "That gull took a whole loaf off my cart *and* a fish off yours."], ["orla", "A dockside deal, then. I do not agree to it."], ["dunn", "Nobody asked the gull to sign."]],
     "step_in": step("Orla wants to know: do they chase it, or leave it a crust?", [
        {"label": "Leave it a crust", "say": "Maybe it only wants to be asked.", "answer": [["orla", "A crust. Ha. Fine. Once."], ["dunn", "Within a week it'll expect one daily."]], "journal": "Told Orla and Dunstan to leave the gull a crust."},
        {"label": "Chase it with a ladle", "say": "A ladle's just the thing.", "answer": [["dunn", "A ladle. I have three."], ["orla", "The gull will take them too."]]},
        {"label": "Decide for Orla: give it the loaf", "decides_for": "orla", "say": "It's only a loaf, Orla.", "answer": [["orla", "...Oh. It's only a loaf. You decided and I feel lighter."], ["dunn", "That's a first."]], "journal": "Decided for Orla: the gull keeps the loaf."}])},
    {"id": "stairs_tiles", "socket": "talk_stairs", "who": [["bram", "Bram"], ["wyn", "Wyn"]], "hours": [7, 18], "wet": "any",
     "lines": [["bram", "Every roof in this row is slate. I want one scale-green."], ["wyn", "You'll have to ask the cloak shop; I just lay what's delivered."], ["bram", "The cloak shop has rose tiles. Rose!"], ["wyn", "People like rose."]],
     "step_in": step("Bram would like another opinion: what colour should his own roof be?", [
        {"label": "Sea-green", "say": "Sea-green, to match the harbour.", "answer": [["bram", "Green. Green! Wyn, write it down."], ["wyn", "I'm laying it. You'll pay for the tiles."]]},
        {"label": "Leave it slate", "say": "Slate is handsome.", "answer": [["bram", "Handsome. I'll tell my wife."], ["wyn", "Your wife picked it."]]},
        {"label": "Decide for Bram: paint the door instead", "decides_for": "bram", "say": "Keep the roof, paint the door.", "answer": [["bram", "A door! A bright door, with a knocker. Yes."], ["wyn", "I'll stand well back."]], "journal": "Decided for Bram: a bright blue door instead of a green roof."}])},
    {"id": "bakery_bread", "socket": "talk_bakery", "who": [["pim", "Pim"], ["mrs", "Mrs. Harl"]], "hours": [5, 11], "wet": "any",
     "lines": [["pim", "Mrs. Harl, the sourdough has a face."], ["mrs", "Bread does not have a face, Pim."], ["pim", "It looks cross. Look. Two holes, one wrinkle."], ["mrs", "That is a crumb. Pim, give it a name and be done."]],
     "step_in": step("Pim is asking you to name the loaf.", [
        {"label": "Gregory", "say": "Gregory, I think.", "answer": [["pim", "Gregory! He looks pleased!"], ["mrs", "He looks like bread."]], "journal": "Named a cross-faced loaf Gregory, at Corvain's bakery."},
        {"label": "Sir Crumbs", "say": "Sir Crumbs of the Oven.", "answer": [["mrs", "Do not."], ["pim", "Sir Crumbs, he's knighted."]]},
        {"label": "Decide for Pim: give it a tiny hat", "decides_for": "pim", "say": "A tiny hat, Pim. Obviously.", "answer": [["pim", "A hat! Gregory needs a hat!"], ["mrs", "I will find a thimble. Then no more."]], "journal": "Decided for Pim: Gregory the loaf gets a tiny hat."}])},
    {"id": "inn_cat_debate", "socket": "talk_inn", "who": [["tess", "Tess"], ["ost", "Old Ost"]], "hours": [10, 23], "wet": "any",
     "lines": [["tess", "She's gone off again, the inn cat. Third time this week."], ["ost", "Down to the docks, to see the fish. She thinks they are hers."], ["tess", "They are not hers."], ["ost", "Try telling her. I did. She yawned."]],
     "step_in": step("Tess is stuck: bell on the cat's collar, or let her wander as she is?", [
        {"label": "A small bell", "say": "A tiny bell. You'd always know.", "answer": [["tess", "A bell. Oh, she'll hate it."], ["ost", "She'll hide it under the rug within a day."]]},
        {"label": "Let her wander", "say": "She seems to know the way back.", "answer": [["ost", "Hm. She does."], ["tess", "She always comes back for supper. Very well."]], "journal": "Told Tess to let the inn cat wander."},
        {"label": "Decide for Tess: save her a fish", "decides_for": "tess", "say": "Save her the first fish of the day.", "answer": [["tess", "A fish. Every morning. That's it, that's the plan."], ["ost", "You've made a rod for your own back."]], "journal": "Decided for Tess: the first fish of every day goes to the inn cat."}])},
    {"id": "market_tea", "socket": "talk_market", "who": [["quill", "Madame Quill"], ["fin", "Fin"]], "hours": [9, 20], "wet": "any",
     "lines": [["fin", "Madame Quill, my leaves say I'll meet a stranger. Again."], ["quill", "Everyone meets a stranger, Fin. It is the safest thing I say."], ["fin", "Mine had a tail."], ["quill", "...Then it was a cat. Or you have been to the docks."]],
     "step_in": step("Fin wants to know whether to believe it.", [
        {"label": "It was probably the cat", "say": "I'd say the cat.", "answer": [["quill", "A reasonable mind. Rare."], ["fin", "I liked the stranger version."]]},
        {"label": "Believe it, a bit", "say": "It never hurts to be ready.", "answer": [["fin", "A bit. I can do a bit."], ["quill", "That is how everything works."]], "journal": "Told Fin to believe his tea leaves, a bit."},
        {"label": "Decide for Fin: say hello to everyone", "decides_for": "fin", "say": "Say hello to everyone. One of them is the stranger.", "answer": [["fin", "Everyone. All day. Yes."], ["quill", "He will be exhausted by noon. Well done."]]}])},
    {"id": "pier_tide", "socket": "talk_pier", "who": [["hobb", "Harbour Master Hobb"], ["lark", "Lark"]], "hours": [16, 24], "wet": "any",
     "lines": [["lark", "The low tide's coming in strange tonight. The cave mouth showed."], ["hobb", "It does that when the moon is fat. Nobody goes in."], ["lark", "Nobody? There's a glow."], ["hobb", "There's always a glow. It is the tide pool. It is not for people."]],
     "step_in": step("Lark wonders whether to look. Hobb sighs.", [
        {"label": "Look from the rocks, no further", "say": "From the rocks, then. No further.", "answer": [["hobb", "The rocks. Good. That I can allow."], ["lark", "From the rocks. That counts."]], "journal": "Told Lark to look at the tide-pool glow only from the rocks."},
        {"label": "Leave it, it's polite", "say": "Some things are meant to glow alone.", "answer": [["hobb", "There is hope for this village yet."], ["lark", "Fine. I'll bring a flask and sit on the pier."]]},
        {"label": "Decide for Hobb: tell the story", "decides_for": "hobb", "say": "Tell her the story of the tide pool, Hobb.", "answer": [["hobb", "...You'd have me tell it. Very well. Sit, the tide is slow."], ["lark", "A story! At last."]], "journal": "Decided for Hobb: told Lark the story of the tide pool."}])},
]

def build():
    sockets = {}
    for sid, kind, st, dy in SOCKETS:
        sockets[sid] = {"kind": kind, "pos": pos(st, 0.0, dy), "stand_in": True}
    return {
        "about": "Corvain's interactables and overheard talk. Written by scripts/godot/make_corvain.py: edit the script, not this file. Sockets are stand-ins until the alley's Marker3D nodes (socket_<id>) exist; see docs/corvain_sockets.md.",
        "sockets": sockets, "things": THINGS, "talks": TALKS,
    }

if __name__ == "__main__":
    with open(OUT, "w") as f:
        json.dump(build(), f, indent=1, ensure_ascii=False)
        f.write("\n")
    print("wrote", os.path.normpath(OUT), len(THINGS), "things,", len(TALKS), "talks")
