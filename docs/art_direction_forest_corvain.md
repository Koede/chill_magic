# Art direction: the forest and Corvain

Status: build-ready design decisions, 20 Dec 2026. Docs only. Written for the four build threads working on the forest, the Corvain alley and buildings, the crowd villagers and the interactables.

Read with: `docs/world_plan.md` (what the places are and who lives there), `docs/design_bible.md` section 13 "Art identity" and section 20 rows 45, 51 to 54 (look, quality bar, budgets), `docs/lighting-presets.md` (the nine presets), `docs/interaction_plan.md` (how things are used). This doc does not change any of Forest's confirmed decisions. Where it picks a number, the number is a decision to build to; tune it in engine and record the change here. **Forest, 20 Dec: "don't settle on regular defaults, set the randomizer up a bit."** **Forest, 21 Dec, clarifying: "I meant in terms of the choices you make."** So the design picks themselves avoid the safe, expected answer: section 1b lists each obvious default and the bolder pick that replaces it, and the sections below are written to those picks. The randomizer in section 8 stays as well: every number for a repeated thing (trees, stones, buildings, roofs, villagers, props) is the centre of a seeded random range, and section 8's ranges and wildcards win over any single value elsewhere in this doc.

The forest and Corvain get equal weight. Each has the same seven parts in the same order (composition, sightlines, layers and silhouettes, materials, light, whoa moments, budget and cuts), so a builder for one place can read the other as a mirror.

---

## 1. The one idea

**The forest is a living graveyard that has swallowed its dead; Corvain is a town built from wrecked ships, coiled round a well of lanterns, and it gives you the sea at the end.**

The walk is one long breath. The forest swallows you (you walk into it through a fallen giant's hollow trunk), lets you breathe once at the graveyard clearing, then closes again on the switchbacks until a wind-thrown root plate tears the canopy open on the sea. Corvain starts open at the top, then winds you tighter and tighter down the corkscrew round the Lantern Well (warmer, busier, louder, closer eaves) until the whale-jaw arch releases everything at once: the courtyard, the ocean and Gull Rock Light. Every decision below serves that rhythm: **close, open, close, flicker, warm, tighter, tighter, release.**

---

## 1b. The bold picks (Forest, 21 Dec: no regular defaults)

Each row names the safe answer a first pass would reach for, and the pick that replaces it. Eight for each place. These are decisions; the sections below are written to them. All of them stay inside Forest's confirmed decisions (misty PNW forest with a graveyard in the first clearing and Wynn's grave; a corkscrew alley of fish-scale roofs and chunky timber, a pavilion and courtyard facing the sea and Gull Rock Light).

