"""Writes godot/CircleRoom/data/trinkets.json: the little collectibles (scripts/trinkets.gd). Run from scripts/godot/."""
import json, os
os.chdir(os.path.dirname(os.path.abspath(__file__)))
# (id, room, at, shape, color, title, label, pages, journal)
I = []
def add(id, room, at, shape, color, title, label, pages, journal, light=None):
    I.append({"id": id, "room": room, "at": at, "shape": shape, "color": color, "title": title, "label": label, "pages": pages, "journal": journal})

add("lamp_token", "entrance-hall", [9.8, 1.11, 11.0, 3.142], "coin", "#c8a050",
    "a lamplighter's brass token", "pick up the brass token",
    ["A brass token stamped with one small flame.\n\nOswin Pike drops one in the dish by the door for every lantern he lights, and gathers them up again at dawn. This one was missed. Somewhere in the castle, a lantern has been waiting for its turn."],
    "A lamplighter's token from the hall dish. I will give it back to Pike, or I will not.")
add("wren_spoon", "dining-hall", [11.5, 1.359, 6.8, 0.0], "spoon", "#c8c8c0",
    "a spoon with a wren on the handle", "pick up the little spoon",
    ["A small silver spoon, the handle worked into a wren with its head tucked under one wing.\n\nThe founders each had one. They are meant to be used for the first spoonful of the first soup of autumn, and then put away until the next. Nobody remembers who decided the rule. Everybody keeps it."],
    "A spoon with a wren on it, from the dining hall. First soup of autumn, apparently.")
add("rain_poems", "library", [3.4, 1.311, -0.9, 0.0], "book", "#4a5f78",
    "a slim book of rain poems", "open the slim blue book",
    ["[i]Rain Poems, copied out by hand[/i]\n\nThe cover is cloth, soft at the corners from being carried in a coat pocket. On the first page, in pencil: [i]Rowan Park, who has been told it is not a real poem if it rhymes with 'drizzle'.[/i]",
     "[i]It rained on Tuesday.\nIt rained on the clock and the stair,\nand the cat looked at the window\nas if it had been personally let down.\nI said, it will stop.\nIt did not stop.\nIt was a good afternoon.[/i]"],
    "Rowan's little book of rain poems. It was a good afternoon, apparently.")
add("star_log", "observatory", [-2.6, 0.95, -2.3, -1.446], "book", "#2c3558",
    "Felix's night log", "open the dark blue notebook",
    ["[i]Night log, Felix Moreau[/i]\n\nThe columns are neat for the first month and then become a drawing of a very tired owl. Bartleby does not appear to mind being drawn.",
     "[i]Clear to the west until eleven. Saw the Wren (the cluster, not the bird; the bird also).\nCloud by midnight. Made tea. The tea was better than the sky.\nNote: do not tell Headmaster Fenwright the telescope has a tea ring on it now.[/i]"],
    "Felix's night log. There is a tea ring on the page and an owl in the margin.")
add("fog_vial", "potion-lab", [0.1, 1.453, -2.4, 0.54], "vial", "#9fb8c8",
    "a corked vial of fog", "pick up the little vial",
    ["A corked vial, cold in the hand, with something pale and slow turning inside it. The label says [i]Fog, Tuesday, Cove side.[/i]\n\nHollis Brandt bottles a little each season to check that it still keeps secrets as well as it used to. It does. You find you do not want to shake it."],
    "A vial of Tuesday's fog. I have not opened it. It seems rude.")
add("seed_ledger", "greenhouse", [3.1, 0.935, 2.3, 2.356], "book", "#5c7040",
    "Reed's ledger of seeds", "open the green ledger",
    ["[i]Seeds, saved & sown[/i]  Tobiah Reed\n\nPage after page of small envelopes, each with a name, a year and a remark. [i]Foxglove. Do not plant by the path. Pip.[/i]  [i]Sweet pea. Planted too early. Planted again.[/i]",
     "[i]One packet, tied with twine, marked in capitals: DO NOT PLANT (SERIOUSLY).\n\nUnderneath, in a different hand: planted it anyway. Sorry. Lovely though.[/i]"],
    "The greenhouse seed ledger. There is a packet in it nobody is supposed to plant.")
add("receipt_card", "kitchen", [8.5, 0.94, 1.0, -1.571], "book", "#a45a3a",
    "Mother Hesketh's receipt book", "open the stained recipe book",
    ["[i]Receipts[/i]  M. Hesketh\n\nThe book is held shut with an elastic band that is also, plainly, a hair tie. Every page has a thumbprint of flour.",
     "[i]Rain soup. Take whatever the garden is sorry about and put it in a pot. Add butter until it forgives you. Salt. Wait.\n\nFor a bad day: toast, cut in strips, with the good jam. Not the second-best jam. Everyone will know.[/i]"],
    "Mother Hesketh's receipt book. I am keeping the bad-day recipe somewhere I can find it.")
