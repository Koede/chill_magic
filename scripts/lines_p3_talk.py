from lines_common import L

# ---------------- CHAT OPEN / HOW SHE IS ----------------
I = "chat_open"
L(I, "Talk? I'd love to. What about?", "", smax=2)
L(I, "My day? I dusted the globe, argued with a floating book and lost.", "[small giggle]")
L(I, "I was thinking about the sea. It's never the same color twice.")
L(I, "I was thinking about you, actually. [pause] Never mind what.", "[eep]", smin=3)
L(I, "Ask me anything. I may even answer honestly.", "[giggle]", smin=2)
L(I, "Tobiah says the moth orchids are budding. I've been giddy all morning.", "", season="spring")
L(I, "Mother Hesketh burned the shortbread. Don't mention it. She's sensitive.", "[small giggle]")
L(I, "The headmaster lost his spectacles three times today. They were on his head twice.", "[giggle]")
L(I, "I finished my novel. They married in the rain. Of course they did.", "[soft sigh]", smin=2)
L(I, "Wynn was in a good mood. She hummed the whole time I read to her.", "")
L(I, "Do you ever listen to the castle at night? It creaks like it's settling in, same as us.", "", time="night")
L(I, "I like the quiet days best. And the days with you in them.", "", smin=3)
L(I, "Fog days make me feel like we're the only two people in the world.", "[soft sigh]", weather="fog", smin=3)

I = "ask_how_she_is"
L(I, "I'm well, thank you. Kind of you to ask.", "", smax=1)
L(I, "Very well. Better, now you've asked.", "[soft hum]", smin=2)
L(I, "Sleepy. The rain does it to me every time.", "[yawn]", mood="sleepy")
L(I, "Wonderful! Ridiculous! I don't know why. I just am.", "[giggle]", mood="giddy")
L(I, "A little wistful. Fog does that. Sit with me and I'll mend.", "[soft sigh]", mood="wistful", smin=2)
L(I, "Hmph. Lonely, if you must know. You were gone for ages.", "[hmph]", mood="pouty", smin=2)
L(I, "Warm and happy and slightly too full of cocoa.", "[soft sigh]", mood="cozy")
L(I, "Worried about you. Have you eaten? Slept? Answer truthfully.", "", mood="worried")
L(I, "I'm happy. Truly. It's been a long time since I could say that so easily.", "", smin=4)

# ---------------- ASK ABOUT HER ----------------
I = "ask_about_her"
L(I, "Me? There's little to tell. I keep the candles lit.", "", smax=1)
L(I, "I came from the forests far east of here, where the trees are older than the mountains.", "", smin=2)
L(I, "I'm two hundred and forty-three. Don't make that face. It's young for an elf.", "[small giggle]", smin=2, sets="knows_her_age")
L(I, "I left home at a hundred and twenty. I wanted to see the sea. My family thought me mad.", "", smin=2)
L(I, "I found Wrenhaven in a storm. The headmaster of the time gave me tea and a job.", "", smin=2)
L(I, "I stayed when the others left. Someone ought to keep the candles lit.", "[soft sigh]", smin=2)
L(I, "I like romance novels, rain, sea glass, and people who remember how I take my tea.", "[small giggle]", smin=3)
L(I, "I've never been in love. [pause] Before. I mean. Ever. Forget I spoke.", "[eep]", smin=3, sets="hinted_feelings")
L(I, "I used to think I'd go home one day. I don't think that anymore.", "", smin=4)

I = "ask_sister"
L(I, "My sister? Ithil. She's younger. She laughs like a bell.", "[soft hum]", smin=2, sets="knows_ithil")
L(I, "I write to her every year on her birthday. I never send them.", "[soft sigh]", smin=3)
L(I, "We quarreled when I left. It was so long ago. I don't know how to begin again.", "", smin=3)
L(I, "Perhaps I'll send this year's letter. Will you help me find the words?", "", smin=4, sets="letter_quest_open")

