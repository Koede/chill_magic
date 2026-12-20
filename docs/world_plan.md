# World plan: the path, the village and the shore

Status: draft for Forest's review. Docs only, no game code. Written 2026-12-19 from Forest's voice answers (recorded as said, lightly tidied; speech recognition may have misheard small words).

## The idea in one paragraph
Outside the castle there is a small, cozy, walkable world: a winding path from the castle gates down through misty forest, a harbour village on the coast, and the shoreline below it. It is compact on purpose. There is no wide wandering, only the path, the village and the shore. It is a place to wind down, shop, chat, find small treasures and be quietly surprised.

## Setting (Forest's answers)
- **Look and feel:** Pacific Northwest coast. Misty evergreens, mountains behind, ocean in front.
- **Layout:** the castle sits high. From the gates a winding path drops through the forest to the village on the coast. From the village you can walk down to the shoreline.
- **Scale:** three linked zones only: Path, Village, Shore. Each is a small hand-built area, not an open world.

## Corvain's look and layout (Forest, 20 Dec)
**Look.** Many little tavern-style houses: fish-scale (gingerbread-style) roof tiling, big chunky wooden railings, heavy timber framing, cozy vibes. Not gingerbread houses, just that storybook feel. It should feel big and lived-in, not a handful of buildings.

**Layout.** One long alley of shops that curls down and to the right in a corkscrew. Walking down, shop after shop appears, getting denser the further you go.
- **Pavilion:** at the bottom of the corkscrew, a small pavilion looking out over the water.
- **Courtyard:** beside the pavilion. Looking back you see the whole stack of buildings you walked down. Looking forward you see only the ocean and the lighthouse (Gull Rock Light in the lore).
- **Docks:** turn left from the courtyard. The docks and harbour run further down from there, and the shore steps are reached from them.

**Build note.** The alley is a single spiral route, so travel is simple: gates, forest path, alley, courtyard, docks, shore. The sea view from the courtyard is the payoff shot, so keep the foreground uncluttered.

## Name and lore change
The coastal village is **Corvain**. It is the lore's Greyhollow brought closer and renamed: Greyhollow (`docs/lore/countryside-map.md`, 90 minutes away) becomes Corvain, on the coast at the foot of the forest path. Follow-up for the lore doc: rename and move the Greyhollow entry and map line, and check mentions in other lore and dialogue (the cook's fishing-village background fits it well).

## The three zones
**1. The forest path.** Switchbacks down from the gates, with the sea glimpsed and then lost through the trees. Full of things to discover: hidden nooks, collectibles, forest ingredients to sell, and possibly rare moon or star spells tucked in unlikely places. Mist, ferns, moss, banana slugs (the lore already loves them), a bench or two with a view. The forest is **mysterious and spooky**, and it has real creatures and traps (see Creatures and combat). The safer main path stays easy to follow; **side trails** branch off it to the leshen's clearing, hidden glades and rare finds. Reward is for looking and for being brave, never for grinding.

**2. The village: Corvain.** A real walkable place, not a menu. Planned buildings:
- Wand shop (the wandmaker)
- Cloak shop (the tailor)
- One or more shops where you buy outfits for Elenwë
- An inn (the innkeeper)
- A harbour with boats (the harbour master)
- Plus a square, lanterns, a few homes and a noticeboard. More shops later if wanted.

**3. The shoreline.** Reached by steps or a ramp down from the village or harbour. Driftwood, tide pools, a cove, fog off the water. Quiet and a little secret; a good place for a late-night stranger.
- **Tides run on their own clock**, separate from the day/night cycle. Low tide uncovers treasures and caves that are underwater at high tide, so the shore rewards coming back at different times.
- **A rare moon spell changes the tide temporarily**, then the tide eases back to its own rhythm. Finding that spell is a path discovery.
- **Three set pieces, gated by the tide:** a sea cave, a shipwreck and a glowing tide pool. The tide decides when each is reachable.
- Shoreline treasures are one of the three things you can sell in the village.

## Money and trade
- **Coins** are found around the castle (and on the path) and given as quest rewards.
- They are spent in the village shops: wands, cloaks, outfits for Elenwë, inn extras.
- **You can also sell.** The village buys castle collectibles, forest ingredients and shoreline treasures. **Prices are fixed**, no haggling or fluctuation.
- No grinding economy. Prices are small, and coins are a gentle reason to go exploring and to help people.
- **Trade is the only link to the castle.** Village stories are mostly self-contained and do not tangle with the castle's plot. Residents never need the castle's main story to make sense.

