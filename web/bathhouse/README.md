# The Lantern Bath (`web/bathhouse/`)

A secret bath behind the Baths: a barrel-vaulted hall in stone and marble with a rain window to the south, an ornate keyhole tub sunk into the floor with broad steps down and an underwater seat ledge, a stone lion (Bartholomew) who pours, a vanity with two copper basins under a large steam-fogged mirror, a towel horse, a stove, and a settee for tea. Elenwë and Wynn, the castle's gentle ghost (both adults), wash you step by step from the rim and the steps.

**How to find it (spoiler):** in the Baths, press the little brass fish set in the south wainscot near the west corner. The panel sinks; duck through. The low hatch in the north wall leads back (`../baths/index.html?from=bathhouse`).

## Limits

The bath rules: everyone in solid, opaque clothing; nothing sexual; a neutral camera; bubbles are decoration only.

Cozy, silly and affectionate, never sexual (design bible section 7, section 20 rows 29 and 38). Elenwë wears an opaque, sage-green, full-coverage bikini, and so does Maren Ashby (the same cut in deep blue, with a cloud of drifting bubbles around her), the adult bath-keeper who can stand in as the second attendant (`?second=maren`); Wynn wears her pearl bubble dress (a white dress studded with pearl bubbles, with a thick cloud of drifting bubbles around her); you are bare-chested with a linen wrap at the waist, and your own body (chest, arms, hands, legs and feet) is a man's, from the free CC0 VRoid sample HairSample Male (Forest's choice; credits in `web/shared/folk/CREDITS.md`). Nobody is undressed from any angle, an adult attendant may wear an opaque full-coverage swimsuit (design bible section 20 row 40), bubbles and foam are never what covers anyone (decoration over a complete suit is fine), and the camera stays neutral: during the wash the two stay at your sides and the view is hands, water, foam, the tub and the room. The mirror stays fogged and soft and never shows Wynn.

## Room plan

Metres, x east, z south, deck floor at y 0. Full numbers in [`CONTRACT.md`](CONTRACT.md) section 3.

- Hall 6.40 × 7.20, hatch in the north wall at x 1.20, arched rain window in the south wall at x 3.20.
- Tub opening (keyhole) x 2.00–4.40, z 1.30–4.50, water at y −0.12. Seat bay x 2.80–3.60 (ledge −0.46) facing south toward the lion; foot well and deep floor −0.92; three west steps (−0.23, −0.46, −0.69); east soaking bench. Brass foot rail at z 2.30.
- Elenwë sits on the east pier (your left), the second attendant on the west pier (your right). Lion plinth at the south end, valve wheel on the east pier.
- Vanity, basins and mirror on the west wall (z 2.2–4.8), towel horse at x 1.30, settee at z 5.55–6.28 with two poufs, side table with the tea, stove on the east wall.

## Files and module split

The room is seven plain scripts, each registering a factory on `window.LB.modules`; `room.js` is the thin boot that creates the `LB` core, installs no-op stubs for every contract name, calls the factories in order and runs the frame loop. The full contract (who owns what, load and update order, every exported name) is [`CONTRACT.md`](CONTRACT.md).

| File | Owns |
|---|---|
| `room.js` | boot, `LB` core, stubs, `LB.dispose()` |
| `lb-shell.js` | hall, vault, tub, steps, lion, valve, colliders, `LB.ground` |
| `lb-furnish.js` | mirror stack, basins, lights, settee, caddies, towel horse, decor, discoveries, ViewStream |
| `lb-figures.js` | Elenwë and the second attendant, poses, reach, props, `LB.addAttendant` |
| `lb-body.js` | the player's own body (the CC0 VRoid HairSample Male model, posed each frame), waist wrap and towels |
| `lb-water.js` | water surface, pours, ripples, splashes, foam, bubbles, steam |
| `lb-sound.js` | `LB.snd` |
| `lb-scene.js` | the wash (steps, `next`/`sit`/`standUp`/`basin`), `say`, `look`, the camera while seated, every interactable except the hatch, the helper hook, the pipe hook, `window.__bathhouse` |
| `wynn-lines.js` | Wynn's lines, `window.BATH_SECOND_LINES.wynn` |
| `maren-lines.js` | Maren's lines, `window.BATH_SECOND_LINES.maren` (loaded with `?second=maren`) |
| `tools/shot.js` | the headless test harness |

