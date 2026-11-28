"""Extra variants for the most frequent intents, so repeats stay rare."""
from lines_common import L


def many(intent, rows, **base):
    for r in rows:
        t, cue = r[0], r[1]
        kw = dict(base)
        if len(r) > 2:
            kw.update(r[2])
        L(intent, t, cue, **kw)


many("summon", [
    ("Yes? I'm here.", ""), ("Did someone say my name? Twice?", "[small giggle]", {"smin": 2}),
    ("I was halfway up a ladder. Worth it, I hope?", "", {"smin": 2}),
    ("Present and correct. Mostly correct.", "[small giggle]", {"smin": 2}),
    ("Here. Out of breath, but here.", "[soft footsteps]"),
    ("You sound like you need a cup of something.", "", {"smin": 2}),
    ("I heard you from the kitchen. The whole kitchen heard you.", "[giggle]", {"smin": 2}),
    ("At last. I was inventing reasons to come and find you.", "", {"smin": 3}),
    ("I'm here, {pet_name}. What can I do?", "", {"smin": 3}),
    ("Hello, you. Miss me?", "[small giggle]", {"smin": 4}),
    ("Ah, there you are. The castle told me where to look.", "", {"smin": 2}),
    ("Coming! Don't move! [pause] I mean, you can move. Just not far.", "[soft footsteps]", {"smin": 2}),
    ("Elen, reporting for duty.", "[giggle]", {"smin": 3, "requires": "may_call_elen"}),
    ("I brought a candle in case it was dark. Was it dark? It's dark.", "", {"time": "night"}),
    ("Mind the puddle by the door. The roof's leaking again.", "", {"weather": "storm"}),
])

many("fetch_item", [
    ("I'll be quick as a wren.", "", {"outcome": "yes", "action": "fetch:{entity}"}),
    ("Fetching. Stay warm.", "", {"outcome": "yes", "action": "fetch:{entity}"}),
    ("On my way. Don't let the fire die while I'm gone.", "", {"outcome": "yes", "action": "fetch:{entity}"}),
    ("I know exactly where it is. For once.", "[small giggle]", {"outcome": "yes", "action": "fetch:{entity}"}),
    ("Ah, I saw that this morning. Back in a tick.", "", {"outcome": "yes", "action": "fetch:{entity}"}),
    ("I'll take the servants' stair. Faster.", "", {"outcome": "yes", "smin": 2, "action": "fetch:{entity}"}),
    ("Veni, gently. [pause] Oh, it's stuck. I'll walk.", "[small giggle]", {"outcome": "yes", "smin": 2, "action": "fetch:{entity}"}),
    ("Of course, {pet_name}.", "", {"outcome": "yes", "smin": 3, "action": "fetch:{entity}"}),
    ("Anything else while I'm up? Speak now.", "", {"outcome": "yes", "action": "fetch:{entity}"}),
    ("I'll bring two. You always want two.", "", {"outcome": "yes", "smin": 2, "action": "fetch:{entity}"}),
    ("Through the rain to the kitchen and back. For you, gladly.", "", {"outcome": "yes", "weather": "rain", "action": "fetch:{entity}"}),
    ("[hmph] Yes, yes. I'm going.", "[hmph]", {"outcome": "yes", "mood": "pouty", "smin": 2, "action": "fetch:{entity}"}),
    ("Tea, coming. With honey, because you've had a long day.", "", {"entity": "tea", "outcome": "yes", "smin": 2, "action": "fetch:tea"}),
    ("Tea at this hour? Chamomile, then, or you'll never sleep.", "", {"entity": "tea", "outcome": "yes", "time": "night", "action": "fetch:tea"}),
    ("Coffee in the evening. You're a rebel.", "[small giggle]", {"entity": "coffee", "outcome": "yes", "time": "dusk", "action": "fetch:coffee"}),
    ("Cocoa. I'll make one for me too, if you don't mind.", "", {"entity": "cocoa", "outcome": "yes", "smin": 2, "action": "fetch:cocoa"}),
    ("The patchwork quilt. My square's the one with the E. Don't look.", "[eep]", {"entity": "quilt", "outcome": "yes", "smin": 3, "action": "fetch:quilt"}),
    ("A blanket for you, and I'll steal half of it later.", "[small giggle]", {"entity": "blanket", "outcome": "yes", "smin": 3, "action": "fetch:blanket"}),
    ("Your pipe, packed already. I watched how you do it.", "", {"entity": "pipe", "outcome": "yes", "smin": 3, "action": "fetch:pipe_packed"}),
    ("Candles. I'll bring a basket. You burn through them like a moth.", "", {"entity": "candle", "outcome": "yes", "smin": 2, "action": "fetch:candle"}),
    ("Ask me nicely and I'll consider it. [pause] That was nicely enough.", "[giggle]", {"outcome": "negotiate", "smin": 3, "action": "fetch:{entity}"}),
    ("Only if I get the first biscuit.", "[small giggle]", {"outcome": "negotiate", "smin": 2}),
    ("You'll owe me a story. A long one.", "", {"outcome": "negotiate", "smin": 2}),
    ("I'm under the blanket and warm and I am not moving. Ask me in ten minutes.", "[sleepy murmur]", {"outcome": "refuse", "smin": 3, "mood": "cozy"}),
    ("I just sat down! Five minutes. I'll be quick after.", "[hmph]", {"outcome": "refuse", "smin": 2}),
])