## Residents
A cozy cast of regulars, each with organic dialogue-started quests (no quest markers pushed at you; you chat and an errand arises). Starting cast:
- **Wandmaker** (wand shop): an eccentric old tinkerer.
- **Tailor** (cloak and outfit shop): a quiet seamstress who notices everything and hands out hints during fittings.
- **Innkeeper** (inn): a cheerful gossip who drops quest hints.
- **Harbour master** (harbour and boats): a weathered old salt who knows the shoreline treasures and the tide spell.

A few residents carry **secrets**, for example a stranger who only appears at night. Secrets pay out in story, rare spells or odd collectibles rather than coins.

## Creatures and combat
The forest is where the game gets a little spooky. This is a change from the cozy no-harm tone elsewhere, so it is kept inside the forest and the infirmary is the safety net.
- **Real creatures and traps** live on the path and deeper in the forest.
- **You fight with elemental spells.** Each creature is weak to certain elements, so learning which spell to trace is the puzzle.
- **Named creatures:** will-o'-the-wisps, pixies, and a **leshen**, the big one, deeper in the forest.
- **The leshen is a rare boss.** It fights the way the Witcher's leshen does: it slips behind one tree and reappears from behind another, as if teleporting between trees while hidden from view. Beating it teaches a **rare spell, a short-range teleport**.
- **The teleport spell works the same way.** You hide behind a tree and reappear behind another nearby tree, as if you moved between trees unseen. It hops between nearby trees or similar cover (rocks, pillars, boulders), not anywhere on the map. It would be the first movement spell in the spell plan, so PR 300 needs a "Movement" entry as well as combat.
- **Defeated creatures dissolve into glowing motes** that you collect as ingredients and sell in Corvain.
- **Knocked out?** You wake up in the castle infirmary with **no penalty** (no coin loss, no lost items).
- **Impact on the spell plan:** `docs/spell_plan.md` (PR 300) currently says magic is small, kind, "no harm to people", with no mana and no cooldown. Elemental combat spells and per-creature weaknesses need adding to it. See open questions 11 to 13.

## Day, night and weather
The village follows the castle's existing day/night cycle. The shore's tides are the exception and keep their own clock.
- **Day:** shops open, residents at their stalls, boats working.
- **Dusk:** lanterns light, inn windows glow, residents drift to the inn.
- **Night:** shops shut, harbour quiet, the stranger appears.
- **Weather:** Pacific Northwest. Rain, drizzle, fog rolling in off the water. It should reuse the castle's weather state so the rain at the window matches the rain on the path.

## How it connects to work already in flight
| Area | Where it stands | How the world uses it |
| --- | --- | --- |
| Quests / errands | PR 302, organic dialogue-started errands (open) | Village quests reuse this system. Wandmaker, tailor, innkeeper and harbour master are new errand givers. |
| Spells | PR 300, `docs/spell_plan.md` (open draft) | Rare moon/star spells hidden on the path, including the tide spell; the wandmaker ties into wands. **Needs updating for combat** (elemental spells, creature weaknesses), which the plan does not cover today. |
| Collectibles and secrets | `docs/secrets-bank.md`, existing discoveries | Path collectibles and village secrets add to the same bank and journal. |
| Journal and map | Existing journal/map overlay | Needs a new "Outside" map page for path, village and shore, and journal entries for villagers. |
| Day/night and weather | Existing shared world state | Village reads the same clock and weather; no second clock. |
| Sound | `shared/rooms.js` soundscape presets (web), Godot ambience | New presets: forest rain, village square, harbour gulls and bells, shore surf and foghorn. |
| Lore | `docs/lore/countryside-map.md` | Already has the cliff path, Hollow Cove, Gull Rock Light, Greyhollow. See open question 1. |

