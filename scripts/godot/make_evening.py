"""Writes godot/CircleRoom/data/evening.json: the evening rituals with Elenwë and Juniper (scripts/evening*.gd).

    python scripts/godot/make_evening.py            write it
    python scripts/godot/make_evening.py --check    exit 1 if the file on disk is out of date

The bedtime stories are read from the library's own books in books/ (their real pages, cut into lines that fit the
screen). Everything else they say is written here. House rules (bible §19, prompt.md §7): short lines, Elenwë softly
old-fashioned and warm first, Juniper quick and bright; fond and flirty at most, never sexual; and both care about
the life you have outside the tower.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "godot/CircleRoom/data/evening.json"
MAX = 230          # characters in one shown line of a book

# ------------------------------------------------------------------ the bedtime shelf
# id, file, who reads it, how it is read ("chapter": one page a night with a bookmark; "pages": two or three pages)
SHELF = [
    ("tide", "02_the_tide_and_the_teacup.md", "elenwe", "pages"),
    ("lantern", "06_the_lantern_keepers_daughter.md", "elenwe", "chapter"),
    ("lighthouse", "25_the_lighthouse_girl.md", "juniper", "chapter"),
    ("rhymes", "37_nursery_rhymes_of_the_forest_elves.md", "elenwe", "pages"),
    ("comforts", "23_the_book_of_small_comforts.md", "juniper", "pages"),
]


def _clean(s: str) -> str:
    s = re.sub(r"\*\*(.+?)\*\*", r"\1", s)
    s = re.sub(r"(?<!\w)\*(.+?)\*(?!\w)", r"\1", s)
    s = s.replace("*", "").strip()
    return re.sub(r"\s+", " ", s)


def _cut(para: str) -> list:
    """A paragraph as lines short enough for the subtitle: whole sentences where it can."""
    if len(para) <= MAX:
        return [para]
    out, cur = [], ""
    for sent in re.split(r"(?<=[.!?…])\s+(?=[A-Z\"'“‘(])", para):
        if cur and len(cur) + 1 + len(sent) > MAX:
            out.append(cur)
            cur = sent
        else:
            cur = (cur + " " + sent).strip()
    if cur:
        out.append(cur)
    return out


def book(file: str) -> dict:
    text = (ROOT / "books" / file).read_text(encoding="utf-8")
    title = text.splitlines()[0].lstrip("# ").strip()
    pages = []
    for chunk in re.split(r"^--- page \d+ ---\s*$", text, flags=re.M)[1:]:
        head, lines = "", []
        for raw in chunk.strip().split("\n\n"):
            raw = raw.strip()
            if not raw or raw.startswith("Location:"):
                continue
            # verse keeps its line breaks as " / "
            para = " / ".join(_clean(x) for x in raw.splitlines() if x.strip()) if raw.count("\n") and raw.lstrip().startswith("*") else _clean(raw)
            if not head and raw.startswith("**") and raw.endswith("**"):
                head = para
                continue
            if para:
                lines.extend(_cut(para))
        if lines:
            pages.append({"head": head, "lines": lines})
    return {"title": title, "pages": pages}


STORY = {
    "pick": {
        "elenwe": ["Choose, then. I have read every one of these to someone, and I should like to read one to you.",
                   "Which shall it be tonight? Take your time. The candles are in no hurry."],
        "juniper": ["Ooh, story time! Pick a good one. Pick MY one. No pressure.",
                    "Books! In bed! This is the best part of the whole day. Choose!"],
    },
    "intoBed": [["elenwe", "Into bed first. Stories told standing up never end well."],
                ["juniper", "Covers up to your chin! Those are the rules! I just made them!"]],
    "open": {
        "tide": [["elenwe", "The Tide and the Teacup. Fables for first-years. I read it to you in a softer voice than they ever got."]],
        "lantern": [["elenwe", "Mara and her lighthouse. My favourite. I have read it forty times, and I shall be glad of forty-one."],
                    ["juniper", "She cries at chapter twelve. Every time. I'm just warning you."]],
        "lighthouse": [["juniper", "The Lighthouse Girl! Somebody hid it under a stone in the window seat. I do the voices. All of them."],
                       ["elenwe", "She does. The wind has a voice. Brace yourself."]],
        "rhymes": [["elenwe", "These are the songs I fell asleep to, a long, long time ago. I'll sing them low."],
                   ["juniper", "Shh. Shh! She sings. Nobody move."]],
        "comforts": [["juniper", "Small spells! Warm feet, dry socks, quiet nights. We should try one after. Real magic, tiny size."]],
    },
    "begin": {"chapter": "We had reached {head}.", "first": "From the beginning, then."},
    "aside": {
        "elenwe": ["(She tucks the quilt back over your shoulder without missing a word.)", "Mm. I like this part.",
                   "(Her thumb smooths the page flat. She glances at you, and goes on.)", "Are you comfortable? Good. Onward."],
        "juniper": ["Oh no. Oh no, I know what happens.", "(Juniper wriggles closer, chin on your shoulder, listening.)",
                    "Wait, wait, read that bit again. ...Okay. Okay, go on.", "I would have punched the sea. Just saying."],
    },
    "turn": ["(A page turns, soft as a breath.)", "(The candle leans; the page turns.)"],
    "end": {
        "elenwe": ["And there I shall mark our place. Tomorrow, the next page.", "That is enough for one night. The rest will keep."],
        "juniper": ["Bookmark! Ribbon in, book shut. Cliffhanger! I love cliffhangers. I hate cliffhangers.", "And THAT'S where we stop. Tomorrow you get more. If you're good. You're always good."],
    },
    "ask": [["Another page, please", "more"], ["Just listen to them breathe a while", "quiet"], ["(close your eyes)", "sleep"]],
    "quiet": [["elenwe", "(She sets the book on the quilt and rests her hand over yours.)"],
              ["juniper", "(Juniper hums one note, very low, and stops, pleased with it.)"]],
    "asleep": {"elenwe": ["Sleep, meleth. I'll keep the place.", "Goodnight, dear heart. The book will still be here."],
               "juniper": ["Night night. I'm not moving. You're very warm. This is my home now.", "(She whispers) Out like a candle. Goodnight, sleepyhead."]},
    "small": [["juniper", "Okay, we're doing it. Wiggle your toes three times."], ["elenwe", "Calor, small and steady. Under the blanket, mind."],
              ["juniper", "...Is it working? Mine's working. My toes are toasty."], ["elenwe", "Mine too. Though that may be Juniper's feet."]],
    "done": ["You finished it. All of it. Look at us, a reading society.", "The last page. I always feel a little sorry, and then I start again."],
}

# ------------------------------------------------------------------ brewing with Juniper
TEA = {
    "blends": [
        {"id": "moonleaf", "name": "Moonleaf green", "hot": [74, 82], "steep": [2.0, 3.0], "likes": "honey",
         "about": "Moonleaf. Gentle. Too hot and it sulks and goes bitter. Like a cat, but a leaf."},
        {"id": "harbour", "name": "Harbour black", "hot": [92, 100], "steep": [3.5, 5.0], "likes": "milk",
         "about": "Harbour black! Strong enough to stand a spoon in. Fisherfolk drink it before dawn."},
        {"id": "hush", "name": "Hush (chamomile and lavender)", "hot": [88, 98], "steep": [5.0, 7.0], "likes": "honey",
         "about": "Hush. My bedtime blend. Long steep, soft flowers. You'll be asleep in a cup and a half."},
        {"id": "ember", "name": "Ember rooibos (Juniper's own)", "hot": [94, 100], "steep": [5.0, 8.0], "likes": "lemon",
         "about": "My own! Rooibos, orange peel, one secret thing. It's cinnamon. Don't tell anyone."},
    ],
    "start": [["juniper", "You want to brew? With me? Okay, apron on. Metaphorical apron. Pick the leaves!"],
              ["juniper", "Brewing lesson! I'm a very good teacher. I've only flooded the kitchen twice."]],
    "kettle": {"how": "Warm the water. Watch the steam, and press E to lift the kettle off when it's right.",
               "low": ["Bit cool! The leaves are still asleep in there. Wake up, leaves!", "Shy water. Next time, a little longer."],
               "good": ["Ooh. Perfect. You can hear it, right? That little sigh? That's the good sound.", "Right on the nose! You have kettle hands!"],
               "high": ["Whoa, it's ROARING. That's fine. The leaves are tough. Mostly.", "Little hot! The leaves are a bit cross now. They'll forgive you."]},
    "steep": {"how": "Now steep. The colour deepens. Press E to lift the leaves out.",
              "low": ["Pale! Like tea that's seen a ghost.", "Quick dip! Very polite. Not much flavour, but very polite."],
              "good": ["Look at that colour. That's the colour of a good day.", "Exactly right. I might cry. I'm not crying."],
              "high": ["Strong! Hair on its chest. We'll call it bold.", "Long soak! It's practically soup. Brave soup."]},
    "add": {"title": "Something in it?", "options": [["A spoon of honey", "honey"], ["A splash of milk", "milk"], ["A slice of lemon", "lemon"], ["Just as it is", "none"]],
            "right": "Yes! That's exactly what it wanted. How did you KNOW?",
            "fine": "Ooh, unusual. I respect it. Tea is a free country.",
            "none": "Plain. Honest. I like a tea that isn't hiding anything."},
    "verdict": [
        ["Okay, it's... a learning cup. I'm drinking it anyway, because you made it. Mm! Character!",
         "Hm. Hmm. It's a tea that's still figuring itself out. Like me at nineteen."],
        ["Not bad at all! A respectable cup. Mother Hesketh would nod at it. She doesn't nod at anything.",
         "Good! Warm, honest, a little wobbly. My favourite kind of everything."],
        ["Oh, that's lovely. You've done this before. Have you been brewing behind my back?",
         "Really good. I'm going to make you do this every night. That's not a threat, it's a promise."],
        ["...Oh. Oh, this is perfect. I'm putting your name on the kettle. It lives here now.",
         "That is the best cup anyone's made me in this tower. Don't tell Elenwë. She'll want lessons."],
    ],
    "card": "Brewed by you, graded by Juniper Wren, tea mage\n\n{blend}\n\n{stars}\n\nWater {hot} °C   ·   steeped {steep} minutes   ·   {add}",
    "share": [["elenwe", "(Elenwë drifts over, takes a sip from your cup, and closes her eyes.) Oh. You made this? I'm keeping you."],
              ["elenwe", "(She steals a sip.) Mm. It tastes like someone took care. That is the whole secret, you know."]],
    "outside": [["juniper", "You should make this for someone out there, too. A friend. Tea's better when you hand it to somebody."],
                ["juniper", "Next time you're out in the world and someone looks tired, make them a cup. Tell them a tea mage taught you."]],
}

# ------------------------------------------------------------------ the observatory balcony
BALCONY = {
    "go": [["elenwe", "Come up to the balcony with us. The sky is clear, and I have been saving it."],
           ["juniper", "Coats! Scarves! Cocoa! We're going UP!"]],
    "climb": "(Up the observatory stair, past the sleeping telescope, out through the little door onto the balcony.)",
    "arrive": [["juniper", "Oh, look at it. Look at ALL of it."],
               ["elenwe", "There. Every star the castle has a name for. Look around, and tell me which ones you find."]],
    "how": "Look around the sky. When a constellation is in the middle of your view, it lights up. E to hear about it, Q when you have seen enough.",
    "cons": {
        "the Heron": [["elenwe", "The Heron. She stands in the shallows of the sky all year and never once gets bored."],
                      ["juniper", "She's waiting for a fish. For about a thousand years. Respect the patience."]],
        "the Kettle": [["juniper", "THE KETTLE. My constellation. The handle, the spout, and that one's the steam!"],
                       ["elenwe", "Sailors steered by it before anyone thought to call it a kettle. Juniper renamed it."]],
        "the Lantern": [["elenwe", "The Lantern. Hung for anyone still on the road home. My mother pointed it out to me."],
                        ["juniper", "Which means you can't really get lost. You just look up."]],
        "the Teacup": [["juniper", "The Teacup! Tipped over, see? Spilling the Milky Way. Someone was careless."],
                       ["elenwe", "That someone was you, in the old story you tell."]],
        "the Owl": [["elenwe", "The Owl. She watches over the ones who cannot sleep. Bartleby thinks she is a relation."],
                    ["juniper", "She's got two bright eyes and one dim ear. Very dignified."]],
        "the Wren": [["juniper", "The little Wren, low by the sea! She's the castle's own. Wrenhaven, see?"],
                     ["elenwe", "Small, and always singing, and very hard to see unless you know to look. Rather like someone I know."]],
    },
    "found_all": [["elenwe", "All six. You have a good eye for the sky."], ["juniper", "Star-spotter! First class! I'll make you a badge. Out of a biscuit."]],
    "shawl": [["elenwe", "(Elenwë slips her shawl round your shoulders and leaves her arm there.) You were shivering. Don't argue."]],
    "cocoa": [["juniper", "(Juniper presses a warm mug into your hands.) Cocoa. Marshmallow on the left. That's the lucky side."]],
    "shooting": [["juniper", "THERE! Did you see it? A shooting star! Wish, wish, quick!"],
                 ["elenwe", "Quietly. Wishes said aloud get shy."]],
    "wishes": [["For tomorrow to be kind", "kind"], ["For someone out there who needs it more", "them"], ["For more nights like this", "more"], ["(keep it to yourself)", "secret"]],
    "replies": {
        "kind": [["elenwe", "Then I hope it is. And if it isn't, come and tell us, and we'll be kind to you instead."],
                 ["juniper", "Tomorrow, be nice! That's an order from the balcony."]],
        "them": [["elenwe", "That is a generous wish. Perhaps tomorrow, write to them. A wish likes a little help."],
                 ["juniper", "Aw. You gave it away. That's so you. Go on and check on them soon, okay?"]],
        "more": [["juniper", "Granted! By me! Unofficially! We'll come up whenever you like."],
                 ["elenwe", "There will be more. The sky is very patient, and so are we."]],
        "secret": [["juniper", "Ooh, a secret wish. Those work best."],
                   ["elenwe", "Keep it, then. I hope it comes to find you."]],
    },
    "day": [["elenwe", "Tell me something about your day out there. Something small. I like the small things best."]],
    "dayAnswers": [["It was a good day", "good"], ["It was a long one", "long"], ["I'd rather just be here", "here"]],
    "dayReplies": {
        "good": [["elenwe", "Then I'm glad. Hold onto it. Good days are worth keeping."], ["juniper", "Yay! Tell someone else too. Good news grows when you share it."]],
        "long": [["elenwe", "Then rest. You did enough. You always do more than you think."], ["juniper", "Long days get a big cocoa. That's the law. And an early night!"]],
        "here": [["elenwe", "Here is lovely. But don't forget the out-there, dear one. It needs you in it too."], ["juniper", "We're always here! The world out there's lucky to have you, though. Give it a wave tomorrow."]],
    },
    "home": [["juniper", "My nose has gone numb. Bed? Bed. Everyone into bed."],
             ["elenwe", "Come. We'll walk you down."]],
    "down": "(Down the stair together, the cold still on your cheeks, back to the warm room.)",
}

# ------------------------------------------------------------------ bath night (the Lantern Bath)
BATH = {
    "go": [["elenwe", "Bath night. The lanterns are lit and the water's been warming since supper."],
           ["juniper", "I'm bringing tea! And the duck! I'm in charge of the duck!"]],
    "down": "(Down the shell stair, towels over your arm, to the Lantern Bath.)",
    "salts": {"title": "Elenwë holds out three little jars of bath salts",
              "options": [["Lavender (soft violet)", "lavender"], ["Sea salt and kelp (green-blue)", "sea"], ["Rose and honey (pink)", "rose"]],
              "lines": {"lavender": [["elenwe", "Lavender. For sleep that comes easily."]],
                        "sea": [["elenwe", "The sea, then. It's good for aching shoulders and homesick hearts."]],
                        "rose": [["juniper", "Rose! It smells like a grandmother's garden. In the BEST way."]]}},
    "arrive": [["juniper", "(Juniper sits on the edge of the tub in her cardigan, rolls up her trousers and dangles her feet in.) Ahh. Okay. This is my favourite chair now."],
               ["elenwe", "In you get, when you're ready. I'll see to your hair, if you like, and nothing you'd rather I didn't."]],
    "boats": {"title": "Paper boats",
              "how": "Juniper folds a little paper boat. Write a worry on it, and let it float off.",
              "options": [["Work, or school", "work"], ["Someone I miss", "miss"], ["Feeling alone lately", "alone"], ["Just tired", "tired"], ["Write my own…", "type"], ["Nothing tonight", "none"]],
              "replies": {
                  "work": [["juniper", "Off it goes! Bye, work worry! You're not invited to bath night."], ["elenwe", "It'll be there in the morning, and so will you, rested. That's the better order."]],
                  "miss": [["elenwe", "Then perhaps tomorrow you might tell them so. People like to be missed out loud."], ["juniper", "A letter! Or a call! Little boats work better with a phone in them."]],
                  "alone": [["elenwe", "We're here, and we're glad of you. But you deserve people out there too, who can hold your hand for real."], ["juniper", "Find one person tomorrow and say hi. Just one. Tell me how it goes, okay? Promise?"]],
                  "tired": [["elenwe", "Then tonight you rest, and nobody asks anything more of you."], ["juniper", "Tired gets bubbles. Lots of bubbles. Doctor Juniper's orders."]],
                  "type": [["elenwe", "(She watches it float away.) There. It's lighter already, I think."], ["juniper", "And if it's still heavy tomorrow, tell a real person too. Worries hate being said out loud."]],
                  "none": [["juniper", "No worries! A clean boat! I'll fold it into a hat instead."], ["elenwe", "Good. Then just float a while."]]},
              "sink": "(The little boat drifts to the middle of the water, glows for a moment, and melts into light.)"},
    "duck": [["juniper", "Duck race! Mine's the yellow one. Yours is also the yellow one. There's only one duck."],
             ["elenwe", "(She blows gently and the duck sails toward you.) Your duck wins."]],
    "tea": [["juniper", "(She hands you a cup of Hush from the tray.) Bath tea. The best kind of tea. Sip, don't spill."]],
    "end": [["elenwe", "Towels by the fire. Then bed, warm and pink and sleepy."],
            ["juniper", "And socks! Warm socks! I'll fetch the fluffy ones!"]],
    "back": "(Wrapped in a towel and then a dressing gown, up the shell stair, back to the tower and the bed.)",
    "after": [["elenwe", "Into bed. You smell of the bath and you're half asleep already."], ["juniper", "Bed's warm! I've been warming it! Well, the hot water bottle has."]],
}

# ------------------------------------------------------------------ the menu, and when they offer
MENU = {
    "title": "An evening together",
    "options": [["A bedtime story, from the library", "story"], ["Stars from the observatory balcony", "balcony"],
                ["Bath night in the Lantern Bath", "bath"], ["Brew tea with Juniper", "tea"], ["Not tonight", None]],
    "offer": {"elenwe": ["It's getting dark. Shall we do something, the three of us? A story, the stars, a bath?"],
              "juniper": ["Evening plans! I have several! Story, stars, bath, TEA. Pick one. Pick tea."]},
    "notTonight": {"elenwe": "Another evening, then. There are a great many of them.", "juniper": "Okay! Tomorrow! I'm writing it on my hand."},
}


def build() -> dict:
    books = []
    for bid, file, reader, how in SHELF:
        b = book(file)
        b.update({"id": bid, "reader": reader, "how": how})
        books.append(b)
    return {"about": "Made by scripts/godot/make_evening.py; do not edit by hand.", "books": books, "story": STORY,
            "tea": TEA, "balcony": BALCONY, "bath": BATH, "menu": MENU}


def main() -> int:
    text = json.dumps(build(), ensure_ascii=False, indent=1) + "\n"
    if "--check" in sys.argv:
        same = OUT.exists() and OUT.read_text(encoding="utf-8") == text
        print("evening.json is " + ("up to date" if same else "out of date: run python scripts/godot/make_evening.py"))
        return 0 if same else 1
    OUT.write_text(text, encoding="utf-8")
    d = json.loads(text)
    print("wrote %s: %d books, %d pages" % (OUT.relative_to(ROOT), len(d["books"]), sum(len(b["pages"]) for b in d["books"])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