add("odd_mitten", "laundry", [2.7, 0.72, 1.0, -1.571], "mitten", "#b0485a",
    "a single red mitten", "pick up the red mitten",
    ["One red mitten, knitted, with a small darn in the thumb.\n\nGreta Lindqvist has a drawer of these, no two of them from the same pair. She says they come back eventually, or they go somewhere better. The drawer is labelled [i]Waiting.[/i]"],
    "A lone red mitten from the laundry. I have put it on the Waiting list, in my head.")
add("peppermint_tin", "infirmary", [7.3, 0.6, 1.3, 0.0], "tin", "#c8d0cc",
    "Matron Vane's peppermint tin", "pick up the small tin",
    ["A flat tin with a picture of a lighthouse. Inside are four peppermints and a folded note: [i]For the brave ones. Also the ones who are not.[/i]\n\nMatron Perpetua Vane gives them out after any visit, whatever the reason. She has never been seen eating one herself."],
    "A peppermint tin from the infirmary. For the brave ones, and the ones who are not.")
add("wren_postmark", "post-room", [3.4, 1.0, 1.9, 1.571], "stamp", "#7a5030",
    "the wren postmark", "pick up the brass stamp",
    ["A brass hand-stamp with a wooden knob. Pressed on a scrap beside it, in blue ink: a wren in a circle, and the words [i]WREN'S POINT, DELIVERED BY HAND.[/i]\n\nRuth Abernathy says every letter that leaves the castle gets one, so that anywhere in the world a person can tell it came from somewhere with rain."],
    "The post room's wren stamp. Every letter from here gets one.")
add("glass_float", "boathouse", [0.9, 1.24, 3.1, 2.897], "float", "#58a8a0",
    "a green glass float", "pick up the glass float",
    ["A round glass float the colour of sea-water in the shallows, still bound in a little net. It came loose from somebody's line a long way from here and drifted in.\n\nIver Holm keeps the ones that arrive whole. He says this one has been round the world twice and is mostly just glad to sit still."],
    "A green glass float from the boathouse. It has been round the world and wants to sit.")
add("cove_shell", "cove-hut", [3.7, 1.0, 0.9, 0.0], "shell", "#e6d4c0",
    "a tide-polished shell", "pick up the pale shell",
    ["A pale shell worn smooth by a great many tides, with a hole in the middle that Jory Penhallow says is for listening to.\n\nHold it up and you hear the sea. Hold it up again and, if the crab-pots are good, you hear Jory humming back."],
    "A tide-polished shell from the cove hut. I held it to my ear. Somebody was humming.")
add("spare_spectacles", "headmaster-office", [4.35, 0.82, 1.35, 0.0], "spectacles", "#b88a48",
    "the headmaster's spare spectacles", "pick up the spectacles",
    ["A pair of round spectacles, one arm mended with thread.\n\nHeadmaster Aldous Fenwright keeps spares in every room he visits, and consequently has never once been wearing a pair. They are always on the shelf behind him, thinking of him fondly."],
    "The Headmaster's spare spectacles. He has spares everywhere and never has a pair on.")
add("bell_thimble", "bell-gallery", [12.9, 1.2, 0.1, 0.0], "bell", "#c89a48",
    "a bell the size of a thimble", "pick up the tiny bell",
    ["A tiny brass bell with a clapper of braided thread. It rings once when you turn it over, and the sound is gone before you can say where from.\n\nLark Ambrose cast it from the leftover metal when the big bell was recast, and hangs it on whoever has had a hard week. It is the only bell in the gallery that is not on a schedule."],
    "A thimble-sized bell from the bell gallery. It is for people who have had a hard week.")

WHERE = {"entrance-hall": "the Entrance Hall", "dining-hall": "the Dining Hall", "library": "the Library", "observatory": "the Observatory",
         "potion-lab": "the Potion Lab", "greenhouse": "the Greenhouse", "kitchen": "the Kitchen", "laundry": "the Laundry",
         "infirmary": "the Infirmary", "post-room": "the Post Room", "boathouse": "the Boathouse", "cove-hut": "the Cove Hut",
         "headmaster-office": "the Headmaster's Office", "bell-gallery": "the Bell Gallery"}
for i in I:
    i["where"] = WHERE[i["room"]]
json.dump({"schema_version": 1, "note": "Little collectibles to find and keep, placed on surfaces baked in data/discover_spots/<room>.json. Read by scripts/trinkets.gd. Made by scripts/godot/make_trinkets.py: about one a room, sparingly.", "items": I},
          open('../../godot/CircleRoom/data/trinkets.json', 'w'), indent=1, ensure_ascii=False)
print(len(I))
