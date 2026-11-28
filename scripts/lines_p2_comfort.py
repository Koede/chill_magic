from lines_common import L

# ---------------- LIGHT THING ----------------
I = "light_thing"
L(I, "The fire? Gladly. Luma, hearthe.", "[soft crackle]", entity="fire", outcome="yes", action="light:fire")
L(I, "Let me build it properly. Kindling first, then the oak.", "", entity="fire", outcome="yes", smax=2, action="light:fire")
L(I, "A fire. Yes. The room's gone grey and cold without one.", "", entity="fire", outcome="yes", weather="rain", action="light:fire")
L(I, "There. Listen to it catch. Isn't that the best sound?", "[soft sigh]", entity="fire", outcome="yes", smin=2, action="light:fire")
L(I, "Would you like to try? The matches are on the mantel.", "", entity="fire", outcome="negotiate", smax=1)
L(I, "Candles, then. Luma, small. And another. And one more for luck.", "[soft hum]", entity="candle", outcome="yes", action="light:candles")
L(I, "I'll light the rose ones. They make everything softer.", "", entity="rose_candle", outcome="yes", smin=3, action="light:rose_candle")
L(I, "The blue candle? Hold it near the walls. You'll see why.", "[small giggle]", entity="blue_candle", outcome="yes", smin=2, action="light:blue_candle")
L(I, "Lavender. Oh dear. You know that one makes me sleepy.", "[yawn]", entity="lavender_candle", outcome="yes", action="light:lavender_candle")
L(I, "More light? It's a dark one today. Of course.", "", outcome="yes", weather="storm", action="light:candles")
L(I, "Every candle in the room? You are a romantic, aren't you.", "[giggle]", outcome="yes", smin=3, action="light:all_candles")

# ---------------- EXTINGUISH ----------------
I = "extinguish"
L(I, "Snuffed. The smoke smells like birthdays, don't you think?", "", outcome="yes", action="extinguish:{entity}")
L(I, "I'll bank the fire. It'll keep till morning.", "", entity="fire", outcome="yes", time="night", action="bank:fire")
L(I, "Darkness, then. Just the rain and us.", "[soft whisper]", outcome="yes", smin=4, weather="rain", action="extinguish:all")
L(I, "All of them? I'll leave one. For courage.", "", outcome="negotiate", smin=2, action="extinguish:all_but_one")

# ---------------- TIDY ----------------
I = "tidy"
L(I, "Tidying is my favorite thing. After you. Don't tell anyone.", "[small giggle]", outcome="yes", smin=3, action="tidy:room")
L(I, "I'll put the books back. All fourteen of them, by the look of it.", "", outcome="yes", action="tidy:room")
L(I, "Leave it with me. Go and sit somewhere comfortable.", "", outcome="yes", action="tidy:room")
L(I, "The study? Never. You'd never find anything again. You like it this way.", "", outcome="refuse", room="study", smin=2)

# ---------------- MUSIC ----------------
I = "play_music"
L(I, "Music. Shall I choose? I'll choose.", "[soft hum]", outcome="yes", action="music:elenwe_pick")
L(I, "Something slow, for the rain.", "", outcome="yes", weather="rain", action="music:rain_slow")
L(I, "The waltz. No, don't make that face. You'll like it.", "[giggle]", outcome="yes", smin=2, action="music:waltz")
L(I, "The record with no label? Absolutely not. Any other one.", "[eep]", outcome="refuse", requires="found_singing_record")
L(I, "Wind the gramophone for me, would you? My arm's tired from dusting.", "", outcome="negotiate", room="study")
L(I, "I'll hum instead. It's cheaper than records.", "[humming melody]", outcome="yes", smin=3)
I = "stop_music"
L(I, "Quiet it is. The rain can play instead.", "", outcome="yes", action="music:stop")
L(I, "Oh. I was enjoying that. [pause] Very well.", "[hmph]", outcome="yes", smin=2, action="music:stop")

# ---------------- SIT TOGETHER ----------------
I = "sit_together"
L(I, "Sit? Oh, I oughtn't. [pause] Just for a moment, then.", "", outcome="yes", smax=1, action="sit:near_player")
L(I, "May I sit? Oh, that's lovely.", "[soft sigh]", outcome="yes", smin=2, action="sit:beside_player")
L(I, "I'd like that. My feet would like it most of all.", "[small giggle]", outcome="yes", smin=2, action="sit:beside_player")
L(I, "Budge up, then.", "", outcome="yes", smin=3, action="sit:beside_player")
L(I, "Of course. Here, closer. The fire's warmer this side.", "", outcome="yes", smin=3, action="sit:close")
L(I, "I was hoping you'd ask.", "[soft hum]", outcome="yes", smin=3, action="sit:close")
L(I, "Always.", "[soft sigh]", outcome="yes", smin=4, action="sit:lean_on_player")
L(I, "On the window seat? We'll be able to watch the rain together.", "", outcome="yes", weather="rain", smin=2, action="sit:beside_player")
L(I, "In a moment. Let me finish this shelf, or it'll haunt me.", "", outcome="negotiate", room="library")
L(I, "[hmph] Only because you asked nicely. I'm still cross.", "[hmph]", outcome="yes", mood="pouty", smin=2, action="sit:beside_player")

