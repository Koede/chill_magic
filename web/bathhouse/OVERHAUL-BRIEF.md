# Lantern Bath overhaul: shared brief

Every module builder reads this, then `CONTRACT.md` (the module contract and full build specification; it wins on technical detail, this brief wins on goals and limits).


UPDATE 3 (latest; overrides everything else in this file, the designs, the specification and your own task prompt where they disagree):
- JUNIPER IS NOT IN THIS ROOM AT ALL. Remove her from the Lantern Bath completely (no figure, no juniper*.glb.js script tags, no lines, notes, README or bible-row mentions there). Do not touch her anywhere else in the game.
- The second attendant is WYNN, the castle's gentle ghost (data/npcs/wynn.json: melancholy-sweet, polite, archival phrasing, "my dear" only when moved, sighs then brightens). Her model is ON MAIN now: `web/shared/folk/wynn-head.glb.js`, `wynn-body.glb.js`, loaded with `web/shared/folk/folk.js` (`await Folk.load(THREE, 'wynn', { height: 1.72, ghost: 0.6 })`: translucent cyan, floats about 14 cm up with a slow bob, no shadows). She wears her own clothes from that model (a blue puff-sleeve blouse and shorts); keep them as they are, nothing hidden or removed. Load Wynn in index.html and use her as the second attendant at the player's other side (opposite Elenwe). She gets the same reach IK, hands(), hold(), say(), blink, look-at and idle as Elenwe (Folk.load gives the joined skeleton; drive her bones the way the room drives Elenwe's). Her hands may be slightly translucent; props she holds stay solid. Her helping is gentle and a little uncanny in a cozy way (she cannot quite feel temperature, she is fascinated by bubbles, she remembers the bath from two hundred years ago, she drifts through the tub rim).
- Wynn's look (from the casting thread, PR #87 on main, after this branch was cut; the integrator and later stages must `git fetch origin && git merge origin/main` first): load her ONLY with `window.Folk.load(THREE, 'wynn', { height: 1.72, ghost: 0.62 })` (or `Folk.ghostify` after joining). That draws her as one see-through shell with a depth pre-pass. Never replace or re-tint her materials with a plain transparent material, never change her renderOrder or depthWrite: that brings back a patchy look the creator rejected. Hands, IK and poses on her bones are fine.
- The wash must ALSO work, completely and well, with Elenwe alone if the Wynn files fail to load or are removed (each step has an Elenwe part and an optional second-attendant part).
- `window.__bathhouse.addAttendant({ id, name, body, head, folk, at, ghost, height, lines, build })` (also accepted from `window.BathHelpers` entries with `attendant: {...}`) is the generic slot the room itself uses for Wynn: `folk: 'wynn'` means load via Folk from window.BEDFOLK; `body`/`head` are raw base64 GLB strings in the same VRoid format; `lines` is `{ [stepId]: [strings] }`. The figure goes into `FOLK[id]` and takes the `second` role. Only one second attendant at a time; a later registration replaces the earlier one. Document it; Mother Hesketh may be added later this way by another thread.
- Wynn's lines for every step live in `web/bathhouse/wynn-lines.js` (plain script setting `window.BATH_SECOND_LINES.wynn`), loaded by index.html.
- The pipe ritual is ON MAIN: `web/shared/pipe-ritual.js` (docs `web/shared/PIPE-RITUAL.md`, demo `web/shared/pipe-ritual-demo.html`). The bathhouse already loads it and calls `PipeRitual.start({ E, FOLK, sc, hands, hold, say, look, V, prop, you, seat, done })` after the tea. Keep it working in the new room: read pipe-ritual.js to see exactly what it needs from ctx (seat, you, FOLK ids, where it puts its tray and the lying-back view) and give it a sensible place (for example a wide tub step or the rim as the tray spot, and lying back against the tub's sloped end). It already supports Elenwe plus one other figure from FOLK (default second helper id is 'wynn'). Do not edit pipe-ritual.js unless a real bug forces it; adapt the room to it.
- Hard limits apply to every attendant: fully clothed in her own clothes (Elenwe: the full-coverage bikini), nothing hidden, nothing sexual.

Repo: Koede/chill_magic. The overhaul's integration branch is `claude/project-thread-xc93pr`; each module is built on its own branch cut from it, and merged back by the integrating thread.
The room: `web/bathhouse/` (index.html, room.js, README.md), built on `web/wing-kit/kit.js` (three.js r128 global build, no modules, no build step).
The hidden door is in `web/baths/room.js` (brass fish in the south wainscot). Related: `web/shared/arrive.js`, `web/shared/polish.js`, `web/shared/view-stream.js`, `web/README.md`, `web/wing-kit/README.md`, `docs/design_bible.md` section 20 row 38.
The figures come from `web/bedroom/*.glb.js` (VRoid-derived; `web/bedroom/index.html` has the most advanced figure code: expressions, look-at, speaking mouths, poses, hair).

## Goal
The creator asked to overhaul the Lantern Bath, in their words: "overhaul the washing, it shouldnt be like japanese washing, it should be an ornate tub built into the ground, multistep with large mirror and sinks". So:
- Drop the Japanese bathhouse look (cedar ofuro, wash stool, paper lanterns, duckboards). Rebuild the room as an ornate old-castle bath that belongs in Wrenhaven (cozy dark academia, Pacific Northwest headland, candle and lantern light, rain on the window): stone and marble, tile mosaic, brass and copper, carved detail.
- The centrepiece is an ORNATE TUB SUNK INTO THE FLOOR with several broad steps leading down into it (a stepped, multi-level sunken bath), with a carved or tiled rim, brass taps or a spout, and a seat ledge under the water.
- A LARGE MIRROR (ornate frame) and SINKS (washbasins with brass taps, on a marble or stone vanity) along a wall.
- The washing now happens IN the sunken tub: you walk down the steps and sit on the underwater ledge in your linen bathing wrap, in warm bubbly water, and Elenwe and Wynn tend to you from the rim and the steps. Keep it multistep (one press of E per step, bible: "step by step, never tedious"), with at least the same beats as now (warm water, hair, arms, shoulders and back, feet, rinse, towel, tea, then the pipe hook), and feel free to add sink and mirror beats (for example washing hands or face at a basin first, a towel-wrapped look in the steamed mirror at the end).
- The mirror: the player is a blank slate (bible), so do not show a detailed player face. A steam-fogged mirror with soft blurred reflections (and maybe a patch you can wipe) is the intended look. A real planar reflection is allowed if cheap (three r128 `examples/js/objects/Reflector.js` from the same jsdelivr three@0.128.0 path the pages already use for GLTFLoader is acceptable; the harness only routes three.min.js and GLTFLoader.js, so add a route in a COPY of shot.js if you need another example script, never a new CDN host).
- Also overhaul quality across the board: lighting and materials, the two companions (natural idle, eyes and head that follow you, mouths that move when they speak, hands that really hold things), the player's own arms and legs, water (surface, pour, ripples, splashes), foam and bubbles (drift, wobble, pop over time), sounds (water, scrub, pops, giggles), and the choreography and dialogue of the wash.
- The room name "The Lantern Bath" and the folder `web/bathhouse/` stay. The hidden door in the Baths stays (brass fish in the south wainscot).
Quality bar: the best rooms in this repo (bedroom, library). Follow the repo's realistic-asset direction: use the PBR texture sets in `assets/textures`, the scanned props in `assets/props` (via `E.model` or GLTFLoader) and the sounds in `assets/audio` where they fit; procedural only where no asset exists.

## Hard limits (do not cross, do not "improve" past them)
- Cozy, silly, affectionate. Never sexual or explicit (bible section 7, section 20 rows 29 and 38). No nudity, ever.
- Elenwe (adult elf, 243, 6 ft) wears an ordinary FULL-COVERAGE bikini, replacing the current tank top and shorts: a supportive top with full cups, a wide under-band and shoulder straps (think athletic bikini top), and full-coverage bottoms (high waistband just under the navel, full seat coverage at the back, normal leg line at the front). Opaque, one calm colour (sage green), always fully visible. Nothing skimpier: no string, no micro, no thong, no cut-outs, no transparency. Clean edges (the current per-triangle cut is jagged).
- Bubbles and foam are never clothing. Never place, size or tune foam to hide the swimsuit or to suggest nudity. Light foam on forearms and shoulders is fine.
- Neutral camera. During the wash the two stay at the player's sides (on the rim or the steps) and the view is hands, water, foam, the tub and the room. If a mirror reflection is real, keep it steam-fogged or soft enough that it is an atmosphere piece, not a way to look at bodies. No camera move, pose, jiggle physics, or line of dialogue that sexualises anyone. Elenwe's existing `bust: 1.2` figure setting stays as it is (bible row 27: "no jiggle physics").
- The player wears a linen bathing wrap; only arms, shins and feet show.
- Dialogue: Elenwe is soft-spoken, old-fashioned, warm then teasing (under ~25 words a line). Wynn is melancholy-sweet, polite, archival ("I believe the entry reads"), sighs then brightens. Bracketed vocal cues like [giggles]. Original text only.
- No LLM calls, no microphone. No new CDN dependencies. Keep three.js r128 global build.
- Never hand-edit CSVs in `data/`. Do not change confirmed decisions in `prompt.md`.

## Contracts that must keep working
- `window.PipeRitual.start({ E, FOLK, sc, hands, hold, say, look, V, prop, seat, done })` hook after the tea step (another thread is building against it). Keep these names and meanings; you may ADD fields.
- Required: a helper hook for small extra helpers (sounds, props, a sprite, a familiar) besides the second-attendant slot. Scripts loaded before room.js push onto `window.BathHelpers = window.BathHelpers || []`; scripts loaded later call `window.__bathhouse.addHelper(h)`. A helper is `{ id, name, setup(api) }`, where `setup` returns `{ update(dt, t), onSit(), onStep(index, step), onStand() }` (all optional). `api` carries everything the PipeRitual hook gets (`E, FOLK, sc, hands, hold, say, look, V, prop, seat`) plus `scene`, `STEPS` (the step list, each with a stable string `id`), and `slots`: named free standing or floating places with `{ x, y, z, yaw }` in room coordinates that do not collide with the two companions at any wash step, at least `slots.besideElenwe` and `slots.second`. `say(id, line)` must work for a helper's own id (show its `name`). The room calls `onSit`, `onStep` at the start of each step, `onStand`, and `update` every frame, each wrapped in try/catch so a broken helper cannot break the room. Document it in `web/bathhouse/README.md` under "Hook for extra attendants". Stage 4 SCENE owns this; The figures stage must leave the slot positions free. Verify it with a fake helper in the harness.
- `window.__bathhouse` with at least `{ sc, FOLK, next, sit, standUp }`, and `sc.busy`, `sc.on`, `sc.step` semantics (the test harness uses them).
- Door both ways: Baths fish panel -> `../bathhouse/index.html?from=baths`; hatch -> `../baths/index.html?from=bathhouse` (arrive.js places you at the panel).
- Small static props stay under a group handed to `ViewStream.attach` (the view-culling library), `vs.tick(dt)` each frame.
- If the figure files fail to load the room must still work (empty-room fallback).
- Performance: this must run on a mid laptop. No per-frame allocations in hot loops where avoidable, keep draw calls sane (InstancedMesh for many bubbles/foam), no shadow-casting point lights beyond one or two.

## Test harness (headless Chromium, software GL: slow, about 1 to 8 fps)
`web/bathhouse/tools/shot.js` serves the repo and routes the three.js CDN to a local copy (the sandbox cannot reach the CDN). One-time setup, outside the repo:

    mkdir -p "$SCRATCH/three" && cd "$SCRATCH/three" && npm init -y >/dev/null && npm i three@0.128.0

Then, from your own output directory:

    THREE_DIR="$SCRATCH/three/node_modules/three" ROOT=$(git -C /path/to/your/checkout rev-parse --show-toplevel) PORT=<free port> \
      timeout 550 node /path/to/your/checkout/web/bathhouse/tools/shot.js '<json plan>'

Plan = array of steps, run in order. A step may have: `url` (relative to /web/, waits `wait` ms after load, default 9000), `eval` (JS string run in the page; its JSON result is printed), `idle: 1` (wait until `__bathhouse.sc.busy` is false), `wait` (ms), `shot` (screenshot name, written as <name>.png in the cwd). It prints console errors and warnings at the end; GL "ReadPixels" and AudioContext autoplay warnings are noise.
Example:

    [{"url":"bathhouse/index.html?go&nopolish=1&dpr=1","wait":12000,"shot":"room"},
     {"eval":"__bathhouse.sit()","idle":1},
     {"eval":"__bathhouse.next()","wait":8000,"shot":"step0"}]

URL options: `?go` skips the title, `nopolish=1` drops the castle layer, `dpr=1`, `at=x,z,yaw,pitch` places the player, `mood=`, `weather=`, `nowynn=1`, `noelenwe=1`. `window.__wing` is the engine; `window.__bathhouse` and `window.LB` the room (see CONTRACT.md for testing tips).
Game time advances by frame dt clamped to 0.05 s, so use `idle` rather than fixed waits, and jump steps (see CONTRACT.md) instead of playing the whole chain every time. Look at the PNGs. Always `node --check` your files first.

## Working rules
- Commit and push your own branch. Do NOT open a PR and do NOT merge: the integrating thread ("Add secret bathhouse room") merges every module branch into `claude/project-thread-xc93pr` and opens the one PR. No model names anywhere in the repo.
- Do not use /mnt/project-files. Keep scratch files outside the repo.
- Keep `web/bathhouse/README.md` true to what the room does. You may split room.js into several plain scripts in `web/bathhouse/` if it helps (add them to index.html).
- Report honestly: what you changed, what you verified with the harness (and saw in the screenshots), and what is still weak or untested.

## Unified game (added later)
The project is becoming one unified game that a single shell loads rooms into. Keep the Lantern Bath self-contained and unloadable: everything it creates hangs off the room's own scene and the `LB` namespace, global names are limited to the documented ones (`LB`, `__bathhouse`, `BathHelpers`, `BATH_SECOND_LINES`), timers, listeners and audio nodes are tracked so a future `LB.dispose()` can remove them (provide `LB.dispose()` that stops updates, clears timers and listeners, disconnects audio, and disposes geometries, materials and textures it made), and nothing assumes it is the only room on the page beyond what the wing kit already does.
