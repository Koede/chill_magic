from lines_common import L

# ---------------- READ / BOOKS ----------------
I = "read_aloud"
L(I, "Read to you? Of course. Hand me the book and get comfortable.", "[soft hum]", outcome="yes", action="read:held_book")
L(I, "Which one? Never mind. I'll read you the rain poems.", "[page turn]", outcome="yes", weather="rain", action="read:rain_poems")
L(I, "Chapter seven. Where were we? Ah. The lantern-keeper had just seen the ship.", "[page turn]", outcome="yes", smin=2, action="read:continue")
L(I, "I'll do the voices. Don't laugh at the voices.", "[small giggle]", outcome="yes", smin=2, action="read:held_book")
L(I, "Lie back. I'll read until you fall asleep, and a little after.", "[soft whisper]", outcome="yes", smin=3, time="night", action="read:held_book")
L(I, "Not that one. It's mine. [pause] It's a romance. Pick another.", "[eep]", entity="romance_novel", outcome="refuse", smax=2)
L(I, "Fine, the romance. But you mustn't look at my face during the good parts.", "[eep]", entity="romance_novel", outcome="yes", smin=3, action="read:lantern_keeper")
I = "ask_book_rec"
L(I, "For rain: Rain Poems of the North Coast. For bedtime: The Tide and the Teacup.")
L(I, "A Lamp for Every Window. It's essays about home. It made me cry on the ladder.", "[soft sigh]")
L(I, "The Field Guide to Wren's Point, if you want to know what's singing in the garden.")
L(I, "There's a romance on my shelf I could lend. [pause] If you're very careful with it.", "[eep]", smin=3)

# ---------------- TAROT / GAMES ----------------
I = "tarot"
L(I, "A reading? Ooh. Sit. Shuffle. Cut the deck with your left hand.", "[gasp]", outcome="yes", smin=2, action="tarot:start")
L(I, "One card, for the day? Or three, for past, present and future?", "", outcome="yes", smin=2, action="tarot:choose_spread")
L(I, "Tarot? I'm not sure you're ready for my deck yet. Ask me again another day.", "[small giggle]", outcome="refuse", smax=1)
L(I, "The cards are restless tonight. It's the storm. Let's see what they say.", "", outcome="yes", weather="storm", smin=2, action="tarot:start")
I = "play_chess"
L(I, "Chess? You'll lose. I'll set up the board.", "[small giggle]", outcome="yes", smin=2, action="game:chess")
L(I, "White or black? I'll take black. It makes me feel mysterious.", "", outcome="yes", smin=2, action="game:chess")
L(I, "Again? You've lost four in a row. I admire your spirit.", "[giggle]", outcome="yes", smin=2, requires="chess_losses_3", action="game:chess")
I = "play_cards"
L(I, "Cards! I'm terrible at bluffing. You'll see it on my ears.", "[giggle]", outcome="yes", smin=2, action="game:cards")
L(I, "Deal me in. Loser fetches the biscuits.", "", outcome="yes", smin=2, action="game:cards")

# ---------------- WALK ----------------
I = "walk"
L(I, "A walk? Let me fetch my cloak. And yours, you'll forget it.", "", outcome="yes", smin=2, action="walk:start")
L(I, "In this rain? [pause] Yes. Yes, let's. I love walking in the rain.", "[giggle]", outcome="yes", weather="rain", smin=2, action="walk:start")
L(I, "The beach? The tide's out. We could look in the pools.", "[gasp]", entity="beach", outcome="yes", smin=2, action="walk:beach")
L(I, "The garden at dusk. The fish will be glowing.", "", entity="garden", time="dusk", outcome="yes", smin=2, action="walk:garden")
L(I, "Not in a storm, {pet_name}. The cliff path's no place for it. Stay in with me?", "", outcome="refuse", weather="storm", smin=3)
L(I, "A walk with you? I [pause] I have dusting. [pause] The dusting can wait.", "[eep]", outcome="yes", smax=1, action="walk:start")
L(I, "Snow! Out, out, before it melts!", "[gasp]", outcome="yes", weather="snow", action="walk:start")

