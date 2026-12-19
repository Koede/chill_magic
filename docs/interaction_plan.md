# Interaction plan (draft for Forest's approval)

No game code yet. Goal, in Forest's words: everything should be interactable, and the world very interactable. The point is simple, fixed, physical handling of furniture and fixtures: pull a chair out, turn the fireplace on, pull books off shelves. Free rearranging was judged too much and is only an optional stretch. Spell reactions and NPC moods are a small extra on top, not the core. Covers the castle and the outside world (path, village, shore; `docs/world_plan.md`, PR 305). Builds on the spell plan (PR 300), the existing journal, discoveries and quest code.

## What exists today (audit of `godot/CircleRoom`, read-only)
- **One press-E mechanism, many registries.** Props register with `hands.add(id, position, reach, label_callable, act_callable, {pri})`. A label returning `""` means "nothing to do here". About 22 call sites across 7 scripts: `room_things`, `room_fire` (matches, candles, stove, kettle), `room_cozy` (bench, shelf, music box, shell, tea, wash), `room_nook`, `residents` (talk), `discover` (found things), `closet_dress` (hatch).
- **Found things** are data driven: `data/discoveries.json` plus baked spot files (`discover_spots/<room>`), kinds `read`, `magic`, `tale`, `tarot`, `charm`, secrets as ordered steps, keepsakes to the shelf, journal lines through `journal.gd`. This is the closest thing to a general interactable definition, but it only covers "small finds", not furniture or doors.
- **Doors and passages** have their own scripts (`wing_door`, `passages`, `arch_way`). **Seats** are per-room (`sit` checks, `_sit` in residents and bath). **Fire** is per-room (`room_fire`, `fire_check`). **Library quests** are bespoke (`library_quests.gd`).
- **Residents**: `residents.gd` places figures from `data/residents.json`, registers `talk_<id>`, picks a line by situation (greeting by hour, then gossip, weather, hint). `together.gd` holds Elenwë and Juniper's love, kisses, flags, facts and "said" lists, saved. Other NPCs have no memory and no mood.
- **Gaps:** most rooms' props are set dressing; windows, drawers, doors, lamps and plants mostly do nothing; no shared prompt style; nothing reacts to weather, time, spells or other props; NPC lines do not depend on how you treated them.
- Old web pages have a long list of working interactions (`docs/interactions.md`); the Godot port covers only part of it.

## 1. One interactable definition (`data/interactables.json`)
One entry type, loaded by an `Interact` autoload that registers entries through the existing `hands.add`, so E keeps working and old registries migrate gradually.

```
{ id, room, kind, anchor (node name, spot file or xyz), reach,
  tags: [flammable, lit, seat, plant, locked, readable ...],
  verbs: { pull_out|push_in|open|close|light|snuff|take|put|read|sit ... },
  states: [pushed_in, pulled_out], start: pushed_in,
  prompt: { pushed_in: "Pull the chair out", pulled_out: "Push it in" },
  needs: { item, spell, quest_flag, time, weather },
  effects: [ sound, anim, set_state, give(collectible), journal(line), quest(flag), light(on), event(name) ],
  persist: room | save }
```
- **Prompts:** one short verb phrase, only in reach and in front of the camera, blank when nothing can happen. Existing label callables are reused so unconverted props look the same.
- **Hooks:** quest flags (`needs.quest_flag`, `effects.quest`), collectibles (`effects.give` through the keepsake path, with a journal line) and spells (a verb can also be fed by a spell: `light` by *Luma, hearthe*, `open` by *Aperi*, `water` by *Pluvia*, `mend` by *Renovare*). Bare hands always work for what a person could do; spells are a second way.
- **Self check:** one headless check walks every entry: anchor exists, a prompt is non-empty in some state, every effect id resolves, every state has a valid pose.

## 2. Direct manipulation, first priority
1. **Chairs and stools:** pull out (slides back and turns slightly), push in, sit from the pulled-out state. Folds the per-room sit code into one verb and keeps the sit checks.
2. **Fireplaces, stoves, lamps, candles:** turn on and off, with light, sound and warmth in the room mood. Unifies `room_fire` under the `lit` tag. Lit state resets with the room.
3. **Books and shelves:** pull a book, read it, put it back or leave it on a table; a few are secret levers (reuses `discover` and `library_quests`).
4. **Doors, drawers, cupboards, chests:** open and close, locked ones take a key, quest flag or spell. Doors reuse `wing_door`.
5. **Windows and shutters:** open, close, look out; rain and sound come in when open (weather state already exists).
6. **Beds, benches, curtains, rugs, curios, mechanisms** (levers, cranks, music boxes, clocks, plants to water) after the above.

