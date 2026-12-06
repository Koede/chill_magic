#!/usr/bin/env python3
"""Overheard talk: what the castle's people say to each other when you are near and they have not seen you.

Writes godot/CircleRoom/data/overheard.json (read by scripts/overheard.gd). Run:  python3 scripts/godot/make_overheard.py

A talk belongs to one room and is only played when everyone in it is standing there at that hour and in that weather
(data/residents.json says who is where: the daily routine, the visits, the rainy-day moves). This script checks that,
so a talk nobody can ever hear is an error here and not a mystery in the game.

  room    the room's id (wing id, or "circle")
  who     the people in it, by id; each line says who speaks
  hours   [from, to) on the castle clock; to < from wraps past midnight
  rain    "any", "wet" (it rains) or "dry"
  kinds   optional: the sky kinds (clear, drizzle, rain, storm, fog, snow) it needs, over the rain rule
  lines   [[who, text], ...]; every talk is 3 to 6 lines, none longer than 150 characters

Nobody is asked to answer. Nothing is counted or listed; the game only remembers which talks you have heard, so the one
you have not heard comes first.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "godot/CircleRoom/data/overheard.json"
RES = ROOT / "godot/CircleRoom/data/residents.json"


def T(id, room, who, hours, lines, rain="any", kinds=None):
    t = {"id": id, "room": room, "who": who, "hours": hours, "rain": rain, "lines": lines}
    if kinds:
        t["kinds"] = kinds
    return t


TALKS = [
    # ------------------------------------------------------------------ the library
    T("lib_stains", "library", ["quist", "crane"], [6, 12], [
        ["quist", "That is the fourth page you've bled ink on this week, Ottilie."],
        ["crane", "Fifth. I counted. The first one was a good page."],
        ["quist", "Bring them to me. I'll bind the stains in as a feature."],
        ["crane", "Can you do that?"],
        ["quist", "I can call anything a feature. It's most of the trade."]]),
    T("lib_moist", "library", ["park", "crane"], [6, 11], [
        ["park", "Is 'moist' a bad word in a poem?"],
        ["crane", "Rowan, it is a bad word everywhere."],
        ["park", "Even about moss?"],
        ["crane", "...Moss gets a pass. Only moss."]]),
    T("lib_tower_card", "library", ["sandoval", "quist"], [6, 9], [
        ["sandoval", "If I draw the Tower again, I am going to take it personally."],
        ["quist", "It is a deck of seventy-eight cards, Priya. Not a verdict."],
        ["sandoval", "Four mornings running!"],
        ["quist", "Then the deck has a sense of humour. Have some tea."]]),
    T("lib_butter", "library", ["fenwright", "quist"], [12, 18], [
        ["fenwright", "Is that Mother Hesketh's recipe book? It smells of toast."],
        ["quist", "Its spine was mended with butter. Truly. Butter."],
        ["fenwright", "Wonderful. Don't fix the butter."],
        ["quist", "I wasn't going to. I was going to bind round it, with respect."]]),
    T("lib_draught", "library", ["fenwright", "crane"], [12, 18], [
        ["fenwright", "Miss Crane! Is the winter term treating you kindly?"],
        ["crane", "It's treating me to a draught, Headmaster."],
        ["fenwright", "Ah. That will be the founders' window. It is draughty out of respect."],
        ["crane", "...I'll move my chair."],
        ["fenwright", "Do. And leave the draught its dignity."]]),
    T("lib_spring", "library", ["ambrose", "quist"], [9, 11], [
        ["ambrose", "I came to borrow the book on clock springs."],
        ["quist", "Third shelf, grey cover."],
        ["ambrose", "I came to borrow it in November. I may have kept it."],
        ["quist", "Then it is on your windowsill, under the teacup."],
        ["ambrose", "...How could you possibly know that."],
        ["quist", "It is where everything is."]]),
    T("lib_borrow", "library", ["sandoval", "quist"], [19, 22], [
        ["sandoval", "I'm only borrowing it for the night."],
        ["quist", "You said that of the last four."],
        ["sandoval", "And I returned them! Five minutes late, each."],
        ["quist", "Five minutes of candle each. I keep a tally in wax."]]),
    T("lib_sonnet", "library", ["park", "quist"], [19, 22], [
        ["park", "I wrote a sonnet about a teacup."],
        ["quist", "Is it good?"],
        ["park", "It's very small."],
        ["quist", "Then it has the proper proportions. Read it to me."]]),
    T("lib_hiding", "library", ["ross", "thorne", "moreau"], [9, 19], [
        ["ross", "I'm not hiding. I'm reading with intent."],
        ["thorne", "Dear, you're under the table."],
        ["ross", "It's quieter down here."],
        ["moreau", "She's holding the sugar bowl, Mabel."],
        ["thorne", "Then she may stay. Pass the bowl down, Felix."]], rain="wet"),
    T("lib_lamp", "library", ["ross", "thorne"], [11, 18], [
        ["ross", "Nobody tell Pike I moved the lamp."],
        ["thorne", "Pike knows, dear. Pike always knows."],
        ["ross", "Then why hasn't he said anything?"],
        ["thorne", "You look so pleased. He lets you win."]], rain="wet"),
    T("lib_no_stars", "library", ["moreau", "thorne"], [19, 24], [
        ["moreau", "No stars tonight. The cloud is down to the chimneys."],
        ["thorne", "They're up there all the same. Like a cat behind a curtain."],
        ["moreau", "Tell me one anyway."],
        ["thorne", "The swan. She always looks as if she's about to say something, and then thinks better of it."]], rain="wet"),
    T("lib_storm", "library", ["ross", "moreau", "thorne"], [6, 24], [
        ["ross", "That one shook the shelves!"],
        ["moreau", "That one was close. Count: one, two, three..."],
        ["thorne", "Four, dear. It's four miles off and rising. We are perfectly safe and perfectly warm."],
        ["ross", "I'm going to put that on a cushion."]], rain="wet", kinds=["storm"]),

    # ------------------------------------------------------------------ the garden
    T("gar_moth", "garden", ["tolliver", "vale"], [6, 8], [
        ["vale", "Bram. Stand very still. There is a moth sprite on your shoulder."],
        ["tolliver", "Is it the polite one?"],
        ["vale", "The polite one. Don't sneeze."],
        ["tolliver", "I've never sneezed in my life. I'll hold it in, for science."]], rain="dry"),
    T("gar_lantern", "garden", ["pike", "vale"], [8, 10], [
        ["pike", "Come to ask the moths about the lamps again?"],
        ["vale", "They prefer the third lantern from the gate, I'm told."],
        ["pike", "The third lantern is the one I light last. Out of spite."],
        ["vale", "Spite? For a lantern?"],
        ["pike", "It's very smug."]], rain="dry"),
    T("gar_bed", "garden", ["pike", "reed"], [14, 16], [
        ["reed", "Mind that bed."],
        ["pike", "I've minded it since March."],
        ["reed", "You've stood on it since March."],
        ["pike", "Minding it from above."]], rain="dry"),
    T("gar_four", "garden", ["pike", "reed", "tolliver", "vale"], [13, 14], [
        ["tolliver", "Is it just me, or is there tea in the beans?"],
        ["reed", "It's not just you."],
        ["vale", "The sprites like it. They sip from the leaves."],
        ["pike", "I'll have mine in a cup, like a person."]], rain="dry"),
    T("gar_noise", "garden", ["reed", "tolliver"], [16, 18], [
        ["tolliver", "The fountain's making a noise."],
        ["reed", "It's always making a noise."],
        ["tolliver", "A new noise."],
        ["reed", "...Huh. So it is."],
        ["tolliver", "I'll bring a spanner and a biscuit."],
        ["reed", "Bring the biscuit first."]], rain="dry"),
    T("gar_dusk", "garden", ["tolliver", "vale"], [18, 21], [
        ["vale", "They've come out. Look, low over the lavender."],
        ["tolliver", "Pretty."],
        ["vale", "That's all a naturalist ever manages to say, in the end."],
        ["tolliver", "It's a good word. It holds a lot."]], rain="dry"),
    T("gar_fog", "garden", ["tolliver", "vale"], [6, 21], [
        ["tolliver", "I can't see the fountain, and I'm standing in it."],
        ["vale", "Splendid. Fog is when the sprites tell their secrets out loud."],
        ["tolliver", "What are they saying?"],
        ["vale", "Mostly 'where am I'. They're very much like you."]], rain="dry", kinds=["fog"]),
    T("gar_snow", "garden", ["tolliver", "vale"], [6, 21], [
        ["tolliver", "Snow on the lavender. I'm never going to believe it."],
        ["vale", "The moth sprites are in the hedge, all in a heap, like wool."],
        ["tolliver", "Leave them be."],
        ["vale", "I've left them a thimble of honey. Don't tell Hesketh."]], rain="dry", kinds=["snow"]),

    # ------------------------------------------------------------------ the entrance hall
    T("hall_clock", "entrance-hall", ["pike", "ross"], [6, 8], [
        ["pike", "Dagny. You're up early."],
        ["ross", "Or late. I'm taking the long view."],
        ["pike", "If you've wound the portrait's clock again, I'll know."],
        ["ross", "I haven't touched the clock."],
        ["pike", "The portrait's clock isn't a clock."],
        ["ross", "...Then I certainly haven't."]], rain="dry"),
    T("hall_step", "entrance-hall", ["ross", "tolliver"], [8, 10], [
        ["tolliver", "Third step from the top. Who loosened it?"],
        ["ross", "Nobody. Houses settle."],
        ["tolliver", "It's grown a hinge."],
        ["ross", "Houses grow."]], rain="dry"),
    T("hall_taper", "entrance-hall", ["pike", "ross"], [16, 19], [
        ["pike", "Hold the taper steady."],
        ["ross", "I'm steady."],
        ["pike", "You're vibrating."],
        ["ross", "That's enthusiasm. It's different."],
        ["pike", "Not to the flame."]], rain="dry"),

    # ------------------------------------------------------------------ the dining hall
    T("din_soup", "dining-hall", ["hesketh", "sandoval"], [11, 14], [
        ["hesketh", "You'll eat the soup before the spell book."],
        ["sandoval", "I'm doing both."],
        ["hesketh", "You're dripping both."],
        ["sandoval", "...It is a very good soup."],
        ["hesketh", "I know, love. Sit."]]),
    T("din_applause", "dining-hall", ["osei", "pike"], [6, 24], [
        ["osei", "Hear that? The rain on the high panes. That's my glass. Every drop a small round of applause."],
        ["pike", "It's been leaking on my lamps since Tuesday."],
        ["osei", "Applause is not a leak."],
        ["pike", "It is when it's in my hat."]], rain="wet"),
    T("din_spoon", "dining-hall", ["hesketh", "osei", "pike"], [11, 14], [
        ["hesketh", "Two bowls, one spoon between you, and I have counted."],
        ["pike", "We're sharing."],
        ["osei", "It's a pact."],
        ["hesketh", "It's a drawer's worth of spoons going missing. Bring them back."],
        ["pike", "...After the soup."]], rain="wet"),
    T("din_glass", "dining-hall", ["ashworth", "osei"], [17, 20], [
        ["ashworth", "Mr. Osei, can glass remember things?"],
        ["osei", "Glass is a very slow liquid. It remembers everything, just slowly."],
        ["ashworth", "So these panes know what the sea looked like four hundred years ago."],
        ["osei", "They do. They aren't telling. They're proud of it."]], rain="wet"),

    # ------------------------------------------------------------------ the greenhouse
    T("gh_cloudy", "greenhouse", ["osei", "reed"], [6, 8], [
        ["osei", "One pane's gone cloudy."],
        ["reed", "That's a different cloudy. The ferns have been breathing on it."],
        ["osei", "Is that allowed?"],
        ["reed", "They never asked."]], rain="dry"),
    T("gh_loud", "greenhouse", ["reed", "vale"], [6, 21], [
        ["vale", "Listen to the roof. They adore it."],
        ["reed", "They're plants. They aren't particularly vocal."],
        ["vale", "I am vocal on their behalf."],
        ["reed", "That's the third thing you've said in my greenhouse that I can't argue with."]], rain="wet"),

    # ------------------------------------------------------------------ the observatory
    T("obs_faint", "observatory", ["moreau", "thorne"], [20, 24], [
        ["thorne", "There. Left of the lantern star. The faint one."],
        ["moreau", "I can't see it."],
        ["thorne", "You're looking right at it. You're being too polite to it."],
        ["moreau", "...Oh. Oh, there."],
        ["thorne", "Sixty years, and it still comes out for me."]], rain="dry"),
    T("obs_dawn", "observatory", ["moreau", "thorne"], [6, 8], [
        ["moreau", "The sky's gone pale."],
        ["thorne", "Pale is a lie, dear. It's been getting bluer since four."],
        ["moreau", "I missed it."],
        ["thorne", "Nobody misses it. It happens round you, quite politely."]], rain="dry"),

    # ------------------------------------------------------------------ the potion lab
    T("lab_bench", "potion-lab", ["brandt", "ashworth"], [6, 17], [
        ["brandt", "D-don't lean on bench six."],
        ["ashworth", "Why? Is it dangerous?"],
        ["brandt", "N-not dangerous. Unexpected."],
        ["ashworth", "Like Pike?"],
        ["brandt", "Pike is at least s-scheduled."]]),
    T("lab_cauldron", "potion-lab", ["brandt", "ashworth"], [20, 24], [
        ["ashworth", "Do you ever talk to the cauldron?"],
        ["brandt", "It's rude not to."],
        ["ashworth", "What does it say?"],
        ["brandt", "Mostly burbles. But it's a g-good listener."]]),
]


def where(r, h, wet):
    """Where a resident is at hour h, as residents.gd works it out."""
    if wet and isinstance(r.get("rain"), dict) and r["rain"].get("room"):
        return r["rain"]["room"]
    alts = r.get("alt") or []
    if isinstance(alts, dict):
        alts = [alts]
    for a in alts:
        f, t = a["from"], a["to"]
        if (f <= h < t) if f < t else (h >= f or h < t):
            return a["room"]
    return r["room"]


def main():
    res = {r["id"]: r for r in json.loads(RES.read_text())["residents"]}
    bad = 0
    ids = set()
    for t in TALKS:
        assert t["id"] not in ids, t["id"]
        ids.add(t["id"])
        for w in t["who"]:
            assert w in res, (t["id"], w)
        assert 3 <= len(t["lines"]) <= 6, (t["id"], len(t["lines"]))
        for who, text in t["lines"]:
            assert who in t["who"], (t["id"], who)
            assert len(text) <= 150, (t["id"], len(text))
        spoke = {w for w, _ in t["lines"]}
        assert len(spoke) >= 2, t["id"]
        # someone must be able to hear it: everyone in the room at some hour of its window, in some weather it needs
        weathers = {"any": [False, True], "wet": [True], "dry": [False]}[t["rain"]]
        if t.get("kinds"):
            weathers = [k in ("drizzle", "rain", "storm") for k in t["kinds"]]
        a, b = t["hours"]
        hours = [h % 24 for h in range(a, b)] if a < b else [h % 24 for h in list(range(a, 24)) + list(range(0, b))]
        okh = [h for h in hours for wet in set(weathers) if all(where(res[w], h, wet) == t["room"] for w in t["who"])]
        if not okh:
            print("NOBODY CAN HEAR", t["id"], t["room"], t["who"], t["hours"], t["rain"])
            bad += 1
    if bad:
        raise SystemExit(f"{bad} talks nobody can hear")
    names = {w: res[w]["name"] for t in TALKS for w in t["who"]}
    OUT.write_text(json.dumps({"names": names, "talks": TALKS}, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    rooms = {}
    for t in TALKS:
        rooms[t["room"]] = rooms.get(t["room"], 0) + 1
    print("wrote", OUT.relative_to(ROOT), len(TALKS), "talks", rooms)


if __name__ == "__main__":
    main()
