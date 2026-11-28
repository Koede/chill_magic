"""Elenwë's hand-painted Wrenhaven tarot: 78 cards.
Columns: card_id, name, arcana, suit, image, upright, reversed, elenwe_upright, elenwe_reversed, stage_note
Reversals are always gentle: a pause, not a disaster.
"""
import csv, os

MAJOR = [
 ("The Fool", "A student with a lantern stepping onto the cliff path at dawn, a cat at their heels", "New beginnings, trust, a first step", "Hesitation, waiting for the right moment", "The Fool. Someone setting off with only a lantern and good faith. That's you, I think.", "Not yet, says the Fool. The path will wait."),
 ("The Magician", "The founder rune-carver at a desk: a candle, a quill, a teacup and a piece of sea glass", "Skill, will, using what you have", "Untapped talent, scattered focus", "Everything you need is already on the table. Look.", "You've the tools. You just haven't picked them up."),
 ("The High Priestess", "A veiled figure in the Lantern Nook, a closed book on her knee", "Intuition, quiet knowing, secrets", "Ignoring your own instincts", "She knows something she isn't saying. Trust your quiet feeling.", "Listen to yourself a little more. You're cleverer than you think."),
 ("The Empress", "Mother Hesketh, apron dusted with flour, among loaves and herbs", "Nurture, abundance, comfort", "Forgetting to care for yourself", "Abundance. Warm bread, full cups. Someone is looking after you.", "You look after everyone but you. Eat something."),
 ("The Emperor", "The old headmaster at his yew desk, the tide clock behind him", "Structure, steadiness, protection", "Rigidity, too many rules", "Steadiness. A good foundation under your feet.", "Loosen your collar. Not everything needs a rule."),
 ("The Hierophant", "Three founders around the library hearth, initials carved above", "Tradition, learning, shared wisdom", "Making your own way", "Old wisdom. The kind passed hand to hand.", "Perhaps the old way isn't your way. That's all right."),
 ("The Lovers", "Two figures under one umbrella on the cliff path in the rain", "Love, harmony, a meaningful choice", "A choice still being weighed", "The Lovers. Oh. [pause] It means a meaningful choice. Mostly.", "Something's still being decided. Hearts take time."),
 ("The Chariot", "A supply boat cutting through a storm toward the cove", "Determination, momentum, homecoming", "Losing direction, needing rest", "Push on. The harbor's in sight.", "Rest the oars a moment. You've rowed so far."),
 ("Strength", "Elenwë kneeling to calm Pip, puffed up and hissing, with one gentle hand", "Gentle courage, patience, kindness", "Self-doubt", "Strength, but the soft kind. That's the best kind.", "You're braver than you feel today."),
 ("The Hermit", "A figure in the observatory with one red candle, the dome open to the stars", "Solitude, reflection, inner light", "Loneliness, too long alone", "A little quiet time to think. Good for the soul.", "Don't stay up in the tower alone too long. Come down to the fire."),
 ("Wheel of Fortune", "The orrery turning, planets and moons in brass", "Change, cycles, a turn of luck", "A slow season before the turn", "The wheel turns. Something good's coming round.", "The wheel's slow this season. It still turns."),
 ("Justice", "A balance scale on the map table, a quill on one side and a teacup on the other", "Fairness, truth, balance", "Imbalance, being too hard on yourself", "Fairness. Things will come right.", "Be fairer to yourself. You're your own harshest judge."),
 ("The Hanged One", "A figure dangling happily upside down from the library ladder, reading", "Pause, new perspective, surrender", "Stalling, resisting a pause", "Turn things upside down. You'll see them new.", "You're hanging about. Sometimes that's exactly right."),
 ("Death", "Autumn maple leaves falling into the courtyard fountain", "Endings that make room, transformation", "Holding on to what's finished", "Don't fret. It only means an ending that makes room for something new.", "Let something go. It's ready, even if you aren't."),
 ("Temperance", "A figure pouring tea from one cup to another without spilling", "Balance, moderation, patience", "Too much of one thing", "Patience and balance. A well-brewed pot.", "Too much coffee, perhaps? I'm only reading the card."),
 ("The Devil", "Gerald the pitcher plant, smug, surrounded by biscuits", "Temptation, habits, indulgence", "Breaking free of a habit", "Temptation. Mine is biscuits. What's yours?", "You're slipping a little leash. Good."),
 ("The Tower", "Lightning striking the East Tower; inside, everyone is safe and having cocoa", "Sudden change, a shake-up", "A storm passing over", "A sudden change. But look, everyone inside is safe and warm.", "The storm's passing over. It's already easing."),
 ("The Star", "The observatory dome open on a clear night, one bright star over the sea", "Hope, renewal, calm after the storm", "Hope that's hiding, not gone", "The Star. Hope, after a long night. I like that one for you.", "The hope is still there, just behind the clouds."),
 ("The Moon", "Fog over the cliffs, the lighthouse beam sweeping, glowcaps in the grass", "Dreams, mystery, uncertainty", "Fog lifting, things becoming clear", "The Moon. Mysteries and dreams. Things aren't quite what they seem.", "The fog's lifting. You'll see clearly soon."),
 ("The Sun", "A rare sunny day: a picnic in the gazebo, the pond glittering", "Joy, warmth, success", "Joy that's a little shy", "The Sun! Joy. Warmth. A picnic kind of card.", "The sun's coming. Just a little later than hoped."),
 ("Judgement", "The castle's three restored rooms lighting up at once, dust lifting into sparkles", "Awakening, renewal, a calling", "Self-doubt before a fresh start", "An awakening. Something you thought was asleep is waking.", "Don't doubt yourself. You're ready to begin again."),
 ("The World", "Wrenhaven from above, every window lit, rain falling softly on the roofs", "Completion, belonging, wholeness", "Nearly there, one step more", "The World. Wholeness. Belonging. You're home.", "Nearly home. One step more."),
]