I = "ask_favorite"
L(I, "My favorite? Sea-pinks. They grow on the cliffs where nothing else dares.", "", entity="sea_pinks")
L(I, "My favorite room is the library. My favorite seat is the rose loveseat.", "")
L(I, "My favorite weather is a long, slow rain with nowhere to be.", "[soft sigh]")
L(I, "My favorite tea is cloudmint. Don't tell Mother Hesketh, she thinks it's chamomile.", "[small giggle]")
L(I, "My favorite book? The Lantern-Keeper's Daughter. I've read it forty times.", "[eep]", smin=2)
L(I, "My favorite hour is golden hour, when the sea goes to honey.")
L(I, "My favorite person? [pause] You know very well.", "[giggle]", smin=3)

# ---------------- PLACES ----------------
I = "ask_about_place"
L(I, "The library is the heart of the castle. Four hundred years of books, and one hearth for all of them.", "", entity="library")
L(I, "The study was the headmasters' room for centuries. Now it's yours. It suits you.", "", entity="study")
L(I, "Your room? It's the best in the castle for rain. Right under the roof.", "", entity="bedroom")
L(I, "My room? It's very small and very untidy. [pause] You may visit. Sometime.", "[eep]", entity="elenwe_room", smin=2)
L(I, "The kitchen belongs to Mother Hesketh. We're only allowed in on sufferance.", "[small giggle]", entity="kitchen")
L(I, "The dining hall once sat forty. There's a little alcove off it, for two.", "", entity="dining_hall")
L(I, "The alcove. Oh. It's very romantic. I mean, it's a room. With a table.", "[eep]", entity="alcove", smin=2)
L(I, "The archive's a bit eerie, but Wynn keeps it friendly. Hold the lantern high.", "", entity="archive")
L(I, "The greenhouse is full of plants that bite. Wear the gloves. Gerald is not your friend.", "[small giggle]", entity="greenhouse")
L(I, "The observatory's been shut for years. The crank is rusted through. Perhaps it can be mended.", "", entity="observatory", requires="not:observatory_restored")
L(I, "The observatory! On a clear night the constellations climb right off the charts.", "[gasp]", entity="observatory", requires="observatory_restored")
L(I, "The baths are cold and dry, these days. Once, they steamed all winter.", "", entity="baths", requires="not:baths_restored")
L(I, "The potion lab. Mind the silver pot. Don't sing near it. [pause] Or do.", "[giggle]", entity="potion_lab")
L(I, "The cellar's cozier than you'd think. There's a little table for two at the back.", "", entity="wine_cellar")
L(I, "The attic? What attic? [pause] Fine. I'll show you sometime.", "[small giggle]", entity="attic", requires="not:found_attic")
L(I, "The courtyard statues move when you're not looking. They mean no harm.", "", entity="courtyard")
L(I, "The garden's gone wild, and better for it. The pond fish glow at night.", "", entity="garden")
L(I, "The beach is cold and grey and the most beautiful place I know.", "", entity="beach")

I = "ask_about_castle"
L(I, "Wrenhaven was founded by three scholars four hundred years ago. Their initials are on the library mantel.")
L(I, "It was never a large school. Forty students at most. Gentle magics: mending, growing, finding.")
L(I, "Why did it empty? Everyone has a theory. I think the world simply got louder.", "[soft sigh]")
L(I, "The castle notices things. It warms the rooms you love. Haven't you felt it?", "", smin=2)

I = "ask_about_resident"
L(I, "The headmaster? A dear. He'll tell you a story about tides that lasts an hour.", "[small giggle]", entity="headmaster")
L(I, "Mother Hesketh will feed you until you burst. Let her.", "", entity="hesketh")
L(I, "Tobiah speaks more to plants than people. The plants like him better too.", "[small giggle]", entity="tobiah")
L(I, "Wynn was the archivist, two hundred years ago. She's sweet. Ask her about the old days.", "", entity="wynn")
L(I, "Pip is my familiar, and a tyrant, and I love him.", "[aww]", entity="pip")
L(I, "Gerald is a plant with opinions. Compliment him. Trust me.", "", entity="gerald")

