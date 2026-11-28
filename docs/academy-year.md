# Wrenhaven: The Academy Year

This document describes the year at Wrenhaven Academy: the four seasons, the festivals and traditions, the weekly rhythm of classes and meals, the weather, how rooms change with the seasons, twelve small yearly story arcs, and a set of original songs. It is a companion to `docs/design_bible.md` and is written to match it. The machine-readable version of the calendar is in `data/calendar.json`.

Tone: cozy, funny and warm. Nothing in this document is sexual or violent. Elenwë's affection is always gentle and friendly.

---

## 1. The shape of the year

The year has four seasons. The bible sets a season at **7 game days** by default, so a full year is **28 game days**. At the bible's default scale (1 game day is about 96 real minutes), a year takes about 45 real hours. Players can change the season length in options, so every festival is placed by **season and day-of-season**, not by a calendar date. A festival always happens on the same day of its season, whatever the season length.

- Each game day has seven named days in a repeating week (see section 3).
- Day 7 of every season is **Restday**: no classes, a late library, and the quietest day of the week.
- Two festivals may fall on the same day. The rule is that the morning festival runs first and the evening one follows at supper. Each season has at least one free day.
- The castle decorates itself overnight when the season changes. Players wake to the new decor and Elenwë is just as delighted as they are.

### Day names

| Day | Name | Notes |
| --- | --- | --- |
| 1 | Starday | Bells ring early, students are sleepy |
| 2 | Moonday | Mother Hesketh bakes the week's first loaves |
| 3 | Tidesday | Potion-lab day; the bath water is always warm |
| 4 | Emberday | Charms practice; extra candles in the hall |
| 5 | Frithday | Market day in the courtyard |
| 6 | Mossday | Greenhouse and garden work |
| 7 | Restday | No classes; the library stays open late |

---

## 2. The four seasons

### Spring: Wakening (days 1 to 7 of spring)

- **Weather:** showers, fog, bright breaks. The rain is gentle and the sun is shy.
- **Castle decor:** wildflowers in every vase, windows propped open, dust sheets taken down.
- **Garden:** salmonberry and foxglove bloom, moth orchids flutter, wishpuffs drift over the pond, and gray whales pass offshore.
- **Elenwë:** a light cardigan, picks flowers for every room, and is giddy about everything.
- **Feel:** fresh, a little muddy, hopeful.

### Summer: Long Light (days 1 to 7 of summer)

- **Weather:** most days are clear, with sea-fog mornings that lift by lunch.
- **Castle decor:** fern fronds on the stair rails, sea-pinks in the bath, linen throws over the chairs.
- **Garden:** berries ripen, firefly ferns glow at dusk, ember lilies open along the wall.
- **Elenwë:** a sage summer dress and a wide sun hat. She suggests beach walks and is very pleased about the lemonade.
- **Feel:** slow, warm, a bit lazy, sun on the floorboards.

### Autumn: Lanterns and Leaves (days 1 to 7 of autumn)

- **Weather:** the rain returns, and the first storms start rolling in off the sea.
- **Castle decor:** maple leaves on the banisters, pumpkins by the kitchen door, apples in baskets, a candle in every window.
- **Garden:** gold maple, glowcaps in the forest, lanternberries, and fogbloom in the damp corners. King tides bring the sea right up to the gate.
- **Elenwë:** a rust-coloured shawl, cider in hand, and wistful little poems she claims not to have written.
- **Feel:** cosy, golden, slightly melancholy in the nicest way.

### Winter: Hearth and Hush (days 1 to 7 of winter)

- **Weather:** steady rain, windstorms, and the rare snowfall that settles on the statues.
- **Castle decor:** cedar garlands on every rail, red ribbons, lanterns in the windows, and a great tree in the Grand Dining Hall.
- **Garden:** snowbells, bare branches, and a pond that glows faintly under the ice, where the moonkoi drift.
- **Elenwë:** a red capelet, cocoa in both hands, and she is snuggly with everyone. At snow she is completely undone with delight.
- **Feel:** warm inside, loud wind outside, blankets everywhere.

---

## 3. The weekly rhythm

Classes run on Starday through Frithday. Mossday is gardening and the greenhouse. Restday is for rest. The times below are the castle bells, in game time.

### A typical school day