Globals are limited to `LB`, `__bathhouse`, `BathHelpers` and `BATH_SECOND_LINES`. `LB.dispose()` stops updates, cancels every timer and tween, removes listeners, interactables and colliders, disconnects audio and disposes what the modules made.

## The wash

Walk to the top step (or the seat bay) and press E: you go down the steps and sit on the warm ledge, and the two take the rim. One press of E per step; look up during the tub steps and the prompt reads "stand up" (early exit). Each step has an Elenwë part and an optional second-attendant part, so the whole wash runs with Elenwë alone (solo variants fill the gaps).

| # | id | Prompt | What happens | Ends at |
|---|---|---|---|---|
| (basin) | | wash your hands and face at the basin | optional, before the bath: tap, cupped hands, a splash to the face; Wynn dips a finger | basin |
| sit | | step down into the bath | down the steps, onto the ledge; both take the rim | tub |
| 0 | warm | let the lion run the warm water | Elenwë turns the valve, the lion pours, she pours the ewer over your left shoulder; Wynn holds her palm in the steam | tub |
| 1 | hair | let them soap your hair | rosemary soap, a foam crown, bubbles; Wynn blows a fingertip of foam at you | tub |
| 2 | arms | rest your arm along the rim | Elenwë sponges your left arm; Wynn your right (solo: the back of your hand) | tub |
| 3 | back | lean forward: shoulders and back | you lean over the water; both scrub a shoulder through the linen; Wynn blows bubbles through a wand (solo: Elenwë puffs a palmful of foam) | tub |
| 4 | feet | put your feet up on the rail (it tickles) | a long brush on your soles, you kick, a splash; Wynn hover-kneels on the water and pours her jug over your toes | tub |
| 5 | rinse | close your eyes for the rinse | the ewer over your head, eyes shut, the foam goes; Wynn rinses your right shoulder and catches a last bubble | tub |
| 6 | towel | climb out for a warm towel | up the steps; Elenwë wraps you in the sage towel, Wynn drapes the rose one on your shoulders | towel |
| 7 | mirror | wipe the steamed mirror | you wipe a window in the fog; Wynn traces a heart without touching the glass (solo: a word already written in the fog) | mirror |
| 8 | tea | settle on the settee for tea | barley tea and honey from the pot to the cup to your hands | settee |
| pipe | | ask for your pipe | `PipeRitual.start(...)` (see below) | settee |
| end | | stand up, clean and warm | the `washed` secret the first time, a bubble count afterwards | stand |

Each step names `from` (where it starts), `anchor` (where it ends) and `eAt`/`sAt` (where each figure is at its start). `__bathhouse.ensure(i)` places everyone for step `i`, so `sc.step = k - 1; next()` jumps to any step from a fresh load. Lines: Elenwë's tables are in `lb-scene.js`, Wynn's in `wynn-lines.js`; each slot picks `arr[(LB.visits + k) % arr.length]` so repeat visits vary.

Reach targets (`V(x, y, z)`: x to your left, z ahead, y world height) are the section 5 numbers; reach is checked against `LB.reachReport()` (see "Known weak points").

### Playful extras (closer, not sexual)

The scrub steps are close and playful: Elenwë leans in for a slow scalp rub and says something near your ear, counts your fingers, draws a heart on your back with one finger and makes you guess, pats twice when she is done, and flicks a little water back after you kick. While a scrub step plays, the wash prompt offers one optional press (the step goes on either way):