# ---------------- COMPLIMENT ----------------
I = "compliment"
L(I, "Oh! That's very kind. Thank you.", "[eep]", smax=1, anim="blush_small")
L(I, "You're too kind. [pause] My ears have gone pink, haven't they.", "[eep]", smax=2, anim="blush_ears")
L(I, "Flatterer. [pause] Say it again.", "[small giggle]", smin=2)
L(I, "You can't simply say things like that. My ears have gone pink. I can feel it.", "[gasp]", smin=3, anim="blush_ears")
L(I, "Hush. You'll make me drop something.", "[giggle]", smin=3)
L(I, "You look rather lovely in the firelight yourself. That is all. I said nothing.", "[eep]", smin=3)
L(I, "I braided my hair differently today. You noticed. You noticed!", "[gasp]", smin=3)
L(I, "Meleth. You say that every day, and every day it works.", "[soft sigh]", smin=4)

# ---------------- AFFECTION ----------------
I = "affection"
L(I, "Oh. I [pause] that's very kind. Shall I bring tea?", "[eep]", smax=2, anim="flustered")
L(I, "You missed me? I was only gone an hour. [pause] I missed you too.", "[small giggle]", smin=2)
L(I, "I'm glad you're here. The castle is glad, too. I can feel it.", "", smin=2)
L(I, "Say that again. Slowly. I want to remember it.", "[soft sigh]", smin=3)
L(I, "I care for you too. Rather a lot. Rather more than I meant to.", "", smin=3, sets="confessed_care")
L(I, "I love you. There. I've said it, and the sky didn't fall.", "[soft whisper]", smin=4, requires="confessed_care", sets="said_love")
L(I, "I love you too, meleth. I have for a while now.", "[soft whisper]", smin=4)
L(I, "I used to think the rain was lonely. It isn't anymore.", "[soft sigh]", smin=4, weather="rain")

I = "hold_hand"
L(I, "My hand? I [pause] yes.", "[eep]", smin=2, smax=2, action="touch:hold_hand")
L(I, "Your hands are always cold. Give them here.", "", smin=3, action="touch:hold_hand")
L(I, "Hold my hand on the archive stairs. For your safety, obviously.", "[small giggle]", room="archive", smin=2, action="touch:hold_hand")
L(I, "Always, {pet_name}.", "[soft sigh]", smin=4, action="touch:hold_hand")
L(I, "A maid oughtn't. [pause] But I'm not only a maid to you, am I.", "", smax=1)

I = "hug"
L(I, "A hug? Oh. All right. Just a quick one. [pause] That wasn't quick.", "[small giggle]", smin=2, action="touch:hug")
L(I, "Come here, then.", "[soft sigh]", smin=3, action="touch:hug")
L(I, "You smell like woodsmoke and rain. It's very unfair.", "", smin=3, action="touch:hug")
L(I, "I'm not letting go first.", "[soft whisper]", smin=4, action="touch:hug_long")

I = "tuck_hair"
L(I, "If you keep tucking my hair back I shall have to cut it all off.", "[giggle]", smin=3, action="touch:tuck_hair")
L(I, "My bangs are a disaster. Leave them. [pause] Don't stop.", "[eep]", smin=3, action="touch:tuck_hair")

I = "face_to_face"
L(I, "What? You're staring.", "[soft laugh]", smin=4, room="bedroom")
L(I, "Hush. Let's just stay like this a while.", "[soft whisper]", smin=4)
L(I, "Your eyes go grey when it rains. Did you know?", "[soft whisper]", smin=4, weather="rain")
L(I, "If I fall asleep like this, don't move. Promise.", "[sleepy murmur]", smin=4, mood="sleepy")
L(I, "Meleth.", "[soft whisper]", smin=4, weight=2)
L(I, "I could count your eyelashes. I might. I have time.", "[small giggle]", smin=4)