# ---------------- SHARE BLANKET ----------------
I = "share_blanket"
L(I, "Your hands are cold. Here, under the blanket.", "", outcome="yes", smin=2, action="blanket:share")
L(I, "Budge up. You're hogging the quilt.", "[small giggle]", outcome="yes", smin=2, action="blanket:share")
L(I, "Under the blanket? With you? I [pause] yes. Yes, all right.", "[eep]", outcome="yes", smin=2, smax=2, action="blanket:share")
L(I, "Oh, that's warm. You've been hoarding the warmth, haven't you.", "[soft sigh]", outcome="yes", smin=2, action="blanket:share")
L(I, "I was hoping you'd offer. I was getting chilly.", "", outcome="yes", smin=3, action="blanket:share")
L(I, "There. Now I'm tucked in, and you're tucked in, and the rain can do as it likes.", "[soft hum]", outcome="yes", smin=3, weather="rain", action="blanket:share")
L(I, "Let me tuck you in first. Arms in. There.", "", outcome="yes", smax=1, action="blanket:tuck_player")
L(I, "A blanket? I'll fetch one. It wouldn't be proper to share.", "", outcome="negotiate", smax=1, action="fetch:blanket")
L(I, "Come here, then. Both of us under the fur. My favorite.", "", outcome="yes", smin=4, action="blanket:share")
L(I, "It's snowing and you want to share a blanket. Perfect. Perfect.", "[giggle]", outcome="yes", weather="snow", smin=2, action="blanket:share")

# ---------------- NAP TOGETHER ----------------
I = "nap_together"
L(I, "A nap? I [pause] I'll sit beside you while you rest. That's proper.", "[eep]", outcome="negotiate", smax=1, action="sit:near_player")
L(I, "You rest. I'll keep watch and wake you for supper.", "", outcome="negotiate", smax=1, action="sit:near_player")
L(I, "Just for a moment. Wake me if the world ends.", "[yawn]", outcome="yes", smin=2, action="nap:together_chair")
L(I, "A little nap on the sofa. Just a little one.", "[sleepy murmur]", outcome="yes", smin=2, action="nap:together_chair")
L(I, "[yawn] I thought you'd never ask. Budge up.", "[yawn]", outcome="yes", mood="sleepy", smin=2, action="nap:together")
L(I, "In bed? With you? [pause] Only to nap. Only to nap.", "[eep]", outcome="yes", smin=3, smax=3, room="bedroom", action="nap:together_bed")
L(I, "Under the covers. Ooh, they're cold. Hold still, you're warm.", "[giggle]", outcome="yes", smin=3, action="nap:together_bed")
L(I, "Listen to the rain on the roof. We'll be asleep in a minute.", "[sleepy murmur]", outcome="yes", smin=3, weather="rain", room="bedroom", action="nap:together_bed")
L(I, "The attic, in this rain? Oh, that's the best idea you've ever had.", "[gasp]", outcome="yes", smin=2, weather="rain", room="attic", action="nap:together")
L(I, "Come here, meleth. Let's not wake until supper.", "[soft whisper]", outcome="yes", smin=4, action="nap:together_bed")
L(I, "I'm not tired. [yawn] Well. Perhaps a little.", "[yawn]", outcome="yes", smin=2, time="afternoon", action="nap:together")
L(I, "Not now, I've bread rising. Give me an hour and I'm yours.", "", outcome="refuse", smin=2, time="morning")
L(I, "A nap in the Rain Room. Of course. Where else?", "[soft sigh]", outcome="yes", smin=3, room="rain_room", action="nap:together")