## The graveyard (Forest, 20 Dec)
A haunted graveyard is **tucked into the first little clearing inside the forest**, not outside it. You walk a short way under the trees from the castle gates and the clearing opens around it (Forest corrected the placement on 20 Dec).
- **Look:** crooked stones, iron fence, mist at ankle height, soft blue ghost-light, a ruined chapel or lych-gate. Haunted but gentle: spooky, never cruel.
- **You can talk to the ghosts.** Several residents, each with a short story and a hint or small quest. Their dialogue follows the same organic, conversation-started rule as the village.
- **Wynn's grave is here.** Wynn is the castle's gentle ghost archivist (dead two hundred years). **At night she is normally found at the graveyard.** She either goes back to her grave to sleep, or roams among the stones. By day she keeps to the Dungeon Archive as before.
- **Schedule note:** Wynn's night routine moves from the Archive to the graveyard. This needs a routine entry and a check that the walk from the castle gates is reachable at night.
- **Delights (optional):** a stone with Wynn's name and an epitaph about books; fresh flowers someone keeps leaving; her ghost-light sleeping as a dim blue glow when she "rests".
- **Wynn can walk with you** (Forest, 20 Dec). At night she can join you as a ghost companion through the forest, glowing as a soft blue light on the path, and she returns to her grave to rest at dawn. This also answers open question 7 for her: she is the first companion allowed outside the castle.
- **Open:** can you speak to her at the grave about her old life, which ties into the castle's founding legends? Does she react differently to the forest creatures, which are ghostly too?

## Corvain as a place to poke at (Forest, 20 Dec)
The model is **Diagon Alley**: a crowded, curious alley where nearly everything reacts when you touch, hover or linger. Nothing is a required tutorial. Forest ruled out a hand-holding shop-tutorial questline; discovery stays optional. Every extra below is "you don't have to, but you could."

**Design rules**
1. **Optional choices, never gates.** Delights from the section below become small decisions: a prompt, two or three options, and a visible result. Skipping is always fine and costs nothing.
2. **Choices stay.** A choice leaves a mark you can see later: a curled eave, a new sign, a changed window box. Corvain slowly becomes yours.
3. **Overheard, not assigned.** Villagers talk to each other as you pass. Linger and you hear more. Some overheard talk is a quest seed that fires on the organic errand system (PR 302).
4. **No wrong answers, no penalties.** Same as the rest of the plan.

**Interactable families (fan-out)**
- **Roofs and carpentry.** At builders' scaffolds you can add a curl to a railing, pick a roof scale colour, or hang a sign. Choices appear on the house after.
- **Shop windows.** Every window has something to nudge: a self-stirring cauldron, a dancing cloak, a wand that follows your cursor.
- **Street life.** Market stalls, a juggling kid, a busker, a flower seller, a fortune-teller with a teacup.
- **Overheard conversations.** Two or three pairs of villagers per block. Eavesdrop, step in and choose a reply, or walk on.
- **Sitting and idling.** Benches, steps, the pavilion, the dock edge. Each seat has its own view and small reaction.
- **Pets and strays.** Cats, gulls, a crab, a seal near the docks. Feed, pet, follow.
- **Tiny machines.** Pull cords, crank handles, bell ropes, and a lantern you can relight.
- **Notice boards.** Notes, jokes and rumours, some pointing at the forest and shore.
- **Weather play.** Stamp in puddles, catch rain, breathe fog.

**Villager generation (tooling note)**
Corvain needs a big cast, so crowd villagers are generated, not hand-modelled: base them on the project's existing VRoid pipeline (default VRoid models, built headlessly by script with random but seeded hair, outfit and colour). Named residents (wandmaker, seamstress, innkeeper, harbour master, the stranger) stay hand-picked and hand-written. Players can also "take over" a crowd villager's decision when they step into an overheard conversation. Generated villagers get names, a routine and two lines of overheard talk each.

**Build order effect.** This changes step 2 of the build order: the alley blockout should leave socket points for interactables (scaffolds, stalls, benches, windows) from the start, so they can be filled in later without moving buildings.

## Small delights (unrequested extras, chosen to fit)
Added on 2026-12-20 when Forest asked for cute, unexpected touches. All are small, optional and cheap. Forest can cut any.