### Forest
| # | Safe default | Bold pick |
| --- | --- | --- |
| F1 | A tunnel of young trees into the forest | **The Throat.** You enter the forest by walking through a fallen giant cedar: hollow, 3 m bore, 28 m long, floor of soft red rot and moss, daylight coming through knot-holes in coin-sized spots. Foxfire veins glow in it at night. The trail sign is nailed to its mouth. |
| F2 | Gravestones standing in grass | **The Lifted Graveyard.** The trees have taken the graves. About half the stones are held up in roots and trunks, from knee height to 4 m overhead; some are split, with the halves at different heights. You walk among the stones and under them. Iron grave rails are swallowed in bark. |
| F3 | A lych-gate and a ruined stone chapel | **Grown gate and Stump Chapel.** The gate is two cedars that grew together into an arch, with an old iron gate fused into the bark of both. The chapel is a giant cedar stump, 9 m across and 7 m tall, hollowed into a room with a carved door, one round window and a bell hanging from a living branch that grows out of its rim. |
| F4 | Wynn's grave on the ground under a tree | **Wynn sleeps aloft.** Her stone is the highest lifted one, cradled 3 m up in the fork of the forest's only big-leaf maple, open-book carving facing the path. A ladder of root-steps climbs to it, and the fresh flowers are left on the top step. Her glow sleeps up in the fork; when she wakes, she drifts down like a falling leaf. |
| F5 | Plain blue night | **Foxfire night.** At night, fungus veins on logs, stumps, the Throat and the chapel glow faint teal (`#4FE0B5`), and the fog takes a violet tint (`#3A3358`). The forest at night is teal and violet, never flat blue. |
| F6 | Trees are just trees | **Watching trees.** About 1 in 12 old trunks has a face half-formed in the bark, readable only in raking light (golden hour, a held lantern, a spell's flash). They never move. After the leshen is beaten, their eyes are closed. |
| F7 | The sea glimpsed through gaps in trunks | **The root plate.** Switchback leg 2 climbs over the torn-up root plate of a wind-thrown fir (5 m tall disc of roots and stones, steps worn into it). From its crest, the hole the tree tore in the canopy shows the sea, the brightest thing on screen. Leg 3 keeps a softer, fogged second view. |
| F8 | Painted posts or stones as trail markers | **Antler markers.** The way is marked by old antlers nailed high on trunks, chalk-pale against the bark; side trails by crossed antlers. After the leshen, the antlers sprout moss and tiny white flowers (the world plan's "Leshen's gift"). |

### Corvain
| # | Safe default | Bold pick |
| --- | --- | --- |
| C1 | Slate or wood fish-scale roofs | **Pearl-scale roofs.** The scales are glazed ceramic. Dry, they read as slate or weathered cedar. Wet, a thin-film sheen wakes in them (pearl, green and rose, driven by the shared `wet` value), so in rain the whole town shimmers like the side of a fish. |
| C2 | New heavy timber framing | **Ship-bone timber.** Every chunky beam is salvaged hull timber: slightly curved, tar-black, with old stripes of hull paint and fragments of painted ship names and numbers. Every building wears at least one fragment of a name. |
| C3 | A spiral street round a solid hill | **The Lantern Well.** The knoll is hollow: an old sea cave whose roof fell in long ago. The corkscrew winds round an open shaft 14 m across. The alley's inner side is a heavy rail over the drop, broken by houses that cling to the well wall or bridge across it. Hundreds of lines cross the shaft carrying lanterns, laundry and pennants. At the bottom is a dark tide pool, joined to the sea by a hidden tunnel; at high tide it breathes up spray and a low boom. |
| C4 | Ordinary oil lanterns | **Jelly lanterns.** Each lantern is a glass bell with a slow-drifting amber jellyfish of light inside. The lantern lighter wakes them with a tap of a long brass rod instead of a flame; they dim and sink at dawn. |
| C5 | An octagonal pavilion | **The hull pavilion.** The pavilion's roof is an old fishing boat turned keel-up on six carved posts. Its keel points straight at Gull Rock Light like a sight line. Replaced planks are patched with pearl scales. |
| C6 | A plain arch into the courtyard | **The whale-jaw arch.** The last threshold from the alley to the courtyard is a pair of whale jawbones, 6 m tall, lashed together at the top with rope and hung with one jelly lantern. |
| C7 | The lighthouse beam simply sweeps | **The beam ripple.** At night, each sweep of the lighthouse beam catches the pearl scales, and a wave of glints runs up the spiral, loop by loop (a shader reads the beam's angle; no extra lights). |
| C8 | Grey chimney smoke | **Trade smoke.** Each trade's chimney smokes its own faint colour: the wand shop violet with sparks, the bakery warm white, the tailor's dye-vats rose, the inn amber, homes grey. From the forest's view bench you can read the alley by its smoke. |

---

## 2. Shared foundations (both places)

### 2.1 Look
- Same art identity as the castle (bible row 45 and section 13): painted-stylised colour, soft rounded shapes, smooth silhouettes, nothing photographic, nothing blocky. Outdoor ground, rock, walls, roofs and paving use `shaders/style_surface.gdshader` (world-space drawn grain, no UVs, no pictures) wherever a surface is bigger than 2 m. This is the main reason the outside fits the model budget.
- Light is soft two-tone: a lit side and a shadow side that never drops to black. Shadows are cool (blue-grey outside), lit faces warm or neutral by preset. No hard ink outlines; edges are read by value contrast and fog.
- **Fog is the main tool of both places.** It sets mood, layers depth into flat planes, hides the draw distance and carries colour. Every view is composed as three to four value planes separated by fog: dark near, mid, pale far, sky.

### 2.2 Outdoor palette (extends section 13's families)
Large surfaces stay in neutrals; saturation belongs to small things, exactly as indoors.

| Family | Hex | Where |
| --- | --- | --- |
| Basalt | `#2F3134` | cliffs, retaining walls, graveyard stones (base) |
| Weathered stone | `#7E7A70` | lichened stones, chapel, steps |
| Cedar bark | `#7A4B2E` (castle cedar) | red cedar trunks, shingles |
| Fir bark | `#4E3F35` | Douglas fir, hemlock trunks |
| Deep needle | `#26372A` | far canopy, hemlock |
| Mid needle | `#3A5236` | near canopy, firs |
| Moss lit | `#7D9040` | moss in light, on stones and branches |
| Moss shade | `#4F6238` (castle moss) | moss in shade |
| Fern | `#56713A` | sword fern, salal |
| Skunk-cabbage yellow | `#D8B83E` | the one warm wild accent in the forest, wet hollows only |
| Fog day | `#C8D1D2` | fog colour, morning and drizzle |
| Fog dusk | `#8C8FA8` | fog colour at dusk |
| Fog night | `#2E3850` | fog colour at night |
| Sea grey-green | `#4E6461` | sea, day |
| Foxfire | `#4FE0B5` | night fungus veins, low intensity only (F5) |
| Fog night, forest | `#3A3358` | violet night fog in the forest (F5) |
| Pearl sheen | `#E8E2F0` to `#9FD3C2` to `#E8B9C0` | thin-film hue on wet roof scales (C1) |
| Hull stripe | `#8C3B3B` `#2F4A5A` `#D8C39A` | faded paint on ship-bone timber (C2) |
| Ghost-light | `#A9C8EE` | graveyard ghost glow, wisps (sits next to Wynn's `#BDDBFF`) |
| Lime-wash | `#E6DCC6` | Corvain wall plaster |
| Ochre wash | `#C9A86A` | Corvain wall plaster, second colour |
| Shell rose | `#C8998D` | Corvain wall plaster, third colour |
| Tarred timber | `#2E241D` | Corvain frames, posts, beams |
| Honey oak | `#A98857` (castle) | rails, shutters, shop fronts |
| Slate | `#3B4046` (castle) | roof scales, base roof colour |
| Cedar shingle | `#8A6A4E` | roof scales, second roof colour |
| Wren teal | `#2F6470` (castle) | doors, one accent per building |
| Oxblood | `#5A2F2A` (castle) | doors, awnings |
| Mustard | `#B98A3C` (castle) | awnings, signs |
| Sea-glass | `#7FA39A` | shutters, window frames, Corvain's own accent |
| Candle amber | `#FFB65C` (castle) | every lantern and window glow |

Rules: the forest uses no Corvain wall or accent colours, except the one bench plaque and trail notes. Corvain uses forest greens only on moss, window boxes and the tree at the pavilion. The amber of lanterns is the single colour that runs from the castle gate to the docks, so the player learns "amber means people".

### 2.3 Light by time and weather
These map to the existing presets in `data/lighting-presets.json`. Fog distance is where the fog reaches full colour (the visual draw distance). Both places read the shared clock and weather, no second clock.

| Preset | Forest | Corvain |
| --- | --- | --- |
| dawn | Fog day, full at 45 m. Shafts not yet on. Trunks are flat silhouettes in 3 grey planes. Birds start. | Lanterns still lit at half, being snuffed top to bottom. Windows dark except the bakery (ground floor, top of the alley). |
| morning | **Signature forest light.** Fog full at 60 m, sun shafts (god-rays) through gaps on the switchbacks, cool silver, moss glowing lit-green where a shaft lands. | Clean silver light, lime-wash walls bright, shadows blue. Shops open, awnings out. Best time for colour. |
| golden_hour | Low amber sun from the west, from behind and left on the switchbacks; trunks rim-lit on one side. Fog warms to `#D9C3A3`. Fog full at 70 m. | **Signature Corvain light.** Sun skims the outer walls of the corkscrew, roofs glow, the sea turns gold. The lighthouse is still unlit. |
| dusk | Fog dusk, full at 35 m. First wisps appear on side trails. The graveyard's ghost-light starts. | Lantern lighter walks down; lanterns come on one by one, top to bottom (world plan). Inn windows glow. Sky blue-orange behind the lighthouse; **the lighthouse lamp comes on at dusk + 2 in-game minutes**, seen from the pavilion. |
| night | Violet fog (F5), full at 25 m on the path, 18 m on side trails. The only light: moon (cool, low), foxfire veins, ghost-light, wisps and the player's own lantern or spell. Never pitch black: ambient floor of 0.12. | Amber pools under each lantern, stacked up the corkscrew; dark between them is blue, not black. Lighthouse beam sweeps every 8 s; each sweep runs a ripple of glints up the pearl roofs (C7). Shops shut, inn lit. |
| drizzle | Fog day, full at 40 m, drip sound, wet sheen 0.4 on stones and bark. | Wet sheen 0.5 on paving, puddle shader in the alley's low corners, awnings out. |
| heavy_rain | Fog full at 28 m, water pours through the Throat's knot-holes in strings, canopy drips in heavy streaks along the path edge; creatures stay in. | **The pearl roofs are fully awake (C1): the town shimmers.** Rain sheets off the scales in strings at the eaves; villagers under awnings (world plan "rain shelter"); inn windows steamed. |
| storm | Wind sway doubled on crowns, lightning lights the trunks as white silhouettes for a frame. Side trails feel unsafe but stay walkable. | Sea white-capped, lighthouse beam visible by day, shutters bang. The courtyard view is the storm's best shot. |
| snow | Thin white on crowns and the ground's upper faces (existing `snow_cover.gdshader`), fog bright. | Snow on roof scales and rail tops only; paving stays dark and wet where walked. |

---

## 3. The walk: pacing

Times are at the castle's walking speed (rooms use `walk` about 1.0 m/s); a run halves them. Target: **gate to courtyard about 6 minutes walking, 3 running.** Each beat has a job.

| # | Beat | Length | Time | Job | Feel |
| --- | --- | --- | --- | --- | --- |
| 1 | Castle gate and the WRENHAVEN sign | 10 m | 10 s | Threshold. Last castle amber behind you. | Open, grey sky |
| 2 | Hemlock approach, then the Throat (F1) | 45 m | 45 s | Compression made literal: 17 m of dense hemlock, then 28 m inside the fallen giant's hollow trunk. | Close, dark |
| 3 | **The first clearing and graveyard** | 35 m across | 40 s+ | First release. Sky returns; the grown gate frames the Stump Chapel and the lifted stones. Optional lingering. | Open, hushed |
| 4 | Old-growth switchbacks (3 legs) | 100 m | 100 s | The cathedral. Giant trunks, ferns, shafts. Side trail mouths branch here. Leg 2 climbs the root plate (F7) to the first sea view. | Tall, slow |
| 5 | The view bench | 5 m | stop | One mossy bench with a framed slot of sea and Corvain's roofs far below. Teaser only: you see roofs, not the alley. | Pause |
| 6 | Forest edge and the stair-bridge | 20 m | 20 s | Trees thin to salal and wind-bent shore pines; amber of the first Corvain lantern ahead. | Brightening |
| 7 | Corvain top gate and the bakery | 15 m | 15 s | Arrival. Open top landing, the whole bay below for a moment. | Open, warm |
| 8 | The corkscrew, quarters 1 to 4 | 150 m | 150 s | Shop after shop, denser and closer each quarter. | Tighter, louder |
| 9 | **Whale-jaw arch, courtyard and hull pavilion** | 25 m | stop | Release. Ocean, Gull Rock Light; look back at the stack. | Wide, still |
| 10 | Left to the docks | 40 m | 40 s | Working harbour, boats, then the shore steps (shore zone). | Open, breezy |

Rules for pacing:
- **No beat longer than 60 seconds without a change** of light, width or view. Legs of the switchbacks are each under 40 m.
- **Loading doors** (world plan Q9 default: one scene per zone) sit at beats 6 to 7 (forest to Corvain, inside the stair-bridge's covered middle) and at beat 10's shore steps. Never at a reveal.
- **The sea is shown in a planned order:** torn open from the root plate's crest (switchback leg 2), glimpsed again softer (leg 3), framed with Corvain's roofs (view bench), held for a moment from the top gate, then withheld for the whole corkscrew, then given in full at the courtyard. Builders must not open any other sea view on the corkscrew's inner side.

---

## 4. The forest

### 4.1 Composition
- **Shape of the route:** gate, a short hemlock approach and the Throat heading north-west (beat 2), the clearing (beat 3), then three switchback legs dropping south toward the sea (beat 4), the view bench at the last corner, then the edge. Total drop from gate to forest edge: 30 m, mostly on the switchbacks (about 1 in 4 on the legs, flatter landings at each turn).
- **The path is always readable**: a packed earth path 1.8 m wide, lighter than its edges (`#8A7458` earth in the style shader with needle litter), edged by a low line of stones or roots. Side trails are 1.0 m, darker, unedged, and start behind something (a fallen log, a split boulder, a pair of leaning trunks), so finding them is a small reward.
- **Side trails** (to the leshen's clearing, hidden glades) leave from switchback legs 1 and 3 only. Two mouths, not more. Each is marked by an anomaly the eye catches in fog: a pale birch-like snag, a ring of mushrooms, a trail note pinned to a trunk.

### 4.2 Sightlines and reveals
- **Gate view:** from the gate the path runs into dark hemlock and, 17 m in, the round black mouth of the Throat (F1), with the trail sign nailed beside it. At the Throat's far end, a disc of daylight: the clearing. Place nothing bright before it.
- **The clearing reveal (beat 3):** you step out of the Throat to face the **grown gate** (F3), two cedars fused into an arch 4 m tall with the iron gate swallowed in their bark. Through it, on the same axis, stands the **Stump Chapel** (F3), 28 m away across the graveyard, its round window catching the sky and its bell on a living branch. The clearing is about 35 by 30 m, rounded, with the trees around it taller than at any other point so it reads as a room with the sky for a ceiling.
- **Inside the graveyard (F2):** 18 to 24 stones. Half stand in the ground, leaning in at most three directions; the other half are lifted by roots and trunks at knee, chest, head height and up to 4 m, so the eye reads the clearing in three heights. One split stone has its halves 2 m apart, one in the ground and one in a trunk. At dusk and night mist rises from each grave in a slow thread instead of lying flat.
- **Wynn's grave (F4)** sits off-axis, front right, in the only big-leaf maple in the forest: a wide, moss-draped crown, the one warm, broad silhouette among needles. Her stone, carved with an open book, is cradled 3 m up in the maple's fork, the highest of the lifted stones. A ladder of root-steps climbs to it; fresh flowers (dusty rose `#B86A6E`, the only flowers in the clearing) lie on the top step. Her sleeping glow rests in the fork.
- **Switchbacks:** each leg turns the view 150 to 180 degrees. Leg 1 faces inland (only trunks), leg 2 climbs the root plate (F7) and, at its crest, the torn canopy shows the sea (the first view), leg 3 faces the sea with a wider, fog-softened window. Corners are flat landings with one feature each: a nurse log, a split boulder, the view bench.
- **View bench (beat 5):** the bench faces a slot cut between a cedar and a boulder: sea in the top third, Corvain's roof scales and its coloured trade smoke (C8) in the lower third, 120 m away and 40 m below. No lighthouse here: it is saved for the courtyard.

### 4.3 Species, layers and silhouettes
The forest is read by its **trunks**, not its crowns. Crowns are mostly implied: dark masses that melt into fog overhead. This is both the look (a cathedral of columns) and the budget.

Five tree kinds, no more:

| Kind | Role | Silhouette rule |
| --- | --- | --- |
| Western red cedar | The giants. Switchbacks, clearing edge. 1.6 to 2.4 m wide at the base. | Flared, buttressed base, fibrous vertical bark (painted stripes in Cedar bark), drooping J-shaped branch sprays. Crown mostly lost in fog. |
| Douglas fir | Tall straight columns, the "nave". | Straight, deeply furrowed dark bark (Fir bark), no branches below 8 m. Count: the most numerous trunk. |
| Western hemlock | The tunnel and the understory canopy. | Smaller, dense, nodding top leader (the tip droops; this is the one tell). Branches reach the ground. |
| Big-leaf maple | One tree only, at Wynn's grave. | Broad, spreading, moss sleeves on every limb, licorice ferns along branches. The warm odd one out. |
| Shore pine | Forest edge only (beat 6). | Short, wind-bent away from the sea, flat-topped. Announces the coast before you see it. |

Plus a dead snag (pale grey, broken top) for side-trail marks, and a nurse log (fallen cedar with a row of seedlings on top).

**Four layers**, all present in every view:
1. **Columns** (canopy trunks): 70 percent of the visual mass. Trunk spacing 6 to 12 m on the switchbacks, 3 to 5 m in the tunnel.
2. **Mid** (hemlock, vine maple): fills between trunks at 4 to 10 m height, breaks up the columns, carries most of the green.
3. **Shrub** (sword fern, salal, a little Oregon grape): knee to hip height, on both edges of the path; it is the path's frame. Ferns lean toward the path, never across it.
4. **Ground** (moss, needle litter, roots, mushrooms): moss covers rocks, roots and logs, and climbs the north side of trunks to 1.5 m. Skunk cabbage only in two wet hollows (switchback corner 2 and the side-trail mouth on leg 3), as the forest's one yellow.

Moss rules: moss is on everything old and still (stones, logs, roots, the grown gate's iron, the Stump Chapel's rim) and on nothing new (the bench's seat, the path, Wynn's flowers). Every bench and sign has moss on its feet and top corners only.

Creatures and night: wisps are small (palm-sized) ghost-light points with a soft halo and a trail; pixies are tiny silhouettes in a green-gold glow. Neither is allowed to be the brightest thing on screen except when you face it. The leshen's clearing is darker than the path, with antlered silhouettes worked into dead branches so the player half-sees it before it moves.

### 4.4 Materials
- Bark is drawn, not scanned: two colours plus vertical stroke grain on the style shader (cedar) or deep diamond furrows (fir). Bark is never noisy at 2 m; detail is in the silhouette (flare, buttress, moss sleeve).
- Foliage: needle sprays as leaf cards with two greens (Mid needle lit, Deep needle shadow), never faceted blobs (section 13). Ferns are solid curved fronds, 7 to 9 fronds per plant, three shapes.
- Stones: Weathered stone with moss in the joints (style shader `moss` 0.5 to 0.8). Graveyard stones are rounded-top, thick (12 to 18 cm), chipped edges, three shapes mixed.
- Wet: drizzle and rain raise `wet` on stone and bark only; moss stays matte.

### 4.5 The forest's whoa moments (four)
1. **Out of the Throat** (beat 3): stepping from the dark hollow trunk into the clearing, the grown gate framing the Stump Chapel, stones hanging in the trees around you. At dusk and night the mist threads rise from the graves and the foxfire wakes.
2. **The root plate crest** (switchback leg 2): climbing over the torn roots, the canopy hole opens on bright sea. It must be the brightest thing on screen for that moment.
3. **Morning shafts on the switchbacks:** sun shafts through the canopy landing on moss, the fog lit in bands. This is the forest's screenshot.
4. **Wynn's glow at night:** a soft blue light sleeping in the maple's fork, drifting down like a falling leaf when she wakes; when she walks with you (world plan), the path ahead lights blue.

### 4.6 Forest budget and cuts
- **Tree meshes:** 5 kinds, 2 shape variants each at most (10 meshes), shared by scale and rotation. Large class (bible row 54): up to 12,000 triangles at full detail; generated lower levels for distance (Godot mesh LOD on), and trunks beyond 45 m are simple tapered columns. Placed with `MultiMeshInstance3D` per kind.
- **Instance counts per view:** at most 60 trunks visible, 150 fern and shrub instances, 1 ground decal sheet per 10 m of path. Fog hides everything beyond the fog distance in 2.3; nothing is drawn past it.
- **Pictures:** one shared 1024 px atlas for all needle cards, one 512 px for ferns and shrubs, one 512 px for mushrooms and graveyard details. Bark, ground, stone and moss use the style shader (no pictures).
- **New model data for the forest: at most 4 MB of glb in total** (trees, the Throat, root plate, ferns, stones, grown gate, Stump Chapel, bench, antlers, mushroom set). The game is already at the 400 MB ceiling, so this is a hard cap.
- **Cut (do not build):** grass, deciduous trees other than the one maple, flowers outside Wynn's grave, rivers or streams (a single wet hollow is enough), animals other than banana slugs, birds as sound only, ravens as one silhouette on the chapel, any sky view of a full tree crown, any second graveyard, a stone chapel or lych-gate (F3 replaces them), any path lighting by lamps (the forest's only lights are the castle's gate lantern, foxfire, wisps and Wynn).

---

## 5. Corvain

### 5.1 Composition: the corkscrew
- **Shape.** The alley spirals clockwise as you descend ("down and to the right"), wrapped round a rocky knoll between the forest edge and the bay. **1.25 turns, centreline radius 19 m, length about 150 m, drop 20 m** (an average of 1 in 7.5, with three short flights of 4 to 6 steps at the quarter points and ramps between).
- **Two sides, round the Lantern Well (C3).** The **inner side** (your right hand going down) is the well: a heavy timber rail over a 14 m shaft, broken every 15 to 25 m by a house clinging to the well wall or a bridge-house spanning to the far side. Across and below you see the other loops' rails, doorways and lanterns; lines of lanterns, laundry and pennants cross the shaft at every height. The **outer side** (your left) is a continuous row of buildings with their backs to the cliff and bay.
- **Width** narrows as you descend: quarter 1 is 4.0 m between fronts, quarter 2 is 3.4 m, quarter 3 is 3.0 m, quarter 4 is 2.6 m with upper floors jettied out over the alley until eaves are 1.2 m apart. Each quarter point opens into a small landing about 6 m wide that juts over the well with one feature (a well with a crank, a stair to a doorway, a bench, a noticeboard).
- **Density** grows with each quarter: quarter 1 has three gaps between outer buildings (sea slots), quarter 2 has one, quarters 3 and 4 have none. Signs, lanterns, washing lines and window boxes double each quarter. By quarter 4 the alley is a covered, lantern-lit canyon, the well is a web of lines below the bridges, and the sea is gone, except as the tide pool's boom.
- **Who goes where** (so the building threads can place shops): quarter 1, the bakery at the top gate and the noticeboard; quarter 2, the wand shop (landing 1) and the cloak shop; quarter 3, the outfit shop(s) and fitting room, the fortune-teller; quarter 4, the inn (largest frontage, two storeys of steamed windows) just before the whale-jaw arch. Homes fill the rest. The harbour master's office is on the docks.

### 5.2 Sightlines and reveals
- **Top gate (beat 7):** an open landing with a low wall. The whole bay is visible once, but from above and in daylight it shows only roofs and the harbour, not the lighthouse: the knoll and the first loop's chimneys sit in front of Gull Rock. Rule: the lighthouse is never visible before the courtyard.
- **The three gaps in quarter 1:** each frames a narrow vertical slot of sea and the lower loops' roofs. They teach the spiral: you see where you are going to be.
- **Look across and down, never out:** from quarter 2 onward the reward views are **into the well**: the loops above and below, lantern lines crossing the shaft at every height, bridge-houses, coloured trade smoke drifting up the shaft, and the black tide pool at the bottom. Every quarter point must have one view across the well composed as layers of rails, lanterns and roofs.
- **The pavilion and courtyard (beat 9):** the alley's last bend passes under the inn's jetty and ends at the **whale-jaw arch** (C6). You walk out of the dark canyon into the courtyard (about 18 by 14 m, paved), and the **hull pavilion** (C5) stands at the courtyard's sea edge: an upturned fishing boat on six carved posts, 7 m long, with a bench ring underneath facing the water. The arch's exit axis runs under the pavilion's keel, which points like a sight line at **Gull Rock Light, 1.2 km offshore**, which sits just left of centre in the frame with the Sisters' sea stacks to its right. 
  - **Foreground rule:** in a 100 degree cone from the arch toward the sea, nothing in the courtyard is taller than the 0.95 m sea rail, except the pavilion's front posts and keel (which frame and point at the lighthouse). No trees, lamps, stalls or villagers stand in that cone (crowd and interactable threads: this is a no-spawn zone). The courtyard's lanterns hang on the two side walls.
  - **Looking back** from the pavilion: the whole corkscrew stacked up the knoll, loop above loop, framed in the whale jawbones, windows and lanterns layered, roofs scaled down toward the top, and the forest edge dark above it all. Light it so at dusk this is a wall of amber points.
- **The docks:** turning left from the courtyard, a ramp and steps lead down 6 m to the harbour. Docks are flat, open, wide, the opposite of the alley: piles, nets, three or four boats, the harbour master's hut. The shore steps leave from the far end.

### 5.3 Buildings: silhouette rules
Corvain is tavern-house storybook, not gingerbread. Every building follows these rules:
1. **Pearl fish-scale roofs (C1).** Steep (50 to 60 degrees), with round-ended glazed scale shingles drawn by the style shader (not modelled per scale) and a thin-film sheen that grows with `wet`. Roofs flare at the eaves, sag slightly at the ridge, and carry one feature each: a dormer, a chimney, a little turret, or a cat-slide down to a ground-floor bay. Roof colours: two thirds slate, one third cedar shingle, with mossy patches on the north faces. A painted roof colour (teal, oxblood, mustard, sea-glass) only as a choice made by the player at the scaffolds (world plan "Choices stay").
2. **Chunky ship-bone timber (C2).** Salvaged hull posts and beams 20 to 25 cm thick, slightly curved, tar-black with old hull-paint stripes and fragments of ship names, visible on every frontage: a heavy ground-floor frame, jettied upper floors on brackets, diagonal braces. Wall infill is lime-wash, ochre or shell-rose plaster between timbers. No building is plaster without timber.
3. **Big railings.** Every balcony, stair and the sea rail uses the same rail: 12 cm square tarred posts, honey oak top rail 14 cm wide, turned balusters at 30 cm spacing. Rail height 0.95 m.
4. **Height:** 2 storeys at quarter 1, 2 to 3 at quarters 2 and 3, 3 storeys with a fourth gable at quarter 4 and the inn. Every building leans 1 to 2 degrees, never two neighbours the same way.
5. **Shop fronts:** a wide multi-pane bay window on the ground floor (glow amber at dusk and night), a door in wren teal, oxblood or honey oak, a hanging sign on an iron bracket. Every sign is a painted object with words on it (bible: no floating labels).
6. **One accent per building.** A building gets one accent colour (door or shutters or sign), and two neighbours never share it.
7. **Repeats vary** (section 13): at least six building shells, each with two roof options and swap-in fronts, so no two adjacent frontages match.

The hull pavilion (C5) follows the same rules: six carved ship-bone posts, the keel-up boat as its roof with pearl-scale patches, one jelly lantern under the keel, the rail ring with bench seats inside. It is the one Corvain structure open on all sides.

### 5.4 Materials
- Walls, roofs, paving, rock: style shader (plaster, fish-scale, cobble, basalt). Paving is rounded cobbles, darker and wet at the edges and down the centre gutter.
- Timber is drawn grain along the length (section 13). Tarred timber is matte with a soft highlight, never shiny.
- Glass is the shared window shader; at dusk and night every lived-in window glows candle amber, with 1 in 5 left dark so the street looks lived-in rather than lit for show.
- Small life on surfaces: window boxes (moss green and one flower colour per box), washing lines in linen cream and two accent colours, jelly lanterns (C4) in brass and iron cages. Signage paint in the castle's book-cloth colours.

### 5.5 Corvain's whoa moments (four)
1. **The top gate:** stepping out of the forest onto the open landing, the bay, the harbour and the warm roofs below, all at once, and the smell of bread (bakery smoke).
2. **The Lantern Well at dusk** (quarter 2 onward): the lantern lighter taps the jelly lanterns awake one by one ahead of you, and the light spreads across the shaft and down the lines, loop by loop, to the tide pool booming below. In rain, the pearl roofs shimmer all round it.
3. **The courtyard reveal:** through the whale jawbones, under the keel of the hull pavilion, Gull Rock Light and the open sea. At dusk the lighthouse lamp comes on while you watch (2.3).
4. **The look back at night:** from the pavilion bench, the whole spiral of Corvain stacked up the knoll, and every sweep of the lighthouse beam runs a ripple of glints up the pearl roofs (C7).

### 5.6 Corvain budget and cuts
- **Building kit:** 6 shells (Large class, up to 12,000 triangles each including timber), 8 front pieces, 4 roof add-ons (dormer, chimney, turret, cat-slide), 1 rail kit, 1 sign blank with painted words as a small texture. Walls and roofs carry no pictures (style shader). Everything placed by script so the corkscrew can be regenerated.
- **Props on the alley:** at most 25 prop kinds (lantern, barrel, crate, bench, window box, washing line, stall, well, noticeboard, cart and so on). Each prop is reused, not copied with variations in the file.
- **Draw:** the spiral naturally hides itself: the knoll blocks most loops from each other. Use occlusion culling with the knoll as an occluder. At most 40 building instances and 150 small props on screen at once. Lanterns: real lights only within 15 m of the player (about 8 active omni lights); further jelly lanterns are emissive glow cards. The well's lantern lines are one MultiMesh of glow cards.
- **New model data for Corvain: at most 4 MB of glb in total** (buildings kit, pavilion, docks, boats, props). Crowd villagers come from the existing VRoid pipeline and share its meshes and textures, so they add little; boats are 2 shapes, recoloured.
- **Cut (do not build):** interiors for anything except the shops on the world plan's list and the inn (the rest are closed doors with lit windows); a second street; a market square (the courtyard and landings do that job); real sea waves at the courtyard (use the existing `sea_water.gdshader`); a modelled lighthouse in detail (it is 1.2 km away: a 2,000-triangle silhouette with the lamp, beam and window); trees inside the alley (one tree only: a small wind-bent pine at the pavilion's side, outside the view cone).

---

## 6. Sound cues that support the art (both)
Short list so audio matches the light, using the presets already named in the world plan.
- Forest: drip and wind in the canopy, a woodpecker by day, an owl at night, the castle bell faint behind you on the tunnel stretch. The graveyard clearing is quieter than the path (a dip in the bed), which makes it feel like a room.
- Corvain: the sea is loud at the top gate, muffled by quarter 3, gone in quarter 4 (only voices, shop bells and rain on roofs), and comes back all at once at the courtyard with gulls and the foghorn. This sound shape matches the visual release.

---

## 7. Handoff checklist for the build threads

**Forest thread:** route of 3.1 and the pacing of 3; the Throat, then the clearing with the grown gate on axis to the Stump Chapel and half the stones lifted into trees; Wynn's stone up in the maple's fork; three switchback legs with the root plate on leg 2; foxfire night, watching trees and antler markers (1b F1 to F8); view bench; five tree kinds and four layers; fog distances from 2.3; 4 MB cap.

**Corvain alley and buildings thread:** corkscrew geometry of 5.1 (1.25 turns, radius 19 m, 150 m, drop 20 m, widths per quarter) round the Lantern Well; pearl roofs, ship-bone timber, jelly lanterns, hull pavilion, whale-jaw arch, beam ripple and trade smoke (1b C1 to C8); quarter landings with sockets; building rules 5.3; shop placement 5.1; no sea views on the inner side and no lighthouse before the courtyard; courtyard view cone and pavilion framing; 4 MB cap.

**Crowd villagers thread:** density follows the alley (few in quarter 1, most in quarters 3 and 4 and on the docks); no idle spots inside the courtyard view cone; at dusk villagers drift down toward the inn; in rain they gather under awnings. Clothing colours from 2.2 (wall and accent families, muted); no saturated outfits on large areas.

**Interactables thread:** sockets at each quarter landing and along shop fronts; nothing interactable placed in the courtyard view cone except the pavilion bench; the lantern lighter's route is the alley top to bottom; forest interactables are sparse by design (bench, trail notes, mushroom rings, graveyard stones, Wynn's flowers), at most one per 25 m of main path so the forest stays quiet.

---

## 8. The randomizer (Forest: "don't settle on regular defaults")

Nothing repeated may look like a default. Every generator for the outside (trees, stones, buildings, roofs, fronts, props, villagers) draws from the ranges below, with a fixed seed per place so the world is the same on every load and a reseed gives a new one. Three layers of variation, applied in this order:

1. **Wide ranges** on every shape and colour value (below). Draw with a bias toward the middle (average of two uniform draws), so most results look sensible and the extremes still turn up.
2. **Wildcards:** a small chance per object of a strong one-off (tables below). These are what make a place memorable.
3. **Neighbour rule:** after drawing, compare each object with its two nearest neighbours of the same kind. If two of shell, roof colour, accent, lean direction or height class match, redraw that value (up to 3 tries).

Seeds: `forest = 1931`, `corvain = 2207`, one sub-seed per object from its id. Changing a seed is fine; record it here.

### 8.1 Forest ranges
| Value | Range |
| --- | --- |
| Trunk spacing | 4 to 16 m on the switchbacks (not a grid: Poisson-disc spacing with the minimum 4 m), 2.5 to 6 m in the tunnel |
| Trunk scale | 0.7x to 1.6x of the mesh; cedars up to 2.0x |
| Lean | 0 to 6 degrees, any direction; on slopes, bias downhill |
| Height of first branches | Douglas fir 6 to 14 m; cedar 2 to 8 m; hemlock 0 to 3 m |
| Bark tint | each trunk shifts hue ±6 degrees and value ±12 percent from its family colour |
| Moss coverage | 0.2 to 0.9 per trunk, always on the north side first; stones 0.3 to 1.0 |
| Fern clumps | 3 to 14 fronds, 0.5x to 1.4x scale, leaning toward the nearest light |
| Graveyard stones | height 0.45 to 1.4 m, width 0.3 to 0.9 m, lean 0 to 18 degrees, sunk 0 to 25 cm, top shape from 5 (round, pointed, broken, cross, slab) |
| Mushrooms | 1 to 9 per cluster, cap colour from cream, rust, mustard, dusty rose, with 1 in 12 clusters glowing faintly at night |

**Forest wildcards** (chance per object):
| Wildcard | Chance | What it is |
| --- | --- | --- |
| Twin trunk | 1 in 15 trees | two trunks from one base, splitting at 2 to 6 m |
| Leaning giant | 1 in 25 trees | a cedar leaning 12 to 20 degrees, caught by a neighbour |
| Hollow base | 1 in 20 cedars | a dark hollow you could crouch into (a natural nook socket) |
| Root arch | 1 in 30 trees | a tree grown over a stone or old log, roots arching over the ground |
| Witch's broom | 1 in 20 firs | a dense tangled knot of branches high on the trunk |
| White snag | 1 in 35 trees | a dead silver trunk, the bright vertical in a dark view |
| Odd grave | 1 in 8 stones | an obelisk, a tiny stone (a pet's), a bench-grave, or a stone half-swallowed by a root |

### 8.2 Corvain ranges
| Value | Range |
| --- | --- |
| Building shells | 6 shells is the floor, not the target: each shell has width 3.2 to 6.5 m, depth 4 to 8 m and its storey heights drawn 2.4 to 3.1 m, so no two buildings share a size |
| Storeys | quarter 1: 1.5 to 2.5; quarter 2: 2 to 3; quarter 3: 2.5 to 3.5; quarter 4 and the inn: 3 to 4 (a half storey is a loft with a dormer) |
| Lean | 0 to 4 degrees, sideways or toward the alley, never two neighbours the same way |
| Jetty overhang | 0 to 0.8 m per upper floor, growing down the alley |
| Roof pitch | 45 to 65 degrees; ridge sag 0 to 18 cm; eave flare 0 to 25 cm |
| Roof colour | weighted pick: slate 45 percent, cedar shingle 30, moss-heavy slate 15, weathered copper-green `#5F8A78` 10 |
| Scale shape | from 4 (round, pointed, hexagon, square-diamond), one per roof, mixed in rows of two on 1 in 6 roofs |
| Wall colour | lime-wash, ochre, shell rose, plus pale sea-glass `#B9CFC5` and bare timber; each wall shifts value ±10 percent with patchy repaints |
| Windows | 1 to 4 per floor, width 0.5 to 1.4 m, round-topped on 1 in 5, leaded diamond panes on 1 in 4 |
| Chimneys | 0 to 3 per roof, crooked 0 to 8 degrees, each with its own smoke rate |
| Props per frontage | 2 to 7 (window boxes, barrels, a cat, a bench, a washing line, a birdcage, a ladder, crates of fish) |
| Signs | shape from 6 (board, oval, cut-out of the trade, hanging fish, kettle, boot), bracket from 4 iron scroll designs |

**Corvain wildcards** (chance per building, at most one each):
| Wildcard | Chance | What it is |
| --- | --- | --- |
| Turret corner | 1 in 6 | a round corner tower with a cone of fish scales |
| Bridge house | 1 in 10 (quarters 3 and 4 only) | an upper room spanning the alley (you walk under it) or the Lantern Well |
| Crooked chimney stack | 1 in 8 | a chimney leaning 15 degrees, braced with iron |
| Whole-hull house | 1 in 12 | a house whose upper floor is a whole boat hull: a curved wall, portholes, a figurehead over the door |
| Rooftop garden | 1 in 10 | pots, a little glasshouse or a bench on a flat roof section |
| Painted gable | 1 in 9 | a mural on the gable (a fish, a moon, a wren) in book-cloth colours |
| Too-narrow house | 1 in 14 | a house 1.8 to 2.4 m wide squeezed between two others |
| Outside stair | 1 in 5 | a timber stair up the front to a first-floor door |

### 8.3 Villager ranges (crowd thread)
- Height 1.52 to 1.92 m, build from slim to broad (VRoid body sliders across their full sensible range, not the default), age look from 18 to elderly, with at least 1 in 4 visibly older.
- Hair: any VRoid preset, colour from natural (black, browns, auburn, grey, white, blond) at 80 percent and dyed (sea-glass, rose, mustard, teal) at 20 percent.
- Clothes: layer count 2 to 4 (shirt, vest, coat, apron, shawl, oilskin), colours from section 2.2 muted families, one accent each; 1 in 5 wears a hat, 1 in 6 carries something (basket, net, bread, umbrella, a parcel).
- Walk speed 0.6 to 1.1 m/s, idle from 8 kinds, and 1 in 10 has a quirk (talks to gulls, reads while walking, hums, counts coins).
- Wildcards: 1 in 20 villagers is odd in a gentle way (a very tall fisherwoman, twins dressed alike, an old man with a parrot, a child with a giant loaf).

### 8.4 What stays fixed (not randomized)
The things that carry the composition stay exact: the route, the corkscrew's turns and drop, the quarter widths (±0.3 m only), the grown gate and Stump Chapel axis, the root plate's sea view, the courtyard view cone and the hull pavilion's keel line to Gull Rock Light, the 0.95 m rail height, and the model budgets. Randomness decorates the walk; it never moves a reveal.

## 9. Decisions made here, in one list
0. Bold picks over safe defaults: section 1b (F1 to F8, C1 to C8).
1. Rhythm: swallowed, open, close, torn open, warm, tighter, release (section 1).
2. Fog is the main tool; fog distances per preset as in 2.3.
3. Outdoor palette of 2.2; amber is the colour of people.
4. Walk of about 6 minutes from gate to courtyard; no beat over 60 s without change; loading doors never at reveals.
5. Sea shown in a fixed order; lighthouse withheld until the courtyard.
6. Forest read by trunks; five tree kinds; one big-leaf maple at Wynn's grave; four layers; skunk cabbage as the one yellow.
7. Graveyard: the Throat, the grown gate on axis to the Stump Chapel; 18 to 24 stones, half lifted into trees; Wynn's stone in the maple's fork; mist threads at dusk and night.
8. Corkscrew: clockwise down, 1.25 turns, radius 19 m, 150 m, drop 20 m, narrowing from 4.0 to 2.6 m.
9. Buildings: fish-scale roofs by shader, tarred timber 20 to 25 cm, one rail kit, one accent per building, at least six shells with drawn sizes.
10. Courtyard: whale-jaw arch, a 100 degree no-clutter cone; the hull pavilion's keel points at Gull Rock Light; lighthouse lamp lights at dusk.
11. Budgets: 4 MB of new glb for each place, style shader for big surfaces, MultiMesh trees, about 8 live lights in Corvain.
12. A seeded randomizer with wide ranges, wildcards and a neighbour rule for every repeated thing (section 8); the composition stays fixed.