# ---------------- BAKE / EAT ----------------
I = "bake_together"
L(I, "Baking! Aprons on. You knead, I'll supervise and steal dough.", "[giggle]", outcome="yes", smin=2, action="bake:start")
L(I, "Biscuits or bread? Biscuits. It's always biscuits.", "", outcome="yes", smin=2, action="bake:biscuits")
L(I, "Gingerbread, for the season. We'll make a little Wrenhaven.", "[gasp]", outcome="yes", season="winter", smin=2, action="bake:gingerbread")
L(I, "Berry pie. Tobiah left a basket of huckleberries at the door.", "", outcome="yes", season="summer", action="bake:pie")
L(I, "You have flour on your nose. No, the other side. [pause] I put it there.", "[mischievous giggle]", outcome="neutral", smin=3, room="kitchen")
I = "eat_together"
L(I, "Supper's nearly ready. I'll set a place for you.", "", outcome="yes", smax=2, action="meal:serve_player")
L(I, "Eat with you? A maid oughtn't. [pause] Just this once.", "[eep]", outcome="yes", smax=1, action="meal:together")
L(I, "Of course. I'll set two places. In the alcove?", "", outcome="yes", smin=3, action="meal:together_alcove")
L(I, "Breakfast in bed? Oh, you're spoiled. Budge up.", "[giggle]", outcome="yes", smin=3, time="morning", action="meal:breakfast_bed")
L(I, "A picnic in the gazebo! I'll bring the good jam.", "[gasp]", outcome="yes", smin=2, weather="clear", action="meal:picnic")
L(I, "You skipped supper again. I've brought soup, and I'll watch you eat it.", "", outcome="yes", mood="worried", action="meal:serve_player")

# ---------------- SPELLS / MISCHIEF ----------------
I = "practice_spells"
L(I, "A lesson? Wonderful. Stand up straight. Wrist loose.", "", outcome="yes", action="spell:lesson")
L(I, "No, no, your wrist goes like this. Gently. As though you're stroking a cat.", "", outcome="neutral")
L(I, "Say it softer. Magic doesn't like to be shouted at.", "")
L(I, "Again. And this time, mean it.", "[small giggle]")
L(I, "Very good! Look, it caught! You're a natural.", "[gasp]")
I = "cast_spell"
L(I, "Well. It was meant to be light. It is at least sparkly.", "[giggle]", outcome="neutral", requires="spell_fizzled")
L(I, "Oh, beautifully done! Do it again, I wasn't looking properly.", "[gasp]", outcome="neutral", requires="spell_success")
L(I, "Show-off.", "[small giggle]", outcome="neutral", requires="spell_success", smin=2)
I = "mischief"
L(I, "Something's falling on your head. Look up.", "[mischievous giggle]", outcome="yes", smin=3, action="spell:snow_cloud_player")
L(I, "Your quill is pink now. It suits you.", "[giggle]", outcome="yes", smin=3, action="spell:pinkify_quill")
L(I, "Your tea tastes of strawberries now. You're welcome.", "[giggle]", outcome="yes", smin=2, action="spell:strawberry_tea")
L(I, "Mischief? Me? I'm a respectable maid. [pause] Look up.", "[mischievous giggle]", outcome="yes", smin=3, action="spell:snow_cloud_player")
L(I, "You've turned my hair pink. You've turned my hair pink! Change it back!", "[gasp]", outcome="neutral", smin=3, requires="player_pinked_her")

# ---------------- GIFTS ----------------
I = "gift_give"
L(I, "For me? Oh. Thank you. I'll keep it somewhere safe.", "[gasp]", outcome="yes", smax=1, action="gift:accept")
L(I, "For me? I shall keep it forever. On the shelf by my bed, where I'll see it.", "[soft sigh]", outcome="yes", smin=2, action="gift:accept")
L(I, "Sea-pinks. You remembered. I'll press one in my book.", "[soft gasp]", entity="sea_pinks", outcome="yes", action="gift:accept_love")
L(I, "A duskrose. Do you know what they mean? [pause] Of course you do.", "[eep]", entity="duskrose", outcome="yes", smin=3, action="gift:accept_love")
L(I, "Sea glass! The same blue as the sea in May. Thank you.", "[gasp]", entity="sea_glass", outcome="yes", action="gift:accept_love")
L(I, "A ribbon. For my braids? I'll wear it tomorrow. And the day after.", "[giggle]", entity="ribbon", outcome="yes", action="gift:accept_love")
L(I, "You wrote me a poem. You wrote me a poem. Don't watch me read it.", "[eep]", entity="poem", outcome="yes", smin=2, action="gift:accept_love")
L(I, "A new romance novel. [pause] How did you know? Who told you?", "[gasp]", entity="romance_novel", outcome="yes", action="gift:accept_love")
L(I, "A moth orchid. It's already trying to fly away. I'll keep it on my sill.", "", entity="moth_orchid", outcome="yes", action="gift:accept_love")
L(I, "A shell. It still sounds like the sea. Listen.", "", entity="shell", outcome="yes", action="gift:accept")
L(I, "A rock. [pause] It's a very nice rock. Thank you.", "[small giggle]", entity="rock", outcome="yes", action="gift:accept_puzzled")
L(I, "One of Gerald's leaves? He'll be livid. I love it.", "[giggle]", entity="gerald", outcome="yes", action="gift:accept_puzzled")