SUITS = [
 ("Cups", "teacups", "feelings, love, friendship"),
 ("Wands", "candles", "energy, creativity, warmth"),
 ("Swords", "quills", "thoughts, words, decisions"),
 ("Pentacles", "sea glass", "home, comfort, the everyday"),
]
RANKS = ["Ace", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Page", "Knight", "Queen", "King"]

# Per suit, per rank: (image, upright, reversed, elenwe line)
MINOR = {
 "Cups": [
  ("A single steaming teacup on a windowsill in the rain", "A new feeling, an open heart", "Feelings kept to yourself", "A fresh cup. A new feeling, just poured."),
  ("Two teacups touching on a saucer", "Partnership, mutual care", "A small misunderstanding", "Two cups, side by side. A partnership card. [eep] Shuffle again."),
  ("Three friends clinking cocoa mugs in the kitchen", "Celebration, friendship", "Needing a little time alone", "A celebration! Friends and cocoa."),
  ("A figure ignoring three teacups, staring at the rain", "Contemplation, a little boredom", "Re-engaging with the world", "Someone's offering you something. Have you noticed?"),
  ("Three spilled cups, two still standing", "Disappointment, regret", "Moving past a disappointment", "Some tea spilled. But look, two cups still stand."),
  ("A child offering a teacup of wildflowers", "Nostalgia, sweetness, memories", "Living in the present", "Old memories, sweet ones. Like a smell from childhood."),
  ("Seven teacups floating in fog, each holding something different", "Dreams, many choices", "Clarity about what you want", "So many choices in the fog. Choose the one that feels warm."),
  ("A figure leaving eight stacked cups behind, walking toward the sea", "Moving on, seeking more", "Uncertainty about leaving", "Walking away from something to find something better."),
  ("A contented figure before nine full teacups", "Contentment, a wish granted", "Small wants unmet", "The wish card! Something you hoped for, coming true."),
  ("Two figures under a rainbow over the castle, ten cups in the arch", "Happiness, home, harmony", "Harmony being rebuilt", "Ten cups. A happy home. [soft sigh] I like this one."),
  ("A page holding a teacup with a tiny fish peeking out", "A sweet surprise, a gentle message", "Shyness", "A little surprise is coming. A sweet one."),
  ("A knight riding through rain holding out a teacup", "Romance, an offer of the heart", "Hesitation in love", "A romantic gesture. Someone riding through the rain for you."),
  ("A queen by the fire cradling a covered teacup", "Compassion, emotional warmth", "Giving too much of yourself", "The Queen of Cups. Kindness. I'd like to be her."),
  ("A king on a rocky shore, calm while the sea churns", "Emotional steadiness, calm wisdom", "Feelings bottled up", "Calm in the storm. That's what you are to me."),
 ],
 "Wands": [
  ("A single candle catching flame in the dark", "Inspiration, a spark", "A spark not yet caught", "A spark! A new idea, just lit."),
  ("A figure holding a candle, looking out at the dark sea", "Planning, looking ahead", "Fear of the unknown", "Planning. Looking ahead. Where will you go?"),
  ("Three candles in a window, ships on the horizon", "Expansion, waiting for good news", "Delays", "Candles in the window, waiting for ships. Good news is on its way."),
  ("Four candles around a garland in the courtyard", "Celebration, home, festivity", "A quieter celebration", "A festival! Garlands and candles. The solstice card."),
  ("Five students in a mock duel with lit candles", "Friendly competition, bustle", "Avoiding conflict", "A bit of friendly squabbling. Like you and me over chess."),
  ("A rider returning, candle held high, crowd cheering", "Victory, recognition", "Doubt about your success", "Victory! Well done, you."),
  ("A figure defending a hill with one candle against six", "Standing your ground", "Feeling overwhelmed", "Stand your ground. Gently, but firmly."),
  ("Eight candle flames streaking through the night like comets", "Swiftness, news in motion", "Waiting, slowness", "Things are moving fast. Letters, news, rushing."),
  ("A weary figure guarding a candle in the wind", "Resilience, nearly there", "Exhaustion", "You're tired, but nearly there. Hold the candle steady."),
  ("A figure carrying ten candles up the stairs", "Burden, responsibility", "Setting down a load", "You're carrying too much. Let me take some."),
  ("A page gazing in wonder at a candle flame", "Curiosity, enthusiasm", "Restlessness", "Curiosity! Someone who wants to know everything. You."),
  ("A knight galloping with a torch along the beach", "Adventure, passion", "Impatience", "Adventure. Let's go to the beach in the rain."),
  ("A queen with a cat on her lap and a candle in hand", "Warmth, confidence, charm", "Self-doubt", "The Queen of Wands has a cat on her lap. She's me, obviously."),
  ("A king beside a great hearth, fire roaring", "Leadership, vision", "Overbearing", "A bold leader. Warm, but rather loud."),
 ],
 "Swords": [
  ("A single quill dipped in ink, light breaking through clouds", "Clarity, a breakthrough", "Muddled thoughts", "Clarity! A new idea cuts through the fog."),
  ("A blindfolded figure with two quills crossed, calm sea behind", "A difficult choice, stalemate", "Indecision easing", "A hard choice. Take off the blindfold. Look at both."),
  ("Three quills piercing a paper heart, rain falling", "Sorrow, a hurt", "Healing from a hurt", "A sad card. But it passes, like rain."),
  ("A figure asleep on a chaise, quills on the wall", "Rest, recovery", "Restlessness", "Rest. You need a nap. The card says so. Not me. The card."),
  ("A figure collecting quills after an argument", "A conflict, a hollow win", "Making peace", "Someone won an argument but lost something. Make it up."),
  ("A small boat crossing calm water, six quills in the bow", "Moving on, calmer waters", "Unfinished business", "Calmer waters ahead. You're crossing over."),
  ("A figure tiptoeing away with five quills, leaving two", "Sneakiness, strategy", "Coming clean", "Someone's sneaking. Was it you who ate the last scone?"),
  ("A figure in a circle of eight quills, blindfolded but unbound", "Feeling stuck, self-limiting thoughts", "Freedom, seeing a way out", "You feel trapped, but look. You could walk right out."),
  ("A figure sitting up in bed at night, nine quills on the wall", "Worry, sleepless nights", "Worries easing", "Worry keeping you awake. I'll sit with you."),
  ("Ten quills on the ground at dawn, the sun rising", "An ending, rock bottom, then dawn", "Recovery", "It looks dramatic, but see the sunrise? It's over now."),
  ("A page with a quill, watching the sky keenly", "Curiosity, new ideas", "Gossip", "Someone curious. And possibly a little nosy."),
  ("A knight charging through wind with a raised quill", "Ambition, rushing ahead", "Slow down", "Charging ahead! Mind you don't trip."),
  ("A queen with a quill, clear-eyed, by an open window", "Honesty, independence", "Coldness", "Clear and honest. She says what she means."),
  ("A king at a writing desk, judgment in hand", "Authority, fairness", "Harshness", "Fair and wise. Like the headmaster, when he's awake."),
 ],
 "Pentacles": [
  ("A single piece of blue sea glass in an open palm", "A new opportunity, a gift", "A missed chance, soon found again", "A gift. Something small and lovely, just found."),
  ("A figure juggling two sea-glass pieces on the beach", "Balance, adaptability", "Too many things at once", "Juggling things. You're doing well."),
  ("Three craftsmen restoring the observatory", "Teamwork, craftsmanship", "Working alone", "Building something together. Like restoring a room."),
  ("A figure clutching four sea-glass pieces tightly", "Security, holding on", "Loosening your grip", "Holding on tight. Sometimes that's right."),
  ("Two figures in the snow outside a lit window", "Hardship, feeling left out", "Coming in from the cold", "Out in the cold, but look. There's a warm window right there."),
  ("A figure giving sea glass to another", "Generosity, sharing", "Giving too much", "Generosity. Someone sharing what they have."),
  ("A gardener resting on a hoe, admiring his plants", "Patience, long-term growth", "Impatience", "Patience. Tobiah's card. Things grow slowly here."),
  ("A figure polishing sea glass at a workbench", "Skill, diligent work", "Perfectionism", "Practice and care. You're getting better at everything."),
  ("A figure in the garden with a bird, nine glass pieces in the vines", "Comfort, self-sufficiency, luxury", "Needing to slow down", "Comfort and contentment. A lovely garden card."),
  ("A family by the hearth, ten glass pieces on the mantel", "Home, legacy, belonging", "Rebuilding a home", "Ten pieces of sea glass on the mantel. Home. Family. Wrenhaven."),
  ("A page studying a piece of sea glass", "Study, new skills", "Daydreaming", "A student, learning. Like you, with your spells."),
  ("A knight on a slow horse in the rain", "Reliability, routine", "Stuck in a rut", "Steady and dependable. Plodding along nicely."),
  ("A queen in a garden chair, sea glass in her lap, a rabbit nearby", "Nurturing, practical care", "Neglecting yourself", "A nurturing card. A warm home and good food."),
  ("A king in a cozy chair surrounded by things he loves", "Contentment, a well-made life", "Too comfortable to move", "Comfort and plenty. Everything just as you like it."),
 ],
}

OUT = os.path.join(os.path.dirname(__file__), "..", "data", "tarot.csv")
cols = ["---", "card_id", "name", "arcana", "suit", "image", "upright", "reversed", "elenwe_upright", "elenwe_reversed"]
n = 0
with open(OUT, "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(cols)
    for i, (name, img, up, rev, eu, er) in enumerate(MAJOR):
        cid = f"MAJ_{i:02d}"
        w.writerow([cid, cid, name, "major", "", img, up, rev, eu, er]); n += 1
    for suit, emblem, theme in SUITS:
        for r, rank in enumerate(RANKS):
            img, up, rev, el = MINOR[suit][r]
            cid = f"{suit[:3].upper()}_{r + 1:02d}"
            name = f"{rank} of {suit} ({emblem})"
            er = f"Reversed. {rev}. It's only a pause, not a problem."
            w.writerow([cid, cid, name, "minor", suit, img, up, rev, el, er]); n += 1
print(n, "cards")
