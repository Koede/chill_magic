"""Writes godot/CircleRoom/data/hug_lines.json: what Elenwë and Juniper say as they run up and hug you, and what they say
when they only come to say hello (on your way in, or asked over with F: a hug only when you ask for one, Forest 11 Dec).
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

# both of them, coming up to say hello as you come in: no arms, no holding, a wave and a word each
HELLO = [
    [[J, "You're back! Hi! Hello! Hi!"], [E, "She has been at the window all evening. So have I, rather."]],
    [[E, "There you are, {pet}. We missed you."], [J, "We did! I kept your cushion warm. Mostly by sitting on it."]],
    [[J, "It's you! I knew the stair was you!"], [E, "It creaks differently for you. I'm sure of it."]],
    [[E, "Welcome home. The kettle missed you. We missed you more."], [J, "Way more. The kettle barely said anything."]],
    [[J, "Hi hi! I saved you a biscuit. I ate it. Hello!"], [E, "We both missed you. The biscuit least of all, now."]],
    [[E, "It was very quiet without you, {pet}."], [J, "It wasn't quiet. I was loud. I was loud about missing you."]],
    [[J, "There's my favourite person!"], [E, "I'd argue, but she is quite right. Hello, you."]],
    [[J, "Elenwë kept looking at the door. Hello!"], [E, "She kept looking at it too. Only louder. Hello, {you}."]],
]

# one of them on her own, asked over with F: she comes and stands with you, and says hello
COME = {
    E: [
        "You called, {pet}? Here I am.",
        "I walked all that way to stand beside you. Worth every step.",
        "Hello again. I had been meaning to come over.",
        "You were too far away. I have fixed it.",
        "Here I am. Elves come when they are called. Eventually.",
        "Mm. What is it, {pet}? Or did you only want me near?",
    ],
    J: [
        "Hi! You called? I came! I'm here!",
        "Reporting for duty! Tea duty, mostly.",
        "I ran. You saw me run. Hi!",
        "Hi hi hi. What are we doing? Anything's good.",
        "I missed you from over there. It's a very long room.",
        "Here! Hello! Do you need something, or just me?",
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
        "hello": HELLO,
        "come": COME,
        "daypart": {part: pairs([lines]) for part, lines in duo["both"].items()},
        "pairs": pairs(duo["pairs"]),
        "back": pairs(duo["returnAfterAwhile"]),
    }
    path = ROOT / "godot/CircleRoom/data/hug_lines.json"
    path.write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
    print("wrote", path)


if __name__ == "__main__":
    main()