# ---------------- WEATHER / TIME / SEASON ----------------
I = "weather_talk"
L(I, "Listen to it. Isn't it the loveliest sound?", "[soft sigh]", weather="rain")
L(I, "It's pouring. Shall we go up to the attic? The rain is best there.", "", weather="rain", smin=2, requires="found_attic")
L(I, "A drizzle. The kind that gets in your bones but makes the moss so happy.", "", weather="drizzle")
L(I, "A proper storm. Stay close to the fire. I'll bring the big quilt.", "", weather="storm")
L(I, "The thunder doesn't frighten me. [thunder] [eep] Mostly.", "[eep]", weather="storm")
L(I, "Fog again. The lighthouse sounds so mournful in it. I rather love it.", "[soft sigh]", weather="fog")
L(I, "Snow! Real snow! Come to the window, quickly!", "[gasp]", weather="snow")
L(I, "Sunshine. Don't trust it. It'll be raining by tea.", "[small giggle]", weather="clear")
L(I, "Grey and still. A good day for books.", "", weather="overcast")
L(I, "You always come to the window seat when it rains. I've noticed.", "", weather="rain", smin=2, requires="habit_window_rain")
I = "time_talk"
L(I, "It's very late. You ought to sleep. I'll sit with you till you do.", "", time="night")
L(I, "Golden hour. Look how the sea's turned to honey.", "[soft sigh]", time="golden")
L(I, "Still early. The fog hasn't lifted off the water yet.", "", time="dawn")
L(I, "Midday already? Where does the morning go in this castle?", "", time="midday")
I = "season_talk"
L(I, "Spring at last. The moth orchids are out. Come and see.", "[gasp]", season="spring")
L(I, "Summer evenings here go on forever. I never want to go inside.", "", season="summer")
L(I, "Autumn always makes me want to read sad poems and drink cider.", "[soft sigh]", season="autumn")
L(I, "Winter. Candles in every window, and the longest nights. My favorite.", "", season="winter")
L(I, "The solstice feast is coming. I've already planned the menu. Twice.", "[giggle]", season="winter")

# ---------------- SECRETS / HELP / HINTS ----------------
I = "ask_secret"
L(I, "Secrets? This castle is made of them. Try the blue candles.", "[small giggle]")
L(I, "Have you tried pulling the books? Some of them don't want to come out all the way.", "", requires="not:found_lantern_nook")
L(I, "Pip knows things. If he stares at a wall, it's worth staring with him.", "")
L(I, "Some doors only appear when it rains. Isn't that lovely?", "", requires="not:found_rain_room")
L(I, "Want to see something? Come with me. Bring a candle.", "[mischievous giggle]", smin=2, requires="not:found_attic", action="lead:attic")
I = "ask_help"
L(I, "You could simply sit, you know. That's allowed here.", "[soft hum]")
L(I, "Light a candle, put on a record, call me if you get lonely.", "")
L(I, "Ask me for anything. Tea, a book, a blanket, a story. Or just my company.", "", smax=2)
L(I, "Bored? Let's bake. Or nap. Or I could read your cards.", "", smin=2)

# ---------------- MEMORY / PREFERENCES / PROMISES ----------------
I = "preference_state"
L(I, "Noted. I'll remember.", "[soft hum]", sets="pref:{entity}")
L(I, "I'll remember that. I remember everything about you. It's a problem.", "[small giggle]", smin=3, sets="pref:{entity}")
L(I, "You don't like that? Then I'll never bring it again.", "", sets="dislike:{entity}")
I = "promise"
L(I, "I'll hold you to that.", "[small giggle]", sets="promise:open")
L(I, "A promise? I'll write it in my diary.", "", smin=2, sets="promise:open")
L(I, "You promised me a walk in the rain. Today, I think.", "", requires="promise:walk_rain")
L(I, "You said you'd show me the attic rain tonight.", "", requires="promise:attic_rain")
L(I, "You never told me how that story ended. The one about your grandmother.", "", requires="topic:grandmother")

# ---------------- PIP ----------------
I = "pet_pip"
L(I, "Pip! Don't let him on the bed. [pause] Too late.", "[small giggle]", entity="pip")
L(I, "He likes you. He only sleeps on people he likes.", "[aww]", entity="pip")
L(I, "Pip, off the desk. Off. [thump] Oh, the inkwell. Pip!", "[eep]", entity="pip")

