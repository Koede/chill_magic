"""Writes godot/CircleRoom/data/hug_lines.json: what Elenwë and Juniper say as they run up and hug you.
The "we missed you" lines are written here; the two-voice greetings by time of day and after time away are copied from
web/shared/companions/duo.json. Run from anywhere: python scripts/godot/make_hug_lines.py"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
E, J = "elenwe", "juniper"

# one line each, said in the hug when you come back
MISSED = [
    [[J, "Oh my God, we missed you."], [E, "We did. She said it first because I was busy holding on."]],
    [[J, "We missed you! So much! A silly amount!"], [E, "A sensible amount, {pet}. Which turns out to be silly."]],
    [[E, "There you are. We missed you, {pet}."], [J, "Missed you, missed you, missed you. Don't move yet."]],
    [[J, "You're back! I missed you in my whole body. Mostly the arms."], [E, "The tower missed you. So did I, rather badly."]],
    [[E, "It was very quiet without you. We missed you."], [J, "It wasn't quiet. I was loud. I was loud about missing you."]],
    [[J, "I saved you a biscuit. I ate it. I missed you."], [E, "We both did. The biscuit least of all, now."]],
    [[E, "{pet}. Let us have a moment. We have missed you."], [J, "A long moment! I'm counting very slowly on purpose."]],
    [[J, "Elenwë kept looking at the door. We missed you!"], [E, "She kept looking at it too. Only louder."]],
    [[E, "Welcome home. The kettle missed you. We missed you more."], [J, "Way more. The kettle barely said anything."]],
    [[J, "There's my favourite person! We missed you!"], [E, "I'd argue, but she is quite right."]],
]

# one of them on her own, when you ask her over or call them to you
ALONE = {
    E: [
        "There. I missed you, even from across the room.",
        "I walked all that way for this. Worth every step, {pet}.",
        "Come here. I missed you a little. A little more than that.",
        "Mm. Hello again. I had been meaning to do this.",
        "You were too far away. I have fixed it.",
        "I missed you. Elves have long memories, and short patience.",
        "Hold still, {pet}. I am making up for lost minutes.",
        "There you are. My arms were quite unoccupied.",
    ],
    J: [
        "Hug delivery! I missed you!",
        "Oh my God, I missed you. It's been, like, minutes.",
        "Gotcha! Missed you! No takebacks!",
        "I ran. You saw me run. That's how much I missed you.",
        "Squeeze! There. Now I can get on with my day.",
        "I missed you from over there. It's a very long room.",
        "Hi hi hi. Missed you. Don't let go first.",
        "Emergency hug. The emergency was that I wanted one.",
    ],
}

# when you are up the ladder and they cannot reach you
LADDER = {
    E: ["Come down to us, {pet}. I cannot hug a person up a ladder.", "Down you come, and mind the rungs. We have arms waiting."],
    J: ["Come down! I can't hug your ankles! Well. I could.", "Ladder's cheating! Come down here and get hugged!"],
}


def main():
    duo = json.loads((ROOT / "web/shared/companions/duo.json").read_text(encoding="utf-8"))["greetings"]
    pairs = lambda group: [[[line[0], line[1]] for line in exchange] for exchange in group]
    out = {
        "missed": MISSED,
        "alone": ALONE,
        "ladder": LADDER,
        "daypart": {part: pairs([lines]) for part, lines in duo["both"].items()},
        "pairs": pairs(duo["pairs"]),
        "back": pairs(duo["returnAfterAwhile"]),
    }
    path = ROOT / "godot/CircleRoom/data/hug_lines.json"
    path.write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
    print("wrote", path)


if __name__ == "__main__":
    main()