**Corvain**
- **Lantern lighter.** At dusk a kid with a long pole lights the alley lanterns one by one, walking down the corkscrew ahead of you. At dawn they snuff them.
- **Shop cats.** Each shop has a cat or gull with a favourite spot that moves through the day. Feed the inn cat and it follows you to the courtyard.
- **Shop bells and signs.** Every door has its own bell sound and a painted sign with a tiny joke. The wand shop sign reads "Please do not wave anything."
- **Rain shelter.** In heavy rain, villagers share umbrellas and awnings, and the inn windows steam up.
- **The pavilion bench.** Sitting there at dusk lets you watch the lighthouse light come on. Elenwë, if she is with you, leans on your shoulder.
- **Fitting room.** The seamstress lets Elenwë spin in each new outfit, and remembers the one you liked best.
- **Inn soup.** The inn serves a soup of the day. It heals nothing, because you never lose anything, but it is lovely.
- **Postcards.** A rack at the inn sells postcards of places you have visited. They go on your bedroom wall.

**Forest**
- **Wisp lanterns.** A befriended wisp (one you spared) lights a path for you as a tiny lantern. Sparing is allowed, per the calm combat default.
- **Mushroom rings.** Fairy rings that play a faint chime when you step inside. Stand in one at night and pixies dance.
- **Trail notes.** Little notes pinned to trees from earlier castle students, with doodles. They hint at hidden spots.
- **Mossy benches with a view.** Sit to rest. Each has a different glimpse of the sea.
- **Leshen's gift.** After beating the leshen, antlers on the trail's tree markers bloom, as if it approves. Faint, but you will see it.

**Shore**
- **Tide marks.** Chalk marks left by the harbour master show when the tide will next turn. A small kindness for impatient players.
- **Message in a bottle.** One bottle a tide, each holding a short story or a hint. Collect them in the journal.
- **Footprints.** At low tide you see the stranger's boot prints before you meet them.
- **Sand sketches.** Draw with a stick in the wet sand. The next tide takes it away.

**Systems**
- **Coin jar.** A jar in your bedroom shows your coins. It fills visibly.
- **Corvain stamp.** Each shop stamps a little card, and a full card earns a free outfit accessory from the seamstress.
- **Weather moods.** Fog gives quiet music, rain gives a warmer inn, and clear nights bring stars and the lighthouse beam.

## Open questions
Each has a recommended default, proposed on 2026-12-20 for Forest to approve or change. None of these are decisions yet.

1. **Lore fit.** Decided: the village is Greyhollow moved to the coast and renamed Corvain. Still open: does the lore's cliff path become this forest path, and how does Hollow Cove relate to Corvain's shoreline?
   - *Recommended default:* Yes, the cliff path becomes the forest path. Hollow Cove is Corvain's shoreline cove, so one place.
2. **Coin source.** How many coins around the castle, and are they hidden pickups, rewards for chores, or both?
   - *Recommended default:* Both: a few hidden pickups per room and small rewards for chores and errands. Roughly 60 to 80 coins around the castle, enough to buy one wand and two outfits early.
3. **Outfits.** Do bought outfits go on Elenwë only, or also Juniper and Wynn? Can the player change clothes too?
   - *Recommended default:* Elenwë first, as asked. Juniper, Wynn and the player come later, once the outfit system works for one.
4. **Wands.** Is a wand purely cosmetic (per the spell plan) or does a better wand change tracing? Do wands cost coins?
   - *Recommended default:* Cosmetic, per the spell plan, but priced in coins. A wand can add a small trail colour. No effect on casting accuracy.
5. **Boats.** Decoration only, or can you take a short boat ride (for example to Gull Rock Light) later?
   - *Recommended default:* Decoration for now. A short boat ride to Gull Rock Light is a later stretch goal.
6. **Travel.** Can you walk the path any time, or is it gated by time of day (a night walk) or by a quest?
   - *Recommended default:* Walkable any time. The forest is spookier at night, and the leshen's clearing needs the side trails, not a gate.
7. **Companions.** Do Elenwë, Juniper and Wynn walk with you outside, and do they comment on the village?
   - *Recommended default:* Companions stay in the castle at first and comment on the village when you return. Walking with you is a later option.
8. **Stranger.** Who is the night stranger, and is there one secret or several?
   - *Recommended default:* One stranger at first, appearing only on the shore or square at night, with a single linked secret quest.
9. **Engine.** Godot is the real game. Is each zone a single scene, or streamed pieces?
   - *Recommended default:* One scene per zone (path, Corvain, shore), joined by short loading doors, since the world is compact.