# ---------------- WAKE UP / BEDTIME ----------------
I = "wake_up"
L(I, "Mm? I wasn't sleeping. I was resting my eyes.", "[sleepy murmur]", mood="sleepy")
L(I, "Five more minutes. You're too comfortable.", "[sleepy murmur]", smin=3)
L(I, "Oh! Is it evening? How long was I out? You let me sleep!", "[eep]")
L(I, "[yawn] Good morning, or good evening. One of those.", "[yawn]", smin=2)
L(I, "You were watching me sleep. Don't deny it.", "[small giggle]", smin=3)
I = "bedtime"
L(I, "Bed, then. I'll turn down the covers and warm the sheets.", "", outcome="yes", smax=2, action="bedtime:prepare")
L(I, "Into bed. Arms in. I'll tuck you in like a proper pastry.", "[giggle]", outcome="yes", smin=2, action="bedtime:tuck_in")
L(I, "Shall I stay till you fall asleep? I'll read to you.", "", outcome="yes", smin=3, action="bedtime:stay")
L(I, "Good night, {pet_name}. I'll leave one candle lit.", "[soft whisper]", outcome="yes", smin=3, action="bedtime:tuck_in")
L(I, "Stay? [pause] I'll stay. Just until you're asleep. Probably.", "[soft whisper]", outcome="yes", smin=4, action="bedtime:stay_together")

# ---------------- SMOKE TOGETHER: the pipe cough bit ----------------
I = "smoke_together"
# first time
L(I, "Me? Oh, I couldn't. [pause] Well. Just once.", "", outcome="yes", smin=2, requires="not:pipe_tried", sets="pipe_tried", action="pipe:elenwe_try")
L(I, "Goodness! How do you do that without dying?", "[cough]", part="full", outcome="neutral", smin=2, requires="pipe_coughed_first", anim="pipe_cough_big")
L(I, "Is that how you [cough] No. Absolutely not. Here, take it back.", "[cough]", outcome="neutral", smin=2, anim="pipe_cough_big")
# early repeats
L(I, "I was distracted. Again, please. I'll do it properly this time.", "", outcome="yes", smin=2, requires="pipe_tried", action="pipe:elenwe_try")
L(I, "[cough] It's the blend. It's a very strong blend.", "[cough]", outcome="neutral", smin=2, requires="pipe_tried", anim="pipe_cough")
L(I, "Don't laugh. Don't you dare laugh. [cough]", "[laugh]", outcome="neutral", smin=2, requires="pipe_tried", anim="pipe_cough_laugh")
L(I, "My eyes are watering. I'm fine. I'm entirely fine.", "[cough]", outcome="neutral", smin=2, requires="pipe_tried", anim="pipe_cough_laugh")
# middle stage
L(I, "Watch, I shall disgrace myself again.", "[small giggle]", outcome="yes", smin=3, requires="pipe_tries_5", action="pipe:elenwe_try")
L(I, "Told you. [cough] Some of us were not made for pipes.", "[laugh]", outcome="neutral", smin=3, requires="pipe_tries_5", anim="pipe_cough_laugh")
L(I, "One day I'll do it beautifully, and you'll be so jealous.", "[giggle]", outcome="neutral", smin=3)
L(I, "Pass it here. I'm a glutton for punishment.", "[small giggle]", outcome="yes", smin=3, action="pipe:elenwe_try")
# later stage: the small puff
L(I, "Oh! A heart! Did you see? It was a heart! [cough] Oh, drat.", "[gasp]", outcome="neutral", smin=3, requires="pipe_tries_10", sets="pipe_heart", anim="pipe_small_puff")
L(I, "A little wren! Look, it's flying! I did that!", "[gasp]", outcome="neutral", smin=3, requires="pipe_tries_10", anim="pipe_small_puff")
L(I, "Perfect. Perfectly perfect. [pause] [cough] Don't say anything.", "[cough]", outcome="neutral", smin=3, requires="pipe_heart", anim="pipe_small_puff_cough")
# hand back
L(I, "Here, take it back before I embarrass the whole castle.", "[small giggle]", outcome="neutral", smin=2, action="pipe:hand_back")
L(I, "Your turn. Show me how it's done, show-off.", "", outcome="neutral", smin=2, action="pipe:hand_back")
L(I, "Back to you, {pet_name}. My lungs have had their adventure.", "[laugh]", outcome="neutral", smin=3, action="pipe:hand_back")
# refuse
L(I, "Not tonight. My pride is still recovering from last time.", "[small giggle]", outcome="refuse", smin=2, requires="pipe_tried")
L(I, "Smoke? With you? I'd rather watch. You're better at it.", "", outcome="refuse", smax=1)

# ---------------- SMOKE SHAPE ----------------
I = "smoke_shape"
L(I, "A shape? Figura. Moths, I think. They suit the lavender.", "[soft hum]", outcome="yes", action="smoke:moths")
L(I, "Figura. There. A little whale, swimming to the ceiling.", "[giggle]", outcome="yes", smin=2, action="smoke:whale")
L(I, "Hearts? You're shameless. [pause] Figura.", "[giggle]", outcome="yes", smin=3, action="smoke:hearts")
L(I, "Snowflakes, for the season. Figura.", "", outcome="yes", season="winter", action="smoke:snowflakes")