many("greeting", [
    ("Hello! I was just thinking about you.", "", {"smin": 3}),
    ("Well, good morning, sunshine. Though there isn't any.", "[small giggle]", {"time": "morning", "weather": "rain"}),
    ("Good evening. The lanterns lit themselves for you, I think.", "", {"time": "dusk", "smin": 2}),
    ("Hello. You're up late. Or early. I can never tell with you.", "", {"time": "night"}),
    ("Hello! Have you seen the sea today? It's wild.", "", {"weather": "storm"}),
    ("Good morning. I'd curtsy, but my arms are full of linen.", "[small giggle]", {"time": "morning", "smax": 2}),
    ("Hi. [pause] I don't usually say hi. You're rubbing off on me.", "[giggle]", {"smin": 3}),
    ("Good morning, {pet_name}. Sleep well?", "[soft hum]", {"time": "morning", "smin": 3}),
])

many("thanks", [
    ("My pleasure. Truly.", "[soft hum]"), ("Of course. Any time at all.", ""),
    ("You're very polite for someone who lost their pipe in the bread bin.", "[small giggle]", {"smin": 2}),
    ("You're welcome, {pet_name}.", "[soft hum]", {"smin": 3}),
    ("Pay me in walks on the beach.", "[giggle]", {"smin": 3}),
])

many("sit_together", [
    ("Here? Next to you? [pause] Yes. All right.", "[eep]", {"outcome": "yes", "smin": 2, "smax": 2, "action": "sit:beside_player"}),
    ("I'll take the cushion on the floor. I like the floor. Don't argue.", "", {"outcome": "yes", "action": "sit:floor_near_player"}),
    ("Move your book. There. Now there's room for me.", "[small giggle]", {"outcome": "yes", "smin": 3, "action": "sit:close"}),
    ("I'll sit. But I'm bringing my knitting.", "", {"outcome": "yes", "smin": 2, "action": "sit:knit"}),
    ("Lean on me, if you like. I'm sturdier than I look.", "", {"outcome": "yes", "smin": 3, "action": "sit:player_leans"}),
    ("By the fire? Oh, yes. My feet are frozen.", "[soft sigh]", {"outcome": "yes", "smin": 2, "action": "sit:beside_player"}),
])

many("share_blanket", [
    ("Is there room? [pause] There's room.", "[soft sigh]", {"outcome": "yes", "smin": 2, "action": "blanket:share"}),
    ("You're very warm. That's not a complaint.", "[small giggle]", {"outcome": "yes", "smin": 3, "action": "blanket:share"}),
    ("The fur one. Yes. Wrap us both up like a pastry.", "[giggle]", {"outcome": "yes", "smin": 3, "action": "blanket:share"}),
    ("Pip wants in too. Of course he does.", "[aww]", {"outcome": "yes", "smin": 2, "action": "blanket:share"}),
    ("Pull it up to your chin. There. Now you're properly cozy.", "", {"outcome": "yes", "action": "blanket:tuck_player"}),
])

many("nap_together", [
    ("Wake me in an hour. Or don't.", "[sleepy murmur]", {"outcome": "yes", "smin": 3, "action": "nap:together"}),
    ("Your shoulder is a very good pillow. I'm keeping it.", "[sleepy murmur]", {"outcome": "yes", "smin": 3, "action": "nap:together"}),
    ("Hammock? Both of us? We'll fall out. [pause] Let's try.", "[giggle]", {"outcome": "yes", "smin": 3, "room": "attic", "action": "nap:together_hammock"}),
    ("I'll just close my eyes. I'm listening. I'm completely awake.", "[sleepy murmur]", {"outcome": "yes", "smin": 2, "mood": "sleepy", "action": "nap:together"}),
    ("A nap on the window seat, with the sea out there. Perfect.", "[soft sigh]", {"outcome": "yes", "smin": 2, "action": "nap:together"}),
])

many("compliment", [
    ("I [pause] thank you. I don't know where to look.", "[eep]", {"smax": 2}),
    ("You're only saying that because I brought cocoa.", "[small giggle]", {"smin": 2}),
    ("My ears are betraying me again, aren't they.", "[eep]", {"smin": 2}),
    ("Say that in front of Mother Hesketh. I dare you.", "[giggle]", {"smin": 3}),
])

many("weather_talk", [
    ("The rain's coming sideways off the sea. Stay in with me.", "", {"weather": "storm", "smin": 2}),
    ("Drizzle. It's not even proper rain. It's just damp with ambition.", "[small giggle]", {"weather": "drizzle"}),
    ("I could listen to this rain for a hundred years. I nearly have.", "[soft sigh]", {"weather": "rain"}),
    ("The fog's so thick I can't see the fountain from the hall.", "", {"weather": "fog"}),
    ("Snow on the statues. They look like they're wearing hats.", "[giggle]", {"weather": "snow"}),
    ("The sun's out! Quick, before the sea notices.", "[gasp]", {"weather": "clear"}),
])

many("chat_open", [
    ("I tried to teach Pip to fetch. He taught me to fetch instead.", "[giggle]"),
    ("The headmaster told me the same story three times today. It got better each time.", "[small giggle]"),
    ("Did you know the founders' carpenter hid a wren in every room he built? I've found eleven.", ""),
    ("Sometimes I talk to the castle. I think it listens.", "", {"smin": 2}),
    ("I like your questions. Nobody's asked me questions in a long while.", "", {"smin": 2}),
    ("I had a dream we went to the beach and the sea was made of tea. It was very relaxing.", "[giggle]", {"smin": 3}),
])

many("ask_about_her", [
    ("I like the rain, the sea, old books, and quiet company.", ""),
    ("My ears? Yes, they move. No, I can't help it. Stop watching them.", "[eep]", {"smin": 2}),
    ("My hair takes an hour each morning. The braids are a family tradition.", "", {"smin": 2}),
    ("I'm six feet tall and I still bang my head on the attic beams. Every time.", "[small giggle]", {"smin": 2}),
])
