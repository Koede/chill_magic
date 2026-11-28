"""System-triggered lines: not matched from typing. Intents prefixed sys_."""
from lines_common import L

# ---------------- OPENING SCENE (scripted, in order) ----------------
I = "sys_opening"
for n, (t, cue, act) in enumerate([
    ("[knock knock] Good morning. May I come in?", "[knock knock]", "anim:door_open"),
    ("I've brought your tea. Mind, it's hot.", "[gentle hum]", "anim:carry_tray"),
    ("Forgive me, how would you like me to address you?", "[mm?]", "ui:ask_address"),
    ("{player_name}. I shall remember. I'm Elenwë. I keep the castle.", "[soft hum]", ""),
    ("Sit up, and I'll hand it to you.", "", "tutorial:look"),
    ("Here, take the cup. Both hands, it's full to the brim.", "", "tutorial:pick_up"),
    ("Careful. Set it on the table by the bed.", "", "tutorial:place"),
    ("Shall I light the fire? Or would you like to try? The matches are on the mantel.", "", "tutorial:steps"),
    ("Strike it away from you. There. Now to the kindling.", "", "tutorial:steps"),
    ("Beautifully done. You'll be lighting the whole castle by supper.", "[small giggle]", ""),
    ("It's raining, of course. It's nearly always raining. I hope you like it.", "[soft sigh]", ""),
    ("I'll be about the castle. Simply say my name if you need me.", "", "tutorial:text_box"),
]):
    L(I, t, cue, part="full", action=act, weight=n + 1)

# ---------------- SELF CHECK-INS ----------------
I = "sys_checkin"
L(I, "You've been quiet a while. Is all well?", "[knock knock]")
L(I, "I brought you tea. You looked like you needed it.", "[soft hum]", action="give:tea")
L(I, "Just checking the fire hasn't gone out. [pause] And that you haven't.", "[small giggle]", smin=2)
L(I, "I was passing. [pause] I wasn't passing. I came to see you.", "[eep]", smin=3)
L(I, "You've been reading for hours. Your neck will hate you. Stretch.", "", smin=2)
L(I, "It's getting dark. Shall I light the candles?", "", time="dusk")
L(I, "It's started raining. I thought you'd want to know. You always want to know.", "", weather="rain", smin=2)
L(I, "The storm's picking up. I brought the big quilt, just in case.", "", weather="storm", action="give:quilt")
L(I, "Supper is ready. You are coming. That wasn't a question.", "", time="dusk")
L(I, "I made biscuits. Some of them are even round.", "[giggle]", action="give:biscuits")
L(I, "It's past midnight. Bed. I mean it.", "", time="night", mood="worried")
L(I, "May I sit with you a while? I've done all my chores. Truly.", "", smin=3, action="sit:beside_player")
L(I, "I missed you. That's all. That's the whole reason.", "[soft sigh]", smin=4)
L(I, "Your drink's gone cold. Here, a fresh one.", "", requires="drink_cold", action="give:{drink_pref}")
L(I, "It's snowing! Come and look! Leave that, come and look!", "[gasp]", weather="snow")
L(I, "Golden hour. Come to the window, quick, before it goes.", "", time="golden", smin=2)
L(I, "Pip's asleep in the bread basket. I can't bear to move him. Come and see.", "[aww]")
L(I, "I found something in the archive you might like. A letter. Come.", "", smin=2)

# ---------------- NOTES SHE LEAVES (shown as handwritten paper) ----------------
I = "sys_note"
L(I, "It was getting cold. I made another. — E.", requires="drink_cold")
L(I, "I put your books back. All fourteen of them. — E.", requires="tidied_books")
L(I, "Gone to the garden with Tobiah. Back for tea. — E.")
L(I, "For the rainy days. — E.", action="gift:scarf")
L(I, "Don't forget to eat. I will know. — E.")
L(I, "The blue candles are in the second drawer. You're welcome. — E.")
L(I, "You fell asleep reading again. I took your glasses off. Your book is marked. — E.")
L(I, "I'm in the library if you need me. Or if you don't. — E.", smin=2)
L(I, "Your pipe was in the bread bin. I've put it on the stand. Please explain. — E.", smin=2)
L(I, "I left you the last scone. That's love, that is. — E.", smin=3)
L(I, "Good morning, {pet_name}. Tea's in the pot. Come find me. — E.", smin=3)
L(I, "Couldn't sleep, so I watched the rain from your window seat. Hope you don't mind. — E.", smin=4)

# ---------------- WAKE-UP EVENTS (after sleep or nap) ----------------
I = "sys_wake"
L(I, "Oh, you're awake. I've brought tea. It's still hot, if you're quick.", "", time="morning", action="give:tea")
L(I, "Good morning, sleepyhead. The fog's lifting.", "", time="morning", weather="fog")
L(I, "[sleepy murmur] Mm. Is it morning? Don't move yet.", "[sleepy murmur]", smin=3, requires="napped_together")
L(I, "You snore. Just a little. It's rather sweet.", "[small giggle]", smin=3, requires="napped_together")
L(I, "I fell asleep too. Don't tell Mother Hesketh. I was meant to be polishing.", "[eep]", smin=2, requires="napped_together")
L(I, "Pip got in between us. He's very pleased with himself.", "[aww]", smin=3, requires="napped_together")
L(I, "The rain stopped while we slept. Listen. Everything's dripping.", "[soft sigh]", smin=2, requires="napped_together")
L(I, "You missed lunch. I saved you some. Of course I did.", "", time="afternoon")