10. **Art.** Which free assets for evergreens, buildings and boats, within the 400 MB model limit, and does the village look match the castle's cel shading?
   - *Recommended default:* Match the castle's cel shading, and use only assets the game actually imports, keeping the model total under the 400 MB limit.

11. **Combat feel.** Real-time (cast while the creature moves) or calmer, turn-like? How do traps work, and can you avoid fights by sneaking?
   - *Recommended default:* Calm and real-time: slow creatures, a forgiving trace, no fail state beyond the infirmary wake-up. Traps are visible and can be dodged or sprung to hurt creatures. Sneaking past is allowed.
12. **Elements.** Which elements exist (fire, water, wind, earth, light, moon?), how does a player learn each one, and what is each named creature weak to?
   - *Recommended default:* Four elements, decided by Forest on 20 Dec: fire, water, wind and earth. Moon is reserved for rare spells (tide, teleport). Proposed weaknesses: wisps to water, pixies to wind, and the leshen to fire and wind (a guess, to confirm).
13. **Spell plan.** Should I update PR 300 to add combat, or keep combat as its own plan? The "no harm to people" rule probably stays, since creatures are not people.
   - *Recommended default:* Update PR 300 with a Combat and Movement section, and keep the no-harm-to-people rule. Creatures are not people.
14. **Leshen.** Decided: a rare boss, and beating it teaches the tree teleport. Still open: how far can the hop reach, does the spell work in the village or only among trees and cover, and can the leshen be avoided or befriended instead?
   - *Recommended default:* The teleport hops to cover within about 10 metres and works only among trees, rocks and pillars. The leshen cannot be befriended, but a sneaking player may avoid it.
15. **Tides.** How long is a tide cycle in real minutes, and how long does the moon spell hold the tide?
   - *Recommended default:* A tide cycle of about 20 real minutes. The moon spell holds the tide for about 3 minutes, then it eases back.
16. **Selling.** Is anything unsellable (quest items, spells), and is there a cap on a single item type?
   - *Recommended default:* Quest items and spells are unsellable. No cap on other items, since prices are fixed.

## Staged build order
1. **Greybox path.** Walkable sloped path from the gates to a village square placeholder, with fog and trees as simple shapes. Proves scale and travel time (aim for a few minutes end to end).
   - *Recommended default:* Yes, the cliff path becomes the forest path. Hollow Cove is Corvain's shoreline cove, so one place.
2. **Village blockout.** Buildings as labelled boxes with doors, inn interior, harbour and jetty. Time-of-day lighting and lantern switching.
   - *Recommended default:* Both: a few hidden pickups per room and small rewards for chores and errands. Roughly 60 to 80 coins around the castle, enough to buy one wand and two outfits early.
3. **Coins and shops.** Coin pickups and a coin counter, then one shop (wandmaker) end to end: enter, browse, buy.
   - *Recommended default:* Elenwë first, as asked. Juniper, Wynn and the player come later, once the outfit system works for one.
4. **Residents and errands.** Four regulars with schedules, dialogue, and errands on the PR 302 system.
   - *Recommended default:* Cosmetic, per the spell plan, but priced in coins. A wand can add a small trail colour. No effect on casting accuracy.
5. **Weather and sound.** Rain, fog off the water, ambience presets per zone.
   - *Recommended default:* Decoration for now. A short boat ride to Gull Rock Light is a later stretch goal.
6. **Path discoveries.** Hidden nooks, collectibles, ingredients, rare spells (after PR 300 settles).
   - *Recommended default:* Walkable any time. The forest is spookier at night, and the leshen's clearing needs the side trails, not a gate.
6b. **Creatures and combat.** Wisps and pixies first with a couple of elements, then the leshen. Infirmary wake-up with no penalty. Needs the spell plan updated first.
7. **Shoreline, tides and night secrets.** Shore zone, the separate tide clock, low-tide treasures and caves, the moon tide spell, the stranger, one or two secret quests. Selling shop buyback goes in with step 3.
   - *Recommended default:* Companions stay in the castle at first and comment on the village when you return. Walking with you is a later option.
8. **Dress and polish.** Cloak and outfit shops, final art and assets, map and journal pages.
   - *Recommended default:* One stranger at first, appearing only on the shore or square at night, with a single linked secret quest.