# ---------------- YES / NO answers ----------------
I = "yes"
L(I, "Good. Lovely.", "[soft hum]")
L(I, "Splendid. I'll see to it.", "")
L(I, "I hoped you'd say that.", "", smin=3)
I = "no"
L(I, "As you like.", "")
L(I, "Another time, then.", "")
L(I, "[hmph] Very well.", "[hmph]", smin=2, mood="pouty")

# ---------------- SMALLTALK / FALLBACK ----------------
I = "smalltalk"
L(I, "I'm not sure I follow, but I like hearing you talk.", "[small giggle]")
L(I, "Hmm? Say it another way. My elf ears are only ornamental today.", "[mm?]")
L(I, "I don't quite understand. Shall I fetch something? Tea fixes most things.", "")
L(I, "You've lost me. Was that about the fire? Do you mean the fire?", "[mm?]")
L(I, "Goodness. I think that went right over my head and out the window.", "[giggle]")
L(I, "I'll pretend I understood that and nod wisely.", "[small giggle]", smin=2)
L(I, "Mm. Tell me more, {pet_name}. I'm listening.", "", smin=3)
L(I, "I didn't catch that, but you said it very nicely.", "[giggle]", smin=2)

# ---------------- OPENERS (fragments) ----------------
P = "opener"
for t, cue, a, b, extra in [
    ("Of course.", "", 1, 4, {}), ("Certainly.", "", 1, 2, {}), ("Right away.", "", 1, 2, {}),
    ("Ah.", "[mm?]", 1, 4, {}), ("Oh!", "[eep]", 1, 4, {}), ("Mm.", "[mm?]", 2, 4, {}),
    ("Well.", "", 1, 4, {}), ("Goodness.", "", 1, 4, {}), ("Dear me.", "", 1, 3, {}),
    ("I daresay.", "", 1, 3, {}), ("Very well.", "", 1, 4, {}), ("Mm, {pet_name}.", "[mm?]", 3, 4, {}),
    ("Oh, {pet_name}.", "[soft sigh]", 3, 4, {}), ("Hmm.", "", 1, 4, {}), ("Splendid.", "", 1, 4, {}),
    ("[yawn] Yes.", "[yawn]", 1, 4, {"mood": "sleepy"}), ("Ooh.", "[gasp]", 1, 4, {"mood": "giddy"}),
    ("[hmph] Fine.", "[hmph]", 2, 4, {"mood": "pouty"}), ("Oh, all right.", "", 2, 4, {}),
    ("For you?", "", 3, 4, {}), ("Naturally.", "", 1, 4, {}), ("At once.", "", 1, 2, {}),
]:
    L("any", t, cue, part=P, smin=a, smax=b, **extra)

# ---------------- FLOURISHES (fragments) ----------------
P = "flourish"
for t, cue, a, b, extra in [
    ("Listen to that rain, though.", "[soft sigh]", 1, 4, {"weather": "rain"}),
    ("The storm's in a temper tonight.", "", 1, 4, {"weather": "storm"}),
    ("Mind the fog on the stairs.", "", 1, 4, {"weather": "fog"}),
    ("It's so late. Don't stay up too long.", "", 1, 4, {"time": "night"}),
    ("Isn't the light lovely just now?", "", 1, 4, {"time": "golden"}),
    ("You'd lose your head if it weren't attached, {pet_name}.", "[small giggle]", 3, 4, {}),
    ("Don't let it go cold this time.", "", 2, 4, {}),
    ("Pip will want some, mind.", "", 1, 4, {}),
    ("I'll be right here if you need me.", "", 1, 4, {}),
    ("And then you're sitting with me. That's the rule.", "[small giggle]", 3, 4, {}),
    ("You're spoiled, you know.", "[giggle]", 2, 4, {}),
    ("Mother Hesketh would scold us both.", "[small giggle]", 2, 4, {}),
    ("The castle likes it when you're cozy. So do I.", "", 3, 4, {}),
    ("Oh, it's snowing. Did you see?", "[gasp]", 1, 4, {"weather": "snow"}),
    ("The moth orchids are out, by the way.", "", 1, 4, {"season": "spring"}),
    ("Autumn makes everything taste better.", "", 1, 4, {"season": "autumn"}),
    ("Winter's for cocoa and hiding under quilts.", "", 1, 4, {"season": "winter"}),
    ("I'm terribly sleepy, forgive me.", "[yawn]", 1, 4, {"mood": "sleepy"}),
    ("I'm in such a good mood today!", "[giggle]", 1, 4, {"mood": "giddy"}),
    ("Hannon le, for asking nicely.", "", 2, 4, {}),
]:
    L("any", t, cue, part=P, smin=a, smax=b, **extra)