## 2b. Optional stretch: rearranging
Forest thinks free rearranging (dragging furniture and props) may be too much, so it is **not planned**. If wanted later: small props only, a few snapped spots per surface, saved in `user://layout.json` with a reset option, no physics, and never able to block a door. Everything above stays fixed-pose: chairs pull out and push in, fires turn on and off, drawers open and close, books come off shelves and go back.

## 3. The outside world (very interactable)
Same definition, same verbs, so the path, village and shore need no second system. Scenes are small, so each can carry its own list.
- **Path:** benches to sit on with a view, lanterns to light at dusk, gates and latches, stones and logs to move or step on, gatherable ingredients (pick, with a short regrow timer or per-day), fallen branches, signposts to read, hidden nooks and collectibles.
- **Village:** shop doors that open by opening hours, counters to buy and sell at (fixed prices), inn chairs and tables you can pull out and sit at, the fireplace in the inn, lanterns that light at dusk, a noticeboard, harbour ropes, crates and barrels to move, boats to board or push off, windows and shutters closing at night, the market stalls' goods to pick up and look at.
- **Shore:** driftwood and shells to pick up, tide pools to look into, rocks to turn over, a fire pit to build and light, cave doors that appear at low tide, buoys, ropes, a rowboat. Tide and weather state decide what is reachable.
- **Tidy by default:** shop goods can be picked up and looked at, and reset when you leave, so shops stay tidy.
- **Creatures and traps** from the world plan are separate (spell plan); traps are interactables with verbs `disarm` or `trigger` later.

## 4. Spell reactions and residents (small extra)
- A spell can drive a verb on any tagged interactable (see hooks). Optional element rules stay in `elements.json`; no second rule table.
- **Residents notice what you do.** An event bus (`chair_pulled`, `fire_lit`, `window_opened`, `thing_moved`, `spell_cast(kind, target)`) lets residents and Elenwë comment, with per-event cooldowns so they do not chatter.
- **Opinion and patience (light version):** one `opinion` number and a daily `patience` counter per resident, saved in `user://residents.json`. How you talk (tone tags on dialogue choices) and spells cast at them nudge it; push too far and they get mildly annoyed (eye-roll line, "please, dear"), forgiven by the next day, matching the spell plan. Greetings vary with it, so people remember you. Nothing harms anyone. Elenwë and Juniper keep using `together.gd`.
- Moving a resident's belongings can annoy them a little, which makes rearranging feel alive without any new system.

## 5. Build order
1. `Interact` autoload, schema, prompt style, self check; port the candle and stove as proof (no visible change).
2. Chairs: pull out, push in, sit, first at the dining hall's long table, then all rooms with seats.
3. Kitchen and dining hall pass: the cook at the pot, stove, cupboards, mealtime gathering.
4. Fireplaces, stoves and lamps on and off.
5. Books and shelves, then doors, drawers, windows.
6. Outside world: path, then village, then shore, as each zone's scene lands.
7. Event bus and the light resident opinion and patience layer; spell hooks once spell plan step 2 lands.
8. Per-room coverage passes, one room or zone per thread, data only. Saturn playtest.

## 6. What to avoid
- **Clutter.** Forest dislikes scattered props. Make existing furniture work before adding objects; a new prop needs a verb and a reason. About 10 to 15 interactables per room, one clear prompt each.
- **Physics.** No rigid-body physics: fixed poses and short animations only. Cheap and predictable.
- **Prompt noise.** One prompt at a time, nearest and most in front; no sparkle on every hotspot (keep "find what you find").
- **Performance.** Interactables are lightweight records, not nodes with scripts; proximity checks run on a short timer against the current room's list only; effects reuse existing shaders and pooled particles; state saved on change.
- **Blocked rooms.** A pulled-out chair must never block a door or the only route; poses are checked by `passable_check`.
- **Second systems.** Reuse quest flags, `elements.json`, `lines.json`, `journal.gd` and `discoveries.json`.
- **Rendering spend.** Headless logic checks; at most one or two targeted shots per change.

## Decisions (Forest, voice, 19 Dec)
- **First rooms: the kitchen and the dining hall**, not the bedroom. Forest spends most time in the bedroom, so the first work draws people out with food and company.
- **Kitchen:** a resident cook is always there, stirring a pot and humming. Interactables: the pot (stir, taste), stove and oven (on and off), cupboards, drawers, pantry, bread, kettle, windows.
- **Dining hall:** residents gather at set mealtimes and sit together at one long table. You pull up a chair and join them (pull out, sit, push in). Needs a mealtime schedule per resident (existing `_by_hour` routing in `residents.gd`), a fixed seat list for the long table, and a few meal-time lines. Food on the table is dressing, picked up and looked at only.
- **Free rearranging stays out** (see the optional stretch above).
- Still open: should a pulled-out chair stay out or tuck itself in when you leave?