# ---------------- IDLE REMARKS (barks while near the player, no request) ----------------
I = "sys_idle"
for t, cue, kw in [
    ("[humming melody]", "[humming melody]", {}),
    ("This candle's guttering. Hold on.", "", {}),
    ("The fire wants another log. I'll see to it.", "", {"room": "study"}),
    ("Floating books, behave. Go back to your shelf.", "[small giggle]", {"room": "library"}),
    ("I love this window. You can see the whole sea.", "[soft sigh]", {"room": "bedroom"}),
    ("The roof sounds like a drum tonight.", "", {"room": "bedroom", "weather": "rain"}),
    ("Listen to the lighthouse. Poor thing sounds lonely.", "", {"weather": "fog"}),
    ("I could stay here all day. I might.", "[soft sigh]", {"smin": 3}),
    ("Hm. I've forgotten what I came in for.", "[small giggle]", {}),
    ("You look very serious. What are you thinking about?", "", {"smin": 2}),
    ("Oh, Pip, not the curtains.", "[eep]", {}),
    ("The moss on the sill's gone so green with all this rain.", "", {"weather": "rain"}),
    ("Do you smell that? Mother Hesketh's baking bread.", "", {"time": "morning"}),
    ("The gulls are fighting over something on the cliff again.", "", {"weather": "clear"}),
    ("The sea's very loud today. It must be cross about something.", "", {"weather": "storm"}),
    ("I'm going to read until my eyes close. You're welcome to join.", "", {"time": "night", "smin": 2}),
    ("[yawn] Excuse me. Rain always does this to me.", "[yawn]", {"weather": "rain", "mood": "sleepy"}),
    ("Mm, this is nice.", "[soft sigh]", {"smin": 3, "mood": "cozy"}),
    ("I shan't move. I've decided. I live here now.", "[small giggle]", {"smin": 3, "mood": "cozy"}),
    ("Your hair's sticking up. No, leave it. It's charming.", "[giggle]", {"smin": 3}),
    ("The fire's making shapes again. That one's a fox.", "", {"room": "library"}),
    ("I used to sit here alone. It's much better with company.", "", {"smin": 3}),
    ("Do you think the statues get cold? They must.", "", {"season": "winter"}),
    ("The leaves are turning. The big maple's half gold already.", "", {"season": "autumn"}),
    ("It's warm enough to leave the window open. Smell the salt.", "", {"season": "summer"}),
    ("Everything's blooming at once. I can't keep up.", "[giggle]", {"season": "spring"}),
]:
    L(I, t, cue, **kw)

# ---------------- MOOD SHIFTS ----------------
I = "sys_mood"
L(I, "Hmph. You've been gone all day. I'm not sulking. I'm resting my face.", "[hmph]", mood="pouty", smin=2)
L(I, "[yawn] Is it naptime? It feels like naptime.", "[yawn]", mood="sleepy")
L(I, "I feel like dancing. Is that silly? It's silly. Dance with me.", "[giggle]", mood="giddy", smin=3)
L(I, "Fog always makes me think of home. Sit with me a moment?", "[soft sigh]", mood="wistful", smin=2)
L(I, "You've not slept. I can tell. Your eyes are all shadows.", "", mood="worried")
L(I, "I'm just so warm. Everything's lovely. Don't let anything change.", "[soft sigh]", mood="cozy", smin=3)

# ---------------- RELATIONSHIP MILESTONES ----------------
I = "sys_milestone"
L(I, "I've been thinking. You may call me Elen, if you like. Only my sister ever did.", "", smin=2, smax=2, sets="may_call_elen")
L(I, "Come here. I want to show you something. Bring a candle. [pause] It's my secret place.", "", smin=2, smax=2, action="lead:attic", sets="found_attic")
L(I, "Would you visit my room? I've tidied. Twice. It's still a mess.", "[eep]", smin=3, smax=3, sets="invited_room")
L(I, "May I call you {pet_name}? It just came out. It's yours now.", "[eep]", smin=3, smax=3, sets="pet_name_set")
L(I, "I have to tell you something, and I'll only manage it once. [pause] I love you. There.", "[soft whisper]", smin=3, smax=3, sets="confession")
L(I, "You've filled my whole shelf with gifts. I need a second shelf. I'm thrilled.", "[giggle]", requires="gifts_10")
L(I, "Read this. Just this page. [pause] It's about the day you came.", "", smin=4, action="give:diary_page", sets="diary_shared")

# ---------------- TIDYING ----------------
I = "sys_tidy"
L(I, "Teacups. Everywhere. You're a teacup bandit.", "[small giggle]")
L(I, "Books on the floor, books on the stairs, books in the bath.", "[hmph]")
L(I, "There. Neat as a pin. You'll undo it by supper.", "")
L(I, "Oh, you've moved the chair. [pause] No, it's better there. I'll leave it.", "", room="study")

# ---------------- RESTORATION REACTIONS ----------------
I = "sys_restore"
L(I, "Oh! Oh, look at it! It's like the day I first came!", "[gasp]", entity="herbology_class")
L(I, "The dome! Open the dome! I want to see the stars from in here again!", "[gasp]", entity="observatory")
L(I, "Steam! The baths are warm! It's been sixty years!", "[gasp]", entity="baths")
L(I, "You've woken up the castle. Can you feel it? It's happy.", "[soft sigh]", smin=2)

# ---------------- ASKING FOR A NAME (ask_name_call with nothing after the trigger) ----------------
I = "sys_ask_name"
L(I, "Call you what? You've stopped halfway.", "[mm?]", smax=2, action="ui:ask_address")
L(I, "What shall I call you, then? I'm listening.", "[soft hum]", action="ui:ask_address")
L(I, "You'll have to finish the sentence, {pet_name}. Call you what?", "[small giggle]", smin=3, action="ui:ask_address")