| Step | Prompt while it plays | What happens |
|---|---|---|
| hair | blow the foam off your nose | a puff of bubbles lands on Elenwë; she laughs |
| arms | give her hand a little squeeze | she squeezes back, a little pink, and tells you to let go |
| back | guess what she drew | wrong: it was a heart, it is always a heart (skip it and she tells you anyway) |
| feet | wiggle your toes at her | ten little hermits |
| rinse | splash her, gently | she gasps, laughs and splashes back |

The second attendant answers each one a beat later from her own table (keys `playHair`, `playArms`, `playBack`, `playFeet`, `playRinse`; a missing key stays silent). `__bathhouse.playLabel` is the current offer (or null) and `__bathhouse.play()` presses it; `sc.played[stepId]` records it. The limits above still hold: these are hands, water, foam, faces and laughter, the camera does not move onto anyone's body, and the reactions are a smile, a blush and a line.

### Pipe hook

After the tea, "ask for your pipe" calls

```js
PipeRitual.start({ E, FOLK, sc, hands, hold, say, look, V, prop, you: LB.you, seat: { x: 3.20, z: 5.95 },
                   done, slots: LB.slots, spots: LB.spots, STEPS, water: LB.water, tray: LB.slots.tray, LB })
```

with `sc.pipe = sc.busy = sc.pipeActive = true` first; `done()` clears `busy` and `pipeActive`. The tray lands at (3.20, 0.50, 6.71), clear of the settee; the companions are on their poufs at the ritual's sides. If `PipeRitual` is missing, a short Elenwë-only beat runs instead.

## Hook for extra attendants

Two kinds of extras can join without touching these files.

**Helpers** (sounds, props, a sprite, a familiar). Scripts loaded before `room.js` push onto `window.BathHelpers = window.BathHelpers || []`; scripts loaded later call `window.__bathhouse.addHelper(h)` (later pushes onto `BathHelpers` work too). A helper is

```js
{ id: 'moth', name: 'Moth', setup(api) { /* build */ return { update(dt, t) {}, onSit() {}, onStep(index, step) {}, onStand() {}, dispose() {} }; } }
```

All returned functions are optional, and every call is wrapped in try/catch (logged once), so a broken helper cannot break the room. `api` = `{ E, FOLK, sc, hands, hold, say, look, V, prop, seat, scene, STEPS, slots, spots, LB }`: everything the pipe ritual gets, plus `scene` (a group the room disposes; put your objects there), `STEPS` (each with a stable string `id`), and `slots`, free places `{ x, y, z, yaw }` that never collide with the companions at any step:

| Slot | x, y, z | Note |
|---|---|---|
| `besideElenwe` | 4.95, 0, 2.15 | standing |
| `second` | 5.20, 0, 4.40 | standing |
| `overTub` | 3.70, 1.10, 3.40 | floating |
| `vanity` | 0.35, 0.91, 3.00 | on the vanity top |
| `windowSill` | 3.20, 1.25, 7.02 | |
| `stoveTop` | 6.05, 0.78, 3.00 | |
| `tray` | 3.20, 0.50, 6.71 | reserved for the pipe ritual's tray |

`api.say(h.id, line)` shows `<b>name:</b> line`. Helpers never go in `FOLK`.