| Time | What happens | Where |
| --- | --- | --- |
| 07:00 | The hearth sprite wakes the fire; the kettle goes on | Kitchen, Study |
| 08:00 | Breakfast: porridge, toast, honey, and tea | Grand Dining Hall |
| 09:00 | First lesson block | Herbology and Alchemy Classroom, or Charms and Divination |
| 11:00 | Short break, with biscuits from the kitchen | Library balcony |
| 12:00 | Lunch: soup and bread | Kitchen nook |
| 14:00 | Second lesson block (Potions on Tidesday, Charms on Emberday) | Potion Lab, Charms Classroom |
| 16:00 | Free time: the library, the baths, or the observatory | Anywhere |
| 18:00 | Supper: the candlelit alcove, with everyone at the long table | Grand Dining Hall |
| 20:00 | Evening tea | Study or Elenwë's Room |
| 21:00 | Quiet hours begin. Wynn gently rattles the stairs | Everywhere |
| 22:00 | Lights down; the castle sleeps | Bedroom |

### The seven days

- **Starday:** the first full day of classes. Herbology is the most popular lesson.
- **Moonday:** baking day. The kitchen smells of cinnamon and Mother Hesketh is in a very good mood.
- **Tidesday:** Potions. The bath is always warm, and the lab bench gets a little messy.
- **Emberday:** Charms and Divination. The predictions are mostly wrong and always entertaining.
- **Frithday:** the courtyard market. Stalls sell wool, jam, paper, and the occasional suspicious jar.
- **Mossday:** the greenhouse and garden. Tobiah Reed insists everyone wears gloves and nobody does.
- **Restday:** no lessons. Breakfast is late, the library is open until midnight, and a free cocoa is served in the study.

### Meals

- **Breakfast:** porridge with honey, toast, and tea. Autumn adds baked apples.
- **Lunch:** soup and bread, eaten in the kitchen nook. The bread is always still warm.
- **Supper:** the candlelit alcove in the Grand Dining Hall. Mother Hesketh's stew is the highlight of the week.
- **Evening tea:** Elenwë makes it. The kettle is always on the stove, and the cups are never the same twice.

---

## 4. Weather by season

The bible's weather table gives the overall mix. Each season leans toward different weather, as follows. Weather changes gradually, over 5 to 10 real minutes.

| Season | Clear | Overcast | Fog | Drizzle | Steady rain | Storm | Snow | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Spring | 15% | 25% | 20% | 25% | 12% | 3% | 0% | Fog lifts by late morning. Rainbows are common. |
| Summer | 35% | 20% | 15% | 10% | 10% | 10% | 0% | Sea fog at dawn; storms are rare and dramatic. |
| Autumn | 5% | 25% | 15% | 20% | 20% | 15% | 0% | Storms begin at the equinox. Leaves blow in through open doors. |
| Winter | 3% | 20% | 10% | 15% | 25% | 20% | 7% | Windstorms are common. Snow is rare and treasured. |

### Weather events worth a story

- **The first rain of autumn:** Elenwë insists on a walk in it, with one umbrella and a very large hat.
- **The first snow of winter:** she drags you to the window, and the whole castle goes quiet to watch.
- **A spring fog that refuses to lift:** the lighthouse horn is heard all morning, and the academy stays in and plays board games.
- **The summer storm over the sea:** the bath windows rattle, and everyone crowds into the library to watch the lightning.

---

## 5. The festivals and traditions

There are 24 festivals, six per season. Each one has a day within its season, a short description, and the rooms where it is most visible. Moveable festivals depend on the weather and happen when the weather allows.

### Spring

1. **Window-Opening Day** (day 1). Every window in the castle is pushed open at once. The first breeze clears out the winter dust, and the library gets a good sneeze. *Visible in:* every room; the Library, the Study, and the bedroom.
2. **Moth Orchid Night** (day 3). The first orchid of the year opens after dark. Moth sprites gather around it, and their light is the only light in the greenhouse. *Visible in:* Greenhouse, grounds.
3. **Wishpuff Walk** (day 4). Students follow the wishpuffs down to the pond and each make a small wish. Elenwë always wishes for something very silly. *Visible in:* Courtyards, the Entrance Hall.
4. **Puddle Parade** (day 5). Umbrellas are compared, boots are polished, and the puddles are stepped in on purpose. *Visible in:* the Entrance Hall, the courtyards.
5. **Gray Whale Watch** (day 6). The Observatory keeps its shutters open for the migrating whales. Students bring blankets, and somebody always brings cake. *Visible in:* Observatory.
6. **The Great Shelf Sweep** (day 7, Restday). The Library is dusted from top to bottom, feathers and all. Elenwë sneezes so hard that a book falls off the balcony. *Visible in:* Library, Dungeon Archive.