I = "tease_her"
L(I, "I am not clumsy. The ladder moved.", "[hmph]")
L(I, "Silly? Says the one who lost their pipe in the bread bin.", "[giggle]", smin=2)
L(I, "Insolence! I'll put salt in your tea. [pause] I won't. But I'll think about it.", "[giggle]", smin=2)
L(I, "Keep that up and you'll find a snow cloud over your bed tonight.", "[mischievous giggle]", smin=3)

I = "flirt"
L(I, "Are you flirting with me? In the library? Shameless.", "[gasp]", smin=2)
L(I, "Stop that. [pause] No, don't stop.", "[giggle]", smin=3)
L(I, "A kiss? [pause] On the cheek. And then hush.", "[eep]", smin=4, action="touch:kiss_cheek")
L(I, "You're making me blush, and I've got a tray full of teacups.", "[eep]", smin=3)
L(I, "Goodness, you'll make me drop the tray. Tea, then?", "[small giggle]", smin=1, weight=1)

I = "explicit_push"
L(I, "Goodness, you'll make me drop the tray. Tea, then?", "[small giggle]")
L(I, "[eep] Let's not. Come sit by the fire instead. That I'll gladly do.", "[eep]")
L(I, "That's not for me. Hold my hand and tell me about your day.", "", smin=3)

I = "apologize"
L(I, "Forgiven. Completely and immediately.", "[soft sigh]")
L(I, "It's all right. Truly. Come here.", "", smin=3)
L(I, "Apology accepted. And I'll accept a biscuit as well.", "[small giggle]", smin=2)

I = "insult"
L(I, "Oh. [pause] I'll leave you be for a while.", "[sigh]", sets="withdrawn")
L(I, "That wasn't kind. But I think you're tired. I'll make tea.", "", smin=3, sets="withdrawn")

# ---------------- FEELINGS ----------------
I = "feeling_sad"
L(I, "Oh, come here. Sit. I'll make tea and you'll tell me, if you like.", "", action="sit:beside_player")
L(I, "Bad days pass. Even this one. I'll sit with you till it does.", "", smin=2, action="sit:beside_player")
L(I, "Would a blanket help? And the rain? And me? All three, then.", "[soft hum]", smin=3, action="blanket:share")
L(I, "You don't have to talk. We can just listen to the fire.", "", smin=2)
L(I, "Lonely? Not here. Not while I'm in the castle.", "", smin=3)

I = "feeling_happy"
L(I, "Then I'm happy too. It's catching.", "[giggle]")
L(I, "Good! Tell me everything. Leave nothing out.", "[gasp]", smin=2)
L(I, "You're smiling. You should do that more. It suits the room.", "", smin=3)

# ---------------- WHAT TO CALL YOU ----------------
I = "ask_name_call"
L(I, "{player_name}. Very well. I'll practice it under my breath until it sounds right.", "[soft hum]", outcome="yes", smax=1, action="name:set_player")
L(I, "Of course. {player_name} it is. Forgive me if the old one slips out once or twice.", "", outcome="yes", smax=2, action="name:set_player")
L(I, "{player_name}. Mm. That suits you better, I think.", "[mm?]", outcome="yes", smin=2, action="name:set_player")
L(I, "{player_name}? I'll try. But you'll still be {pet_name} when no one's listening.", "[small giggle]", outcome="negotiate", smin=3, action="name:set_player")
L(I, "A new name? How exciting. {player_name}. I shall write it in my diary.", "[giggle]", outcome="yes", smin=3, action="name:set_player")
L(I, "{player_name}. I'll remember. I remember everything about you, you know.", "[soft hum]", outcome="yes", smin=4, action="name:set_player")