**A second attendant** (a full figure in the `second` role, at the player's right). `window.__bathhouse.addAttendant({ id, name, body, head, folk, at, ghost, height, lines, build })`, or a `BathHelpers` entry `{ attendant: { ... } }`:

- `folk: '<name>'` loads `window.BEDFOLK['<name>-body'/'-head']` through `Folk.load`; or `body`/`head` are raw base64 GLB strings in the same VRoid format.
- `suit: true` draws Elenwë's opaque swimsuit on the attendant (`suitColor` is its colour, a hex number; `bubbles: n` adds a drifting cloud of about n bubbles, decoration only: the suit must cover her on its own) (hiding her dress only once the suit has drawn), for an adult figure on the VRoid body (Maren does this).
- `ghost` is the opacity for a ghost (Wynn uses 0.62), `height` defaults to 1.72, `at` overrides the idle spot, `build(entry, LB)` runs once after load.
- `lines` is `{ [stepId]: [strings] }`; without it the room looks in `window.BATH_SECOND_LINES[id]`. Keys: `basin, sit, warm, hair, arms, back, feet, rinse, towel, mirror, tea, early, chat, finish`. A missing key just leaves that slot silent.
- Only one second attendant at a time: a later registration replaces the earlier one (removed and disposed). The pipe ritual picks up the new figure.

Example, Mother Hesketh (her model files are in `web/shared/folk/`):

```html
<script src="../shared/folk/hesketh-head.glb.js"></script>
<script src="../shared/folk/hesketh-body.glb.js"></script>
<script>
  (window.BathHelpers = window.BathHelpers || []).push({ attendant: { id: 'hesketh', name: 'Mother Hesketh', folk: 'hesketh', height: 1.70,
    lines: { warm: ['Lean back, child. The lion and I are old friends.'], chat: ['Mind the second step.'] } } });
</script>
```

## Companions in the water

Elenwë and Wynn wait wading in the foot well (`spots.*.idle`). When you sit, they run up to the steps, take an elbow each, walk you to the bay, then climb out by the piers and kneel at `rim` (`LB.paths.elenweBenchToRim`). Elenwë wears a slate crossed-halter bikini (`style: 'halter'` in `lb-figures.js`); Wynn wears a towel bandeau, wrap skirt and turban (`towelOutfit`). Figures that walk to a spot below 0 wade (`place` auto-sets `wade`).

## Testing

URL flags: `?go` skips the title, `nopolish=1` drops the castle layer, `dpr=1`, `at=x,z,yaw,pitch`, `mood=lanterns|morning`, `second=maren` (Maren Ashby instead of Wynn), `nowynn=1` (Elenwë alone), `noelenwe=1` (the empty-room fallback: a quiet soak).

`window.__bathhouse` = `{ sc, FOLK, next, sit, standUp, basin, STEPS, slots, spots, addHelper, addAttendant, ensure, say, look, bubbles, foam, vs, LB }`. `sc.busy` is true while a step plays; `sc.on` while you are in the wash; `sc.step` is the last step started.

Harness: `tools/shot.js` (headless Chromium, a local three@0.128.0; setup in [`OVERHAUL-BRIEF.md`](OVERHAUL-BRIEF.md)). Before an `idle` wait, eval `__wing.renderer.setPixelRatio(0.2)` so game time runs faster; set it back to 1 and wait about 3 s before a screenshot.

## Known weak points

- Reach was checked against `LB.reachReport()` with the skeleton's stand-in figures (a 100 ms sampler over a full wash), and the targets that clamped were tuned with the section 3.6 protocol: tilt 0.35, more lean, the target moved up to 6 cm toward the attendant. Final tuned calls: valve lean 0.25; hair Wynn `V(-0.14, 0.50, -0.02)` lean 0.3 tilt 0.35; arms Wynn `V(-0.50, 0.10, 0.26)` lean 0.6 tilt 0.3; back Elenwë `V(0.20, 0.12, -0.08)` lean 0.5 tilt 0.35, Wynn `V(-0.20, 0.12, -0.08)` lean 0.6 tilt 0.35; Wynn's mirror heart at 1.75 m (the spec's 2.2 m was out of her reach). With the stand-ins, Wynn's arms reach still reads about 1.2 × max and Elenwë's hair reach about 1.1 × max; the feet brush wants tool-tip targeting from FIGURES. Re-run the check with the final figures.
- Every placement in `ensure()` first rests the figure's hands, so nobody walks or snaps with an arm still reaching for the last step's target.
- The towel's open orientation in step 6 (`propTo('towel', …, sc.seat.yaw)`) depends on how FIGURES orients the towel prop.
- Sound cannot be heard in the harness; cue timing is verified only by code and logs.
- The basin beat's splash-to-the-face is a short camera dip and fade; there are no water droplets on the lens.