### Summer

7. **Long Evening Picnic** (day 1). Lanterns are hung in the gazebo, and the whole academy eats outside until the stars come out. *Visible in:* Courtyards, Dining Hall (outdoor tables).
8. **Firefly Fern Night** (day 2). The ferns along the forest path light up one by one. Children chase them and then carefully put them back. *Visible in:* Forest edge, grounds.
9. **Sea Fog Breakfast** (day 3). A thick morning fog rolls in, and everyone eats breakfast by the window while the lighthouse horn sounds. *Visible in:* Grand Dining Hall, Observatory.
10. **Berry Pie Afternoon** (day 4). Mother Hesketh opens the kitchen door, and students help make pies with the summer berries. There is always a fight over the last slice. *Visible in:* Kitchen, Pantry.
11. **Linen Airing** (day 5). Every linen throw in the castle is hung out in the sun and smells of the sea by evening. *Visible in:* Bedroom, Study, Baths.
12. **Meteor Watch** (day 6). The Observatory opens its roof for the summer meteor shower. People lie on cushions and make up wishes. *Visible in:* Observatory, East Tower top.

### Autumn

13. **Lantern Night** (day 1). The castle's lanterns are lit all at once at dusk. A carved pumpkin appears on the kitchen step, carved by Wynn, who swears it was not her. *Visible in:* every room, the courtyards.
14. **First Rain Walk** (day 2, or the first autumn rain, whichever comes first). Elenwë takes you outside in the rain with one umbrella and a very large hat. *Visible in:* Courtyards, the forest path.
15. **Apple and Cider Day** (day 3). Apples are pressed in the kitchen and the cider is warmed with cinnamon. *Visible in:* Kitchen, Dining Hall.
16. **Glowcap Gathering** (day 4). Students go into the forest with Tobiah Reed to gather glowcaps. The rule is simple: only pick the ones with the silver rim. *Visible in:* Forest path, Greenhouse.
17. **Leaf Pressing** (day 5). Gold maple leaves are pressed flat between the pages of old books. Each book keeps one leaf as a bookmark. *Visible in:* Library, Study.
18. **First Frost Tea** (day 7, Restday, or the first frost, whichever comes first). The first frost sparkles on the windows, and the whole castle comes down to the library for a pot of tea with a little frost-sugar on top. *Visible in:* Library tea table, Study.

### Winter

19. **Cedar Garland Day** (day 1). Cedar garlands and red ribbons are hung on every rail, and the great tree is lit in the hall. *Visible in:* Grand Dining Hall, Entrance Hall.
20. **Midwinter Book Swap** (day 3). Everyone brings a book they love and swaps it for one that somebody else loves. Nobody is allowed to keep their own. Elenwë always brings a book of poems and then cries at the end. *Visible in:* Library, Study.
21. **Midwinter Feast and Window Candles** (day 4, the solstice). Every window in the castle gets a candle, and the feast is served in the hall with the longest table in the academy. *Visible in:* every room, Grand Dining Hall.
22. **Snowbell Watch** (day 5). Snowbells bloom under the frost. Students take their cocoa out to the courtyard and count them. *Visible in:* Courtyards, the garden.
23. **Storm Story Circle** (day 6). On a windy night, the castle gathers by the fire to tell stories until the storm passes. The best storyteller gets the last biscuit. *Visible in:* Library hearth, Study.
24. **Glowing Pond Walk** (day 7, Restday, or the first snow, whichever comes first). The moonkoi glow under the thin ice, and the academy walks around the pond with lanterns. When the first snow falls, Elenwë is the first one outside. *Visible in:* Pond, courtyards.

---

## 6. How the rooms change with the seasons

The castle decorates itself. Each season changes the decor, the light, and the sounds. Elenwë's room stays north, as the bible sets it, and the bedroom remains under the roof.

