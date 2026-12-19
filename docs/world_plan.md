# World plan: the path, the village and the shore

Status: draft for Forest's review. Docs only, no game code. Written 2026-12-19 from Forest's voice answers (recorded as said, lightly tidied; speech recognition may have misheard small words).

## The idea in one paragraph
Outside the castle there is a small, cozy, walkable world: a winding path from the castle gates down through misty forest, a harbour village on the coast, and the shoreline below it. It is compact on purpose. There is no wide wandering, only the path, the village and the shore. It is a place to wind down, shop, chat, find small treasures and be quietly surprised.

## Setting (Forest's answers)
- **Look and feel:** Pacific Northwest coast. Misty evergreens, mountains behind, ocean in front.
- **Layout:** the castle sits high. From the gates a winding path drops through the forest to the village on the coast. From the village you can walk down to the shoreline.
- **Scale:** three linked zones only: Path, Village, Shore. Each is a small hand-built area, not an open world.

## The three zones
**1. The forest path.** Switchbacks down from the gates, with the sea glimpsed and then lost through the trees. Full of things to discover: hidden nooks, collectibles, and possibly rare moon or star spells tucked in unlikely places. Mist, ferns, moss, banana slugs (the lore already loves them), a bench or two with a view. Reward is for looking, never for grinding.

**2. The village.** A real walkable place, not a menu. Planned buildings:
- Wand shop (the wandmaker)
- Cloak shop (the tailor)
- One or more shops where you buy outfits for Elenwë
- An inn (the innkeeper)
- A harbour with boats (the harbour master)
- Plus a square, lanterns, a few homes and a noticeboard. More shops later if wanted.

**3. The shoreline.** Reached by steps or a ramp down from the village or harbour. Driftwood, tide pools, a cove, fog off the water. Quiet and a little secret; a good place for a late-night stranger.

## Money
- **Coins** are found around the castle (and on the path) and given as quest rewards.
- They are spent in the village shops: wands, cloaks, outfits for Elenwë, inn extras.
- No grinding economy. Prices are small, and coins are a gentle reason to go exploring and to help people.

## Residents
A cozy cast of regulars, each with organic dialogue-started quests (no quest markers pushed at you; you chat and an errand arises). Starting cast:
- **Wandmaker** (wand shop)
- **Tailor** (cloaks and outfits)
- **Innkeeper** (inn)
- **Harbour master** (harbour and boats)

A few residents carry **secrets**, for example a stranger who only appears at night. Secrets pay out in story, rare spells or odd collectibles rather than coins.

## Day, night and weather
The village follows the castle's existing day/night cycle.
- **Day:** shops open, residents at their stalls, boats working.
- **Dusk:** lanterns light, inn windows glow, residents drift to the inn.
- **Night:** shops shut, harbour quiet, the stranger appears.
- **Weather:** Pacific Northwest. Rain, drizzle, fog rolling in off the water. It should reuse the castle's weather state so the rain at the window matches the rain on the path.

## How it connects to work already in flight
| Area | Where it stands | How the world uses it |
| --- | --- | --- |
| Quests / errands | PR 302, organic dialogue-started errands (open) | Village quests reuse this system. Wandmaker, tailor, innkeeper and harbour master are new errand givers. |
| Spells | PR 300, `docs/spell_plan.md` (open draft) | Rare moon/star spells hidden on the path; the wandmaker ties into wands. Spells stay small and kind. |
| Collectibles and secrets | `docs/secrets-bank.md`, existing discoveries | Path collectibles and village secrets add to the same bank and journal. |
| Journal and map | Existing journal/map overlay | Needs a new "Outside" map page for path, village and shore, and journal entries for villagers. |
| Day/night and weather | Existing shared world state | Village reads the same clock and weather; no second clock. |
| Sound | `shared/rooms.js` soundscape presets (web), Godot ambience | New presets: forest rain, village square, harbour gulls and bells, shore surf and foghorn. |
| Lore | `docs/lore/countryside-map.md` | Already has the cliff path, Hollow Cove, Gull Rock Light, Greyhollow. See open question 1. |

## Open questions
1. **Lore fit.** The countryside map has Greyhollow 90 minutes away and Hollow Cove at the foot of the cliff path. Should the coastal village be Greyhollow brought closer, a new village, or a rename? And should the cliff path in the lore become this forest path?
2. **Coin source.** How many coins around the castle, and are they hidden pickups, rewards for chores, or both?
3. **Outfits.** Do bought outfits go on Elenwë only, or also Juniper and Wynn? Can the player change clothes too?
4. **Wands.** Is a wand purely cosmetic (per the spell plan) or does a better wand change tracing? Do wands cost coins?
5. **Boats.** Decoration only, or can you take a short boat ride (for example to Gull Rock Light) later?
6. **Travel.** Can you walk the path any time, or is it gated by time of day (a night walk) or by a quest?
7. **Companions.** Do Elenwë, Juniper and Wynn walk with you outside, and do they comment on the village?
8. **Stranger.** Who is the night stranger, and is there one secret or several?
9. **Engine.** Godot is the real game. Is each zone a single scene, or streamed pieces?
10. **Art.** Which free assets for evergreens, buildings and boats, within the 400 MB model limit, and does the village look match the castle's cel shading?

## Staged build order
1. **Greybox path.** Walkable sloped path from the gates to a village square placeholder, with fog and trees as simple shapes. Proves scale and travel time (aim for a few minutes end to end).
2. **Village blockout.** Buildings as labelled boxes with doors, inn interior, harbour and jetty. Time-of-day lighting and lantern switching.
3. **Coins and shops.** Coin pickups and a coin counter, then one shop (wandmaker) end to end: enter, browse, buy.
4. **Residents and errands.** Four regulars with schedules, dialogue, and errands on the PR 302 system.
5. **Weather and sound.** Rain, fog off the water, ambience presets per zone.
6. **Path discoveries.** Hidden nooks, collectibles, rare spells (after PR 300 settles).
7. **Shoreline and night secrets.** Shore zone, the stranger, one or two secret quests.
8. **Dress and polish.** Cloak and outfit shops, final art and assets, map and journal pages.
