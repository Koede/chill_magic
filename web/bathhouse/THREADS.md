# Lantern Bath overhaul: the seven parallel parts

Every part works the same way:

1. Check out branch `claude/project-thread-xc93pr` of Koede/chill_magic (it holds the design, the contract and a working skeleton of every module).
2. Create your own branch from it, named below, and work only there.
3. Read `web/bathhouse/OVERHAUL-BRIEF.md` (goal, hard limits, test harness) and `web/bathhouse/CONTRACT.md` (start with "Corrections and additions made by the skeleton", then sections 1 to 3, your own section 4.x, and section 5, the wash step table).
4. Edit only the files you own. If you need something from another module that the contract does not give you, use its stub, write the need in your final report, and keep going.
5. Test with `web/bathhouse/tools/shot.js`: headless Chromium plus a local three@0.128.0 from npm, because the sandbox cannot reach the CDN. Look at the screenshots. Check the hard limits against them.
6. Commit and push your branch. Do NOT open a PR or merge. Then message the thread "Add secret bathhouse room" with: your branch, what you built, what you verified, what is weak, and any contract changes.

Hard limits that bind every part (full text in the brief): Elenwë wears an opaque full-coverage bikini; Wynn wears her own clothes from her model; Juniper is not in the room; no nudity from any angle; foam and bubbles are never clothing; the camera stays neutral; nothing sexual in any line, pose or framing.

| # | Title | Model | Branch | Owns |
|---|---|---|---|---|
| 1 | Build the bath's sunken tub and room | Opus | `lb/shell` | `web/bathhouse/lb-shell.js` |
| 2 | Build the bath's mirror, sinks and lights | Sonnet | `lb/furnish` | `web/bathhouse/lb-furnish.js`, the fish panel in `web/baths/room.js` |
| 3 | Bring Elenwë and Wynn to life in the bath | Opus | `lb/figures` | `web/bathhouse/lb-figures.js` |
| 4 | Build the player's body in the bath | Sonnet | `lb/body` | `web/bathhouse/lb-body.js` |
| 5 | Build the bath's water, foam and bubbles | Opus | `lb/water` | `web/bathhouse/lb-water.js` |
| 6 | Build the bath's sounds | Sonnet | `lb/sound` | `web/bathhouse/lb-sound.js` (and a `bathhouse` entry in `web/shared/rooms.js` if section 4.6 asks for one) |
| 7 | Write the bath's wash scene and hooks | Opus | `lb/scene` | `web/bathhouse/lb-scene.js`, `web/bathhouse/wynn-lines.js`, `web/bathhouse/README.md`, the Lantern Bath rows in `web/README.md` and `web/wing-kit/README.md`, bible section 20 row 38 |

## 1. Sunken tub and room (`lb/shell`, contract 4.1 and 3.1)
The room's architecture: a south-facing barrel-vaulted bath hall in stone and marble; an ornate keyhole tub sunk into the floor with broad steps down, a seat bay with an underwater ledge, side piers for the attendants, a mosaic floor and a carved rim; the lion-head spout and brass taps; the rain window ahead; the hatch back to the Baths; colliders, `LB.ground` and wading. Use the repo's PBR textures, and merge static geometry so the room stays well under the draw-call budget in the contract. Acceptance: the checks in 4.1, and stills from the hatch, from the seat and from the settee.

## 2. Mirror, sinks and lights (`lb/furnish`, contract 4.2, 3.2, 6, 7)
The large ornate mirror: a room probe plus a soft painted blur plus a fog layer the player can wipe, no Reflector, never showing bodies. The vanity with two copper basins and brass taps that run. Every light and lantern, mood tuning, the towel horse, the settee, decor props from `assets/props`, the view-culling group handed to ViewStream, and the hidden fish panel on the Baths side. Acceptance: the checks in 4.2, and stills of the mirror (fogged, then wiped) and the sinks.

## 3. Elenwë and Wynn (`lb/figures`, contract 4.3)
Elenwë from `web/bedroom/elenwe-*.glb.js`, in an opaque, sage-green, full-coverage bikini with clean edges: full cups, a wide band and straps, high-waisted bottoms with full seat coverage. Wynn loads only through `Folk.load(THREE, 'wynn', { height: 1.72, ghost: 0.62 })`: never override her materials, renderOrder or depthWrite. Both get idle life (breathing, weight shift, blinking), heads and eyes that follow the player, mouths that move while they speak, reach IK, and poses (standing, sitting on the pier with legs in the water, kneeling). Also: hands and hold for props, `LB.addAttendant`, and the empty-room fallback. Acceptance: the checks in 4.3, and stills from the front, side and back at every spot.

## 4. The player's body (`lb/body`, contract 4.4)
The player's arms, shins and feet, and a linen bathing wrap: sitting on the underwater ledge, resting an arm on the rim, feet up on the rail, standing in a towel, sitting on the settee. Props held by "you" (the teacup). Acceptance: the checks in 4.4, and first-person stills at every step.

## 5. Water, foam and bubbles (`lb/water`, contract 4.5)
The tub's water surface (ripples, waterline, colour, and the oil colour if the contract has it), pour streams from the lion spout and the jug, splashes, foam that builds on the player's limbs where they are scrubbed and pops away, drifting iridescent instanced bubbles that wobble and pop on their own, and steam. Acceptance: the checks in 4.5; the bubble and foam counts must stay within budget.

## 6. Sounds (`lb/sound`, contract 4.6)
All sound: asset sounds through `E.sfx`, plus small WebAudio synths created only after a user gesture (bubble pops, scrubbing, pouring, drips, taps, a giggle for Elenwë, and a soft sigh and chime for Wynn), and the room tone. Acceptance: the checks in 4.6. The harness can't hear, so verify the timing and the node cleanup in code and through logs.

## 7. Wash scene and hooks (`lb/scene`, contract 4.7 and 5)
The wash state machine and choreography from the step table in section 5: the basin beat, getting in, each step with Elenwë's part and Wynn's optional part, camera targets, all lines (Elenwë in her voice, Wynn's in `wynn-lines.js`), early exit, replay variety, and the pipe-ritual hand-off. Also: `window.__bathhouse`, `LB.addAttendant` wiring, `BathHelpers` and `addHelper`, the journal secret, `LB.dispose`, and the docs. Acceptance: the checks in 4.7; the wash runs end to end, both with Wynn and with Elenwë alone.