| Room | Spring | Summer | Autumn | Winter |
| --- | --- | --- | --- | --- |
| **Entrance Hall** | Wildflower vases; the door stays propped open | Fern fronds on the rails; a cool draught from the sea | Maple leaves and pumpkins by the door | Cedar garland, red ribbons, lanterns |
| **Library** | Dust sheets come down; a bright reading light | Long afternoons; the balcony door stays open | Candles on every table; the fire is lit earlier | Hearth lit all day; the balcony is covered in snow |
| **Grand Dining Hall** | Tulip centrepiece | Outdoor tables in the courtyard | Apples and candles; the cider jug | The great tree; the midwinter feast |
| **Kitchen and Pantry** | Fresh herbs in pots | Berry jars; pie tins | Baked apples; cinnamon | Spiced cocoa; gingerbread on the sill |
| **Herbology and Alchemy** | Seed trays; the moth orchid's jar | Drying herbs hung from the beams | Glowcap jars lined up | Frost on the glass; snowbells in a vase |
| **Charms and Divination** | Bunting of paper wishpuffs | Star charts on the ceiling | Fortune-tellers' candles; a crystal bowl | A candle in each corner; cards for snow |
| **Baths** | Sea-pink soap | Open shutters; sea air | Rain on the skylight; warm steam | Bath salts; the windows fog up |
| **Headmaster's Office** | Open window; a fresh bowl of flowers | Sun on the desk; a fan | Pumpkins on the shelf; the old map case | The fire is always going; hot cocoa on the desk |
| **Study** | Open window; wildflowers | Linen throws; cool tiles | Leaves in a jar; a candle | Blanket, red capelet, the lamp on |
| **Bedroom** | Window open to the fog; spring quilt | Lightweight linen; sea-pink pillows | Rust blanket; candles on the sill | Thick quilt; cedar garland on the bedpost |
| **Elenwë's Room** | Flowers everywhere; the cardigan on the chair | Sage dress on the hanger; sunhat | Rust shawl; cider mugs | Red capelet; cocoa and a tin of biscuits |
| **Observatory** | Gray whale charts | Meteor cushions | Autumn star maps | Long nights; the telescope is wrapped in a blanket |
| **Greenhouse** | Moth orchids; wishpuffs in the vents | Berries; firefly ferns | Glowcaps; lanternberries | Bare branches; snowbells in pots |
| **Potion Lab** | Fresh flowers in the glass | Lighter, dryer air | Smoking cauldron; the cider stock | Snow melts on the sill; warm flasks |
| **Courtyards** | Wishpuffs; puddles | Picnics; long light | Leaves; first rain | Snow on the statues; the pond ice |

### Light, sound and weather in each season

- **Spring:** soft light, birdsong in the morning, dripping gutters, the wind in the open windows.
- **Summer:** warm long afternoons, sea sound on the stone, crickets at dusk, firefly ferns at night.
- **Autumn:** golden low sun, rain on the slates, leaves on the stones, the crackle of the fire.
- **Winter:** short days, the wind howling around the tower, the hearth sprite humming, snow sounds that muffle everything.

---

## 7. Story arcs for the year

There are twelve small arcs, three per season. Each runs over a few game days, has a clear hook, a middle that sends the player to a room or two, and a payoff. None of them is a required quest: the journal records them, and they can be missed. Each arc connects to a festival.

### Spring

1. **The Missing Moth.** A moth orchid is missing a bloom, and Tobiah Reed is sure a moth took it. The player follows the moth trail through the greenhouse and the courtyard. *Payoff:* the bloom is found in Elenwë's room, pressed into a book. Festival: Moth Orchid Night.
2. **The Letter Under the Stair.** A letter addressed to "whoever finds this" is tucked under a loose stair tread. It asks for a sweater to be knitted for a cold winter. *Payoff:* the sweater appears in the Study before winter. Festival: Window-Opening Day.
3. **The Wishpuff Map.** A map of wish spots turns up in the Charms classroom, drawn by a student who has since left. *Payoff:* the player finds the pond's secret wish-stone. Festival: Wishpuff Walk.

### Summer

4. **Sea Fog Secret.** A ship's bell is heard on a foggy morning, but there is no ship. *Payoff:* it is Mother Hesketh's old handbell, rung on purpose to call the cook's cat home. Festival: Sea Fog Breakfast.
5. **The Pie Recipe.** Mother Hesketh's famous pie recipe has gone missing. *Payoff:* the recipe is found hidden in a jar of raspberry jam in the pantry, under a note from Wynn. Festival: Berry Pie Afternoon.
6. **The Firefly Lantern.** One firefly fern has stopped glowing, and the students want to know why. *Payoff:* a shy young moth sprite has been sleeping in its leaves and dims the light when it dreams. Festival: Firefly Fern Night.

### Autumn

7. **Wynn's Pumpkin.** A carved pumpkin appears on the kitchen step, and Wynn swears she did not carve it. *Payoff:* the carving is by Bartleby, who is ashamed of how good it is. Festival: Lantern Night.
8. **The Glowcap Sorting Puzzle.** Tobiah's basket of glowcaps has been mixed up, and only the silver-rimmed ones are safe. *Payoff:* the player sorts them correctly and earns a jar of lanternberry jam. Festival: Glowcap Gathering.
9. **The Lost Bookmark.** A pressed leaf bookmark slips out of a library book, with a note on the back about where it was found. *Payoff:* the note points to a forgotten reading nook in the Lantern Nook. Festival: Leaf Pressing.

### Winter

10. **The Empty Stocking.** Every winter the castle hangs one red stocking in the hall, and this winter there is one stocking too many. *Payoff:* the extra stocking belongs to the hearth sprite, who has been collecting kindnesses all year. Festival: Cedar Garland Day.
11. **The Swap That Went Wrong.** At the book swap, a book is swapped for another book with no name inside. *Payoff:* the unnamed book is Elenwë's old poetry, and she is delighted to be asked for it. Festival: Midwinter Book Swap.
12. **The Long Night Story.** A story is told at the storm circle, and it has a missing last chapter. *Payoff:* the player and Elenwë write the last chapter together, and it is read aloud at the midwinter feast. Festival: Storm Story Circle.

---

## 8. Original songs

All the songs below are original lyrics written for this project. They are meant to be sung softly, and each one is short enough to fit into a tea break. None of them is based on an existing song.

### Song 1: Lullaby for the Hearth (bedtime, winter)

> Little fire, keep the cold away,
> little hearth, hum the night to stay.
> Close the shutters, dim the lamp,
> let the rain be soft and damp.
> Sleep now, tea is cool, the stars are low,
> the castle counts its candles, slow, slow.

### Song 2: Moth-Light Song (spring evening)

> Moths come dancing, pale and round,
> over orchids, soft as sound.
> Wings like paper, lanterns small,
> flutter in the garden hall.
> Fly away, and fly back home,
> when the dark has brought you home.

### Song 3: Window-Opening Song (spring morning)

> Push the window, let it swing,
> let the wind come in to sing.
> Dust goes out and sunlight in,
> open up, the spring's begun.
> Hush the old and hail the new,
> open wide and find the blue.

### Song 4: Long-Light Song (summer afternoon)

> Warm the stones and cool the sea,
> long light lies on you and me.
> Berries red and linen dry,
> sleepy clouds go wandering by.
> Lie in the sun and let it be,
> summer's slow and so are we.

### Song 5: Firefly Fern Song (summer night)

> Ferns are lit by tiny sparks,
> one, and two, and then thearks.
> Catch the glow and let it go,
> back into the ferns below.
> Glow, little friend, so bright and small,
> the forest keeps you safe for all.

### Song 6: Lantern Night Song (autumn)

> Light the lanterns, one by one,
> from the gate to the setting sun.
> Leaves come down and rain comes too,
> but the castle glows for you.
> Hold your cup and hold your friend,
> lanterns burn until the end.

### Song 7: Frost Tea Song (first frost, autumn into winter)

> Frost upon the window glass,
> tea in the pot, the fire at last.
> Sugar on the cup like snow,
> warm your hands and bend and blow.
> Sip it slow, the night is long,
> sip it slow and sing along.

### Song 8: Midwinter Candle Song (solstice)

> One candle in each window pane,
> the longest night will end again.
> Sing the dark a gentle song,
> the light is coming, not for long, not wrong.
> Sing and share the bread and wine,
> the winter turns and then the sun is mine.

### Song 9: Storm Circle Song (windy night)

> Wind on the tower, rain on the stair,
> tell me a story, tell me there.
> Thunder rolls from far away,
> the story walks us through the day.
> Who was brave and who was kind?
> Tell it true and tell it kind.

### Song 10: Snowbell Song (first snow, winter)

> Snow comes down so soft and slow,
> little bells are in the snow.
> Count them one and count them two,
> ring them soft as the morning dew.
> Snow is quiet, snow is kind,
> snow is yours, and mine, and kind.

---

## 9. Notes for the build

- The festival and season data is in `data/calendar.json`, keyed by `season` and `day`. Code should read day-of-season, not a date.
- Decor changes are applied at the season change, and the change is shown to the player as a single overnight reveal.
- Weather-triggered festivals (First Rain Walk, First Frost Tea, Glowing Pond Walk) check the weather state first and fall back to their listed day if the weather never comes.
- The songs can be played by the sound system as soft vocal cues (non-verbal humming for Elenwë) or sung in full on festival days.
- Keep every line affectionate. Elenwë is gentle and funny, and nothing in the year is sexual or violent.
