# The Lantern Bath: module contract

This is the build contract for the seven parallel modules of the Lantern Bath overhaul. It is the build specification, copied, with
the corrections the skeleton stage had to make (listed first, and marked **[corrected]** or **[added]** where they occur below).

Precedence: the shared brief's UPDATE 3 (Juniper is not in this room; Wynn is the second attendant, loaded only through
`Folk.load(THREE, 'wynn', { height: 1.72, ghost: 0.62 })`, her materials, renderOrder and depthWrite never touched; the wash works with
Elenwë alone), then this file.

The skeleton is in place: `room.js` is the thin boot file and every module file exists as a working stub that registers itself and
exports every contract name. Replace your stub's insides; keep its shape.

## Corrections and additions made by the skeleton

1. **`LB.flags.noelenwe`** was `/[?&]noelenwe=1/` (a RegExp, always truthy). It is now `/[?&]noelenwe=1/.test(location.search)`.
2. **`LB.sc` gains `lock: false`** (E.slow reads it) and SCENE adds `quiet` (the empty-room soak). `LB.sc` is one object for the whole
   session: `sit()` assigns its fields, it never replaces it (the harness and the pipe ritual hold the reference). The same holds for
   `LB.FOLK`, `LB.you` and `LB.decor`: fill them in place. `LB.water`, `LB.snd` and `LB.mirror` may be replaced wholesale by their owner
   during its factory; everyone else reads them at runtime.
3. **`LB.groups`** (`shell`, `furnish`, `figures`, `water`, `scene`) were referenced but never created. room.js creates them (empty
   groups in the scene) before any factory runs.
4. **Tracked kit handles [added]**: `LB.use1(obj, label, fn, opts)`, `LB.collideBox(x0, z0, x1, z1)`, `LB.collideCircle(x, z, r)` wrap
   the kit calls and are switched off at dispose. Use them instead of `E.use1` / `E.collideBox` / `E.collideCircle`.
   `LB.ownDeep(root)` [added]: at dispose, remove `root` and dispose every geometry, material and texture under it (each module calls it
   on its own group). Colliders made inside `E.roomWalls` cannot be removed (kit limitation).
5. **Nothing that carries an `E.use1` handle may be parented to `E.camera` [corrected]**. `E.use1` writes `obj.userData.ix = ix`, and
   `ix.obj` points back at the object; `Object3D.clone()` deep-copies `userData` through JSON, which overflows the stack. Both
   `ViewStream.attach` and the pipe ritual call `camera.clone()`. The ritual's start crashed on exactly this. So the next-step prompt is a
   box in `LB.groups.scene` that SCENE moves to camera-local (0, −0.15, −0.9) every frame. First-person hands (BODY) may still be
   camera children, since they carry no `E.use1`.
6. **"stand up" [corrected]**: a separate camera-parented box at (0, 0.55, −0.9) can never be aimed at, because it moves with the view.
   The one prompt reads "stand up" (and calls `standUp()`) while the player looks more than 0.3 rad above the step's pitch during tub
   steps 0 to 5.
7. **Steps carry `from` as well as `anchor` [corrected]**. `anchor` is where a step ends. `from` is where it begins (tub for steps 0 to 6,
   towel for the mirror, mirror for the tea). Each step also names `eAt` and `sAt`, the figure spots at the step's start (the previous
   step's end spots). `ensure(i)` places the player at `from` and the figures at `eAt`/`sAt`, and returns the seconds to wait. `runStep`
   starts the step's timeline only after that wait. Otherwise a jump to the towel step would snap you to the towel and then walk you
   out of the tub from there.
8. **FOLK entries gain `spot` and `moving` [added]**. `spot` is the name of the last `LB.place()` target, or null for an object target.
   `moving` is true while she walks or glides. `ensure()` skips a figure whose `spot` already matches and who is not moving.
9. **SCENE wires `E.use1` on other modules' objects at runtime [corrected]**. The cross-module rule forbids reading `LB.sinks[0].hit`,
   `LB.mirror.hit`, `LB.duck.obj`, `LB.shell.obj`, `LB.rules.obj` and the FOLK hit boxes during SCENE's factory. SCENE wires each one
   in its update, once the object exists, and skips missing ones.
10. **Exported discovery objects are stable Groups [added]**: `LB.duck.obj`, `LB.shell.obj` and `LB.rules.obj` exist at FURNISH's
    factory time, and models load *into* them. The duck is not under the ViewStream root (WATER floats it), so it lives in
    `LB.groups.furnish`.
11. **Who positions props [added]**: a prop whose `holder` is `'you'` is positioned by BODY (`LB.youHold`). FIGURES positions every
    other prop, held or parked.
12. **`LB.you` [corrected]**: room.js creates it and adds it to the scene, with `joints`, `radius`, `wet` and `pose` already set; BODY
    fills that group and never replaces it. BODY's `'hidden'` pose hides an inner group, so `LB.you.visible` stays the pipe ritual's
    toggle.
13. **Paths [corrected]**: `LB.paths.elenweRimToTowel` lists the stand-up point (3.95, 1.40) as index 0, so `atWaypoint: 5` is
    (1.62, 1.90), where she takes the towel off the horse. "elenweToIdle from the pouf" is the named path `LB.paths.elenwePoufToIdle`.
14. **Data shapes [added]**: each `LB.anchors` entry is `{ x, z, yaw, ground, eye }`. Each `LB.spots[role]` entry is
    `{ x, y, z, yaw, pose }`, with "stand (hover)" written as pose `'stand'` (FIGURES knows Wynn hovers). Each `LB.slots` entry is
    `{ x, y, z, yaw }`.
15. **Shapes in plan [added]**: `ShapeGeometry`/`ExtrudeGeometry` followed by `rotateX(−π/2)` maps shape (x, y) to world (x, ·, −y),
    so plan shapes are drawn with y = −z (see `lb-shell.js`).
16. **Timer safety [added]**: `LB.wait` and `LB.tween` catch an exception in their callback, log it (at most three times) and cancel
    that timer, so a bad callback cannot fire every frame inside the kit loop.
17. **Dispose [added]**: `LB.dispose()` also switches off the tracked interactables and colliders, restores `E.ground`, `E.slow` and
    `E.windowDist`, and deletes `window.__bathhouse`. SCENE's dispose disposes the hosted pipe ritual if it belongs to this engine.
18. **`window.__bathhouse`** also exposes `ensure`, `say` and `look`. `bubbles`, `foam` and `vs` are getters (read at call time). FURNISH
    stores its ViewStream instance as `LB.vs`.
19. **Core extras [added]**: room.js also creates `LB.names = {}` (helper display names), `LB.secondLines = {}`, `LB.colliders = {}`,
    `LB.mods` (the module instances, for debugging), and stubs for `LB.role`, `LB.propPark`, `LB.probe`, `LB.mirror.glass` and
    `LB.water.bubbles`/`foam`.
20. **Wynn's reach [note for FIGURES and SCENE]**: in the stub's rest pose, her measured chain at 98.5% is 0.429 m, not 0.443. FIGURES
    acceptance 4 should read "Wynn at ≤ her measured max", and the tuning protocol (section 3.6) applies to her too. Clamps seen with
    the spec's untuned targets in the stub (approximate poses, no tilt yet, no tool-tip grip):
    - arms: Wynn L 0.444;
    - back: Elenwë R 0.52;
    - feet: Elenwë R 0.90 (brush tip, expected until tip targeting exists), Wynn L 0.63 (stub hover-kneel);
    - rinse: Wynn L 0.446.

    Everything else stayed inside reach.

### Testing tips

- The harness renders at about 1 frame a second at full size. Before an `idle` wait, eval `__wing.renderer.setPixelRatio(0.2)`, then
  `__wing.renderer.setPixelRatio(1)` and wait about 3 s before a `shot`. Game time then runs 4 to 5 times faster.
- Jump to step k with a fresh load and `__bathhouse.sc.step = k - 1; __bathhouse.next()`, which works from outside the wash too.
- `PipeRitual.hosted.r.stop()` ends a running ritual (its `done()` clears `sc.busy` and `sc.pipeActive`).

---

## 0. Verdict: what we are building and why

Base plan: the architecture of Design 1 (south-facing barrel-vaulted room, keyhole tub, lion spout, mirror and two copper basins on the
west wall, rain window ahead).

Taken from Design 3:
- The seat-bay layout: the player sits in a narrow bay and the two attendants sit on the side piers with their legs hanging into the main
  basin. This is the only layout where the reach numbers close.
- The floor-level settee for tea and the pipe.
- No Reflector. The mirror is a room probe plus painted soft blur plus a wipeable fog layer. This needs no new script route and can never
  show a body.
- The room probe also gives every brass, marble and water surface real reflections.
- ensure() snapping, so harness jumps always work.
- The Wynn render-order analysis, corrected for main's depth pre-pass (section 9).

Taken from Design 2:
- Attendants keep one rim seat through the whole soak; only lean, tilt, hands and gaze change.
- Fog writing that changes on each visit.
- The duck, the shell and the house rules as small discoveries.
- Line rotation by visit count.

Taken from Design 1:
- Wynn on the right and Elenwë on the left at all times.
- The towel climb-out, the mirror beat and the tea on the settee.
- The materials list, lights, sightline checks, vault and rib geometry.
- Most of the dialogue.

New in this specification:
- Each attendant has a bath caddy beside her outer hip, so every tool can be picked up within arm's reach.
- A generic pickup and handoff in hold().
- Tool-tip targeting for brushes.
- A "tilt" (side bend toward the player) in hands(). The reach numbers need it.

Fixed facts the plan obeys:
- PipeRitual.start uses only seat.x and seat.z.
- Its tray goes to (seat.x, 0.5, seat.z+0.76) on legs down to y 0. Its prep view is at (seat.x, 1.0, seat.z+0.26); its lie view at
  (seat.x, 0.86, seat.z−0.28), yaw π, pitch 0.42. (Verified in the skeleton: the prep camera lands at (3.20, 1.00, 6.21).)
- Elenwë is side −1 in the ritual; the other figure in FOLK is side +1.
- The ritual caches its geometry at the first call.
- So the pipe happens on dry floor, at a settee whose seat is PIPE_SEAT = (3.20, 5.95).
- Arm reach is about 0.48 m for Elenwë and 0.45 m for Wynn (measured 0.429 at 98.5%, see correction 20), and IK clamps at 98.5%.
  Everything an attendant touches is placed within those numbers, measured from the shoulder positions in section 3.6.

## 1. Global rules for all seven engineers

Repo and branch:
- Repo /home/user/chill_magic, branch claude/project-thread-xc93pr. The skeleton already merged origin/main (folk.js with the depth
  pre-pass ghostify, PR #87; the `bathhouse` preset in web/shared/rooms.js; the Lantern Bath row in SOUNDSCAPE.md).
- Nobody re-adds the preset; SOUND only tunes it.

Engine and files:
- three r128 global build, wing kit, classic scripts. No modules, no new CDN hosts.
- One file per module in web/bathhouse/: lb-shell.js, lb-furnish.js, lb-figures.js, lb-body.js, lb-water.js, lb-sound.js, lb-scene.js,
  plus wynn-lines.js (SCENE).
- room.js is the thin boot (skeleton, then integrator).
- You edit only your own files, plus the shared files assigned to you in section 11.

Globals:
- The only globals are LB, __bathhouse, BathHelpers and BATH_SECOND_LINES.
- FIGURES may add keys to the existing window.BEDFOLK for raw addAttendant bodies (documented, and removed again in dispose).

Module file shape (every module):

```js
(function () { 'use strict';
  const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
  LB.modules.shell = function (LB) { /* build, export onto LB */ return { update(dt, t) {}, onMood(name, mood) {}, dispose() {} }; };
})();
```

- Use the module's own key: shell, furnish, figures, body, water, sound, scene.
- At load time a file only registers its factory. FURNISH may also register LB.cfgParts (section 2.3).
- Nothing touches the scene or E before build.

Cross-module rule:
- During its factory call a module may read only LB core fields (section 2.2) and SHELL's data exports (shell runs first).
- It may call another module's functions only at runtime: from its own update, from tween and wait callbacks, or from functions other
  modules call.
- room.js installs no-op stubs for every contract name before any factory runs (section 2.4). So any module can be developed and tested
  alone, and a crashed module degrades to stubs.

Engine single slots: use only the LB wrappers.
- Never call E.each. room.js owns the frame loop.
- Never call E.wait or E.tween directly; use LB.wait and LB.tween, which are cancellable and die with dispose.
- Never set E.onMood or E.onWeather; return onMood from the factory.
- E.ground, E.slow and E.windowDist are set only by SHELL. Interactables are made only by SHELL (the hatch) and SCENE (everything
  else), through `LB.use1` **[corrected: LB.use1 instead of E.use1]**.

Hot loops:
- No allocation in any per-frame path: no new Vector3, no clone(), no array literals.
- Each module keeps its own scratch objects.
- LB.V() allocates. Use it only in step-time code, or pass the `out` argument.

Instancing: foam, bubbles, droplets, ripples, rim candles and limb segments are InstancedMesh or pooled.

Shadows: exactly one shadow-casting point light (the chandelier) plus the kit sun. Discard-cut or translucent meshes have castShadow
false.

Dispose: every geometry, material, texture, canvas texture, lamp, listener, timer and audio node a module creates is registered with
LB.own() / LB.ownDeep() or tracked by the module, and released in its dispose().

Harness and commits:
- Harness: shot.js as in the brief, with your own port and output directory. Syntax-check every file first:
  `node -e "new Function(require('fs').readFileSync('web/bathhouse/lb-xxx.js','utf8'))"`
- Look at the PNGs with Read.
- Commit your own files when your checks pass. End the message with the two lines from the brief. No push, no PR, no model names in the
  repo.

## 2. Boot file (room.js) and index.html

### 2.1 index.html script order

- In head: ../shared/arrive.js
- In body, in this order:
  1. https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
  2. https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
  3. ../bedroom/elenwe-head.glb.js, ../bedroom/elenwe-body.glb.js
  4. ../shared/folk/wynn-head.glb.js, ../shared/folk/wynn-body.glb.js
  5. ../shared/folk/folk.js
  6. ../shared/view-stream.js
  7. ../wing-kit/kit.js
  8. ../shared/pipe-ritual.js
  9. wynn-lines.js
  10. lb-shell.js, lb-furnish.js, lb-figures.js, lb-body.js, lb-water.js, lb-sound.js, lb-scene.js
  11. room.js
  12. ../shared/polish.js (defer)
- No juniper*.glb.js tags. No Reflector.js.

### 2.2 LB core (created and filled by room.js inside build(E), before any factory)

Fields:
- LB.E, LB.T, LB.scene, LB.camera (E.camera), LB.P (E.player). LB.alive = true.
- LB.flags = { nowynn: /[?&]nowynn=1/.test(location.search), noelenwe: /[?&]noelenwe=1/.test(location.search) } **[corrected]**.
- LB.visits: an integer read from localStorage 'lb.visits' (try/catch, default 0). SCENE increments and stores it at each sit().
- LB.sc = { on:false, step:-1, busy:false, yaw:Math.PI, pitch:-0.3, wob:0, pour:0, held:{}, pipe:false, pipeActive:false, anchor:'tub',
  seat:{x:3.20, z:1.54, yaw:Math.PI}, lean:0, washedHands:false, lock:false } **[lock added]**.
  - SCENE owns the semantics. sc.seat is the current anchor's position and base yaw; V() is relative to it.
- LB.FOLK = {}. The single shared object. FIGURES fills it and nobody replaces it.
- LB.names = {}, LB.secondLines = {}, LB.colliders = {} **[added]**.
- LB.groups = { shell, furnish, figures, water, scene } **[added]**: empty groups in the scene.

Functions:
- LB.V(x, y, z, out): returns a world Vector3 (out if given, else new). x is toward the player's left, z is ahead, y is world height
  absolute. Formula: a = sc.seat.yaw; left = (−cos a, 0, sin a); ahead = (−sin a, 0, −cos a);
  result = (seat.x + left.x·x + ahead.x·z, y, seat.z + left.z·x + ahead.z·z). For a = π this is exactly (seat.x + x, y, seat.z + z).
- LB.lerp, LB.clamp, LB.smooth (copies of the kit's).
- LB.wait(sec, fn) returns { cancel() }. It runs on E.wait and does nothing if cancelled or if !LB.alive. Exceptions are caught
  (correction 16).
- LB.tween(dur, fn(k), done, ease) returns { cancel() }. It runs on E.tween and neutralises fn and done on cancel.
- LB.on(target, type, fn, opts): a tracked addEventListener.
- LB.own(x): registers any object with dispose() (geometry, material, texture, render target) or an Object3D to remove. Returns x.
- LB.ownDeep(root) **[added]**: removes root and disposes everything under it at dispose.
- LB.use1, LB.collideBox, LB.collideCircle **[added]**: tracked kit wrappers (correction 4).
- LB.probeHide = []. Modules push Object3Ds that must be hidden while FURNISH captures the room probe.
- LB.dispose():
  1. Sets alive false.
  2. Cancels all LB timers and tweens.
  3. Calls each module's dispose() in reverse init order.
  4. Switches off the tracked interactables and colliders.
  5. Removes tracked listeners and owned objects.
  6. Restores E.ground, E.slow and E.windowDist.
  7. Clears window.__bathhouse.

### 2.3 Wing.boot config (room.js)

- id 'bathhouse', title 'The Lantern Bath'.
- intro: "A bath nobody put on the plans: marble sunk into the floor, a stone lion who pours, a big mirror gone blind with steam, and two
  people who were clearly expecting you."
- bounds { x0:0.15, z0:0.15, x1:6.25, z1:7.05 }. start { x:1.20, z:0.80, yaw:Math.PI+0.6 }.
- soundRoom { roof:'none', windows:1, fire:'none', walls:'thick', sea:0.05 }. weather 'rain'. focus [3.2, 0, 3.6], shadowBox 8.
- env and moods are taken from LB.cfgParts if FURNISH registered them at load time (LB.cfgParts = { env, moods }). Otherwise room.js
  uses its fallbacks: the old room's two moods plus steam 1 / 0.6, mirrorFog 0.85 / 0.7 and lamps { night, niche } 1 / 1 and
  0.35 / 0.3, and the env fallback of section 6.

build(E):
1. Fill the LB core.
2. Install stubs.
3. For each key in INIT order, call the factory inside try/catch, storing the returned object.
4. Set E.onMood = (n, m) => each module's onMood.
5. E.onWeather = () => {}.
6. Return { update(dt, t) }. update runs each module's update in UPDATE order inside try/catch, logging only the first error per
   module.

INIT order: shell, furnish, figures, body, water, sound, scene.
UPDATE order: scene, figures, body, water, furnish, shell, sound. Scene sets goals, figures solve poses, body solves the player's limbs,
water sticks foam to the solved bones and joints; furnish then handles the mirror, lights and ViewStream; shell small animated bits;
sound the loops.

### 2.4 Stubs room.js installs (modules overwrite them)

- LB.snd = { pop, scrub, pour, splash, giggle, sigh, chime, tap, cloth, voice, file, ready:()=>false }, all no-ops.
- LB.pour, LB.lather, LB.blow, LB.splash, LB.steam: no-ops.
- LB.water = { y:-0.12, foamLevel:0, popped:0, ripple(){}, float(){}, unfloat(){}, popNear(){}, mesh:null, bubbles:null, foam:null }.
- LB.hands(){}, LB.hold(){ return 0 }, LB.pose(){}, LB.place(){ return 0 }, LB.look(){}, LB.face(){}, LB.talk(){}, LB.propTilt(){},
  LB.propTo(){}, LB.propPark(){}, LB.role(){ return null }.
- LB.addAttendant = () => Promise.resolve(null). LB.reachReport = () => [].
- LB.figuresReady = Promise.resolve({ elenwe:false, second:null }). LB.prop = {}.
- LB.you = new T.Group() (added to the scene; joints {}, radius, wet 0, pose 'hidden'); LB.bodyPose(){}, LB.bodyHand(){},
  LB.youHold(){}, LB.towel(){}.
- LB.mirror = { glass:null, wipe(){}, stroke(){}, write(){}, reveal(){}, fog(){}, worldAt(u, v, out){ return out }, hit:null }.
- LB.sinks = [], LB.lights = {}, LB.probe(){}.
- LB.decor = new T.Group() (added to the scene).
- LB.tub, LB.seat, LB.slots, LB.spots, LB.anchors, LB.paths, LB.ground are filled by SHELL. Their numbers are also in section 3, so
  others can hard-code fallbacks.

## 3. Coordinate plan

Conventions:
- Metres. x is east, z is south, y is up. The deck floor is at y 0.
- Kit yaw: the forward direction is (−sin a, −cos a). a=0 faces north, π south, π/2 west, −π/2 east.
- Figures face −Z in model space (verified in the skeleton), so the same yaw convention applies to figure roots.
- The player's left while facing south is +x. Elenwë is always on the player's left; Wynn (the second attendant) on the right.

### 3.1 Shell (SHELL)

Room size and walls:
- W 6.40 (x 0–6.40), D 7.20 (z 0–7.20).
- Walls 0.45 thick, 3.00 high: `E.roomWalls(6.4, 7.2, 3.0, 0.45, plaster, holes, LB.groups.shell, { N:0.7, S:0.7 })`. The N and S
  lunette tops meet the vault (their arc radius is 7.66, the vault's).

Barrel vault (axis north–south, rises 0.70 to a crown at 3.70):
- CylinderGeometry(7.66, 7.66, 8.1, 40, 1, true, −0.431, 0.862), then rotateX(−π/2). Mesh at (3.2, −3.96, 3.6). Plaster, DoubleSide.
- Ribs: TorusGeometry(7.6, 0.09, 4, 24, 0.862) at (3.2, −3.96, z) for z = 1.8, 3.6, 5.4, rotation.z = π/2 − 0.431. (Checked on screen in
  the skeleton: they follow the vault.)

Wall finish:
- Stone dado 0–1.05, as E.slab strips 0.03 proud of each face.
- Black-marble chair rail 1.05–1.12, 0.05 proud.
- Black-marble skirting 0–0.12.

Hatch (north wall):
- Hole { at:0.75, w:0.9, y0:0, y1:1.5 }, centre x 1.20.
- Recess box 0.9 × 1.5 × 0.3 at (1.2, 0.75, −0.25). Panel rough_pine_door, 0.86 × 1.46 × 0.05, at (1.2, 0.73, −0.06).
- Brass fish pull at (1.50, 0.80, −0.02), made procedurally from two lathes, to echo the Baths.
- LB.use1 label 'duck back through to the Baths'. Sound: E.sfx('../../web/assets/bulk-sounds/door/door-stone'), falling back to
  'foley/drawer_open'. Then E.go('../baths/index.html?from=bathhouse', 'The panel sticks. Try again in a moment.').
- LB.hatch = { obj, ix }.

Window (south wall):
- Arched hole { at:2.55, w:1.3, y0:1.2, y1:3.1, arch:true }, centre x 3.20.
- Glass: E.glass(1.3, 1.9, 3.2, 2.15, 7.42, Math.PI, { tint:0xc3d5d8 }). ry must be π.
- Leading: cast_iron mullion 0.04 × 1.9 at x 3.2; transoms at y 1.75 and 2.35; ten thin dark boxes at ±45° for a diamond lattice in the
  lower two lights.
- Marble sill 1.5 × 0.05 × 0.40 at y 1.20, centred z 7.12.
- Rain: E.rainField(1.8, 4.6, −1, 5, 8.0, 13.2, 600).
- E.windowDist = (x, z) => Math.hypot(x − 3.2, z − 7.2).

Floor:
- One T.Shape covering (0,0)–(6.4,7.2), with a rectangular hole equal to the coping's outer rectangle x 1.78–4.62, z 1.00–4.72. Drawn in
  (x, −z) (correction 15).
- ShapeGeometry(fs, 40).rotateX(−π/2), then E.worldUV(g, 1.6) (E.mesh does it). receiveShadow only.
- Black-marble border: a second shape, outer rectangle x 1.66–4.74, z 0.88–4.84 with the coping rectangle as its hole, at y 0.002.

The tub. The water opening is a "keyhole" polygon:

    (2.00,1.80) (2.80,1.80) (2.80,1.30) (3.60,1.30) (3.60,1.80) (4.40,1.80) (4.40,4.50) (2.00,4.50)

Coping, piers and north rim:
- White marble ExtrudeGeometry 0.04 deep, from y 0 to 0.04. Outer shape: rectangle x 1.78–4.62, z 1.00–4.72. Hole: the keyhole.
- This makes the west pier (x 1.78–2.80, z 1.00–1.80), where Wynn sits; the east pier (x 3.60–4.62, z 1.00–1.80), where Elenwë sits;
  the north rim behind the seat (x 2.80–3.60, z 1.00–1.30), 0.30 wide; the coping round the rest of the basin, 0.22 wide.
- Bullnose: a half-cylinder of r 0.03 along every inner edge at y 0.01. Turn the UV seam down.
- Brass rope moulding: thin torus segments or a 0.012 box strip, 0.02 inside the inner edge, at y 0.035.
- Under the coping and piers: solid marble slabs from −0.95 to 0 for both piers and the north rim block. Elsewhere, 0.10-thick mosaic
  walls outside every opening edge, from −0.95 to 0.

Levels inside the opening (top y). Water everywhere is at LB.waterY = −0.12.

| Part | Plan extent | Top y | Notes |
|---|---|---|---|
| Seat bay (the player's seat) | x 2.80–3.60, z 1.30–1.80 | −0.46 | Carved backrest on the bay's north wall: z 1.30–1.38, 12° rake, top 0.0 |
| North benches (attendants' feet) | x 2.00–2.80 and 3.60–4.40, z 1.80–2.25 | −0.46 | |
| Foot well in front of the seat | x 2.80–3.60, z 1.80–2.25 | −0.92 | |
| West step 1 | x 2.00–2.30, z 2.25–4.50 | −0.23 | |
| West step 2 | x 2.30–2.60 | −0.46 | |
| West step 3 | x 2.60–2.90 | −0.69 | |
| Deep floor | x 2.90–4.05, z 2.25–4.50 | −0.92 | Also the foot well |
| East soaking bench | x 4.05–4.40, z 2.25–4.50 | −0.46 | |

- Treads, the seat and the benches each get a marble top 0.04 thick with a 0.02 nosing toward the water.
- All risers, walls and floors are teal hex mosaic.
- Carved frieze band on every pit wall from y −0.10 to 0.00: a canvasTex (1024 × 64, repeat along the wall) with a gold-on-teal wave
  scroll and a thin black line above and below.
- Floor medallion: canvasTex disc, r 0.55, at (3.48, −0.915, 3.38). An eight-point star in teal, gold and cream, a thin black ring, and
  a small gold wren carrying a lantern at its centre.

Brass foot rail: tube r 0.022 at y −0.02, z 2.30, spanning x 2.82–3.58. Two brass posts r 0.02 from −0.92 to −0.02 at x 2.82 and 3.58.
Small lion-paw lathe feet.

Lion plinth:
- Marble block x 2.75–3.65, z 4.50–4.85, y 0–0.70. Its north face is flush with the basin's south wall.
- Rope moulding (torus segments) on the north face at y 0.58.
- Lion: web/assets/bulk-decor/decor-and-art/lion_head.glb via E.model('lion_head', cb, { dir:'../web/assets/bulk-decor/decor-and-art/' }).
  Scale so it is 0.40 tall. Head centre at (3.20, 0.36, 4.47), facing north (−z). Measure its Box3 and facing on load; rotate so the
  muzzle points to −z. If it fails, a procedural fallback: a brass fish spout.
- LB.lion = { mouth:(3.20, 0.28, 4.38), impact:(3.20, −0.12, 4.16) } (Vector3s).
- Taps: two brass wheel taps (lathe body, horizontal torus r 0.05 with 4 spokes) on the plinth top at (2.95, 0.70, 4.62) and
  (3.45, 0.70, 4.62). Enamel caps: red 0xa83a2a and blue 0x2a4a8a.

Lion valve (Elenwë turns it):
- A brass standpipe r 0.025 from the east pier top y 0.04 up to 0.30 at (4.24, 1.33).
- Horizontal handwheel: torus r 0.07, 4 spokes, centre (4.24, 0.34, 1.33).
- LB.valve = { pos: Vector3(4.24, 0.34, 1.33), turn(rad, dur) } rotates the wheel.
- A matching decorative valve on the west pier at (2.16, 0.34, 1.33). It never turns.

Two corner posts flanking the lion end: black marble 0.30 × 0.30 × 0.55, with a 0.04 white cap and plinth. SW post x 1.66–1.96,
z 4.54–4.84. SE post x 4.44–4.74, z 4.54–4.84. Each has a collider. There are no north posts; the walking routes need that space.

Colliders (LB.colliders, via LB.collideBox):
- plinth: (2.75, 4.50, 3.65, 4.85); postSW; postSE; rail: (2.80, 2.27, 3.60, 2.33).
- No other tub colliders: free wading is allowed.
- SCENE sets rail.on = false during scripted player walks and turns it back on afterwards. (The kit's resolve() runs every frame even
  without input, so any collider under a scripted path must be off.)

E.ground (SHELL sets E.ground = LB.ground):

```js
LB.ground = (x, z) => {
  if (x > 2.80 && x < 3.60 && z > 1.30 && z < 1.80) return -0.46;            // seat bay
  if (x > 2.00 && x < 4.40 && z > 1.80 && z < 4.50) {
    if (z < 2.25) return (x < 2.80 || x > 3.60) ? -0.46 : -0.92;            // benches, foot well
    if (x < 2.30) return -0.23; if (x < 2.60) return -0.46; if (x < 2.90) return -0.69;
    if (x > 4.05) return -0.46; return -0.92; }
  if (x > 1.78 && x < 4.62 && z > 1.00 && z < 4.72) return 0.04;            // coping, piers, north rim
  return 0; };
```

E.slow (SHELL): `E.slow = () => LB.sc.lock ? 0 : (LB.ground(P.x, P.z) < -0.3 ? 0.55 : 1)`. SCENE sets sc.lock = true while seated or
in a scripted walk (the skeleton keeps it on for the whole wash). PipeRitual swaps E.slow itself while it runs; that is fine.

Standing eye in the deep basin: 0.70, which is above the water (−0.12).

SHELL data exports:
- LB.tub = { open: [[2.00,1.80], …the keyhole…], outer: { x0:1.78, z0:1.00, x1:4.62, z1:4.72 }, floorY:-0.92, rimY:0.04,
  center:{ x:3.2, z:3.15 } }.
- LB.waterY = −0.12.
- LB.steps = [{ x0:2.00, x1:2.30, y:-0.23 }, { x0:2.30, x1:2.60, y:-0.46 }, { x0:2.60, x1:2.90, y:-0.69 }]. All run z 2.25–4.50.
- LB.rim = { east:{ x0:3.60, x1:4.62, z0:1.00, z1:1.80, y:0.04 }, west:{ x0:1.78, x1:2.80, z0:1.00, z1:1.80, y:0.04 },
  north:{ x0:2.80, x1:3.60, z0:1.00, z1:1.30, y:0.04 } }.
- LB.seat = { x:3.20, z:1.54, y:-0.46, yaw:Math.PI, eye:0.84 }. The eye ends up at world 0.38.
- LB.anchors, LB.spots, LB.slots and LB.paths: exactly the tables in 3.3 to 3.5 (already final in lb-shell.js).

### 3.2 Furniture and decor (FURNISH)

Vanity (west wall): walnut carcass x 0–0.62, z 2.20–4.80, height 0.86, with a 0.08 plinth. Three dark_wood door panels on the x 0.62
face, with brass knobs (spheres r 0.018). Marble top x 0–0.66, y 0.86–0.91. Splashback x 0–0.03, y 0.91–1.15, tiles099 azulejo, with a
black cap. Collider (0, 2.20, 0.66, 4.80).

Sinks (LB.sinks[0] north, [1] south):
- Hammered-copper vessel basins (lathe r 0.22, h 0.14, wall 0.012) at (0.36, 0.91, 2.85) and (0.36, 0.91, 4.15).
- A water disc in each, from y 0.93 (empty) to 0.99 (full).
- Brass gooseneck behind each: TubeGeometry on a CatmullRom curve (0.10, 0.91, z) → (0.10, 1.17, z) → spout (0.26, 1.10, z).
- Two cross-handle valves at (0.10, 1.00, z ± 0.10).
- Entry fields: { pos (bowl centre at the rim, y 0.98), spout, handle:Vector3(0.10, 1.00, z + 0.10), water (disc mesh), level 0..1, on,
  tap(on), hit (invisible box over the bowl) }.
- tap(on) turns the handle 90° over 0.4 s. It calls LB.pour(on, 'sink' + i) and LB.snd.tap(on ? 'open' : 'close'), and eases the level
  toward 1 while on.

Mirror:
- fancy_picture_frame_01.glb (props/polyhaven, default dir), scaled 3.6, so about 2.16 wide (along z) × 1.66 tall.
- Rotated to face +x, centred (0.035, 1.98, 3.50). Measure its axis on load; the bottom must sit at 1.15 and the top at 2.81.
- Hide its _canvas mesh and size the glass stack to the canvas's Box3. The stack is in section 8. Update `worldAt` to the measured
  canvas (the stub uses the frame's outer box: z 4.58 → 2.42, y 1.15 → 2.81).
- If the frame fails to load, build a procedural brass moulding fallback.

Sconces: brass back-plate, arm and candle_taper.glb ({ dir:'props/' }) at (0.12, 2.05, 2.15) and (0.12, 2.05, 4.85).

Vanity-top dressing: wooden_bowl_02 with an oat-soap cake at (0.40, 0.91, 3.50); brass_vase_03 and brass_vase_04 (scaled to 0.15 and
0.12 tall) at (0.18, 0.91, 3.30) and (0.20, 0.91, 3.70); a folded sage face cloth (rounded box) at (0.40, 0.91, 3.85).

Bath caddies (FURNISH builds them; FIGURES parks props in them): walnut with brass bands, on four small brass lion-foot spheres, top at
y 0.18. Elenwë's: x 4.16–4.32, z 1.40–1.80. Wynn's: x 2.08–2.24, z 1.40–1.80. Each has three sockets along z, at 1.50, 1.64 and 1.76.

Towel horse (procedural brass, 1.10 tall): two uprights at x 1.30, z 1.55 and 2.25; bars at y 0.60, 0.85 and 1.05. Collider
(1.20, 1.50, 1.40, 2.30). The towel props hang on it (FIGURES).

Settee for tea and the pipe: dark_wood frame, rose_damask upholstery. Seat x 2.70–3.70, z 5.55–6.28, top 0.44, legs 0.05. Raked back
from (z 5.55, y 0.44) to (z 5.35, y 0.85). Moss-velvet bolster, r 0.10, along x at (z 5.60, y 0.60). Collider (2.70, 5.35, 3.70, 6.30),
exported as LB.colliders.settee; SCENE turns it off while seated. Keep z 6.40–7.00 for x 2.70–3.70 completely empty: the ritual table
lands at x 2.77–3.63, z 6.45–6.97.

Poufs: velour_velvet, r 0.22, h 0.42, at (3.95, 6.50) for Elenwë and (2.45, 6.50) for Wynn. Colliders: circles r 0.22.

Side table: walnut, round, r 0.20, top 0.55, at (4.40, 6.10). Collider circle r 0.20. oil_lamp_vintage (assets/lighting) scaled to 0.40
on it at (4.48, 0.55, 6.00). Emissive only; it adds no light.

Stove (east wall): cast iron, x 5.75–6.35, z 2.70–3.30, h 0.75, with a glowing grate (emissive canvasTex). Copper flue from
(6.05, 0.75, 3.0) up to the vault. Collider (5.70, 2.60, 6.40, 3.40).

Other dressing: basket_wicker_2 with rolled towels at (5.90, 0, 4.30); fern_02 ({ dir:'../web/assets/plants-instruments/' }) at
(5.85, 0, 6.60), scale 0.7; planter_pot_clay with moss_01 at (0.60, 0, 6.60); bath mat wool_boucle, 0.7 × 1.0, at (1.50, 0.004, 3.30);
coat hook with a sage robe at (1.95, 1.70, 0.03).

Rim candles: one InstancedMesh of candle_pillar geometry plus flame sprites. No lights. On the coping at (1.86, 0.04, 4.62),
(4.54, 0.04, 4.62), (1.86, 0.04, 2.40) and (4.54, 0.04, 2.40). Also on the SW and SE post caps: three each, at y 0.59.

Discoveries (stable groups, correction 10):
- rubber_duck_toy ({ dir:'../web/assets/bulk-decor/leisure/' }) scaled to 0.08, on the SE post cap at (4.59, 0.59, 4.69).
  LB.duck = { obj } (in LB.groups.furnish, not under the ViewStream root).
- lambis_shell on the SW post cap at (1.81, 0.59, 4.69). LB.shell = { obj }.
- House Rules notice: canvasTex in a dark frame on the east wall at (6.37, 1.60, 5.20), facing west. LB.rules = { obj }. Text: "THE
  LANTERN BATH. 1. Hands and face first. 2. Down the steps slowly; the second one knows. 3. Bubbles are not optional. 4. Everyone stays
  decent. 5. Tea afterwards. Always." Under it, in faded copperplate: "6. Kindly leave Bartholomew alone. W." Read-note: "in Elenwë's
  hand, with a pencilled addition in very old copperplate".

### 3.3 Player anchors (LB.anchors; SCENE places the player)

| Anchor | x, z | Base yaw | Ground | P.eye | Eye world y |
|---|---|---|---|---|---|
| tub | 3.20, 1.54 | π | −0.46 | 0.84 | 0.38 |
| basin | 0.95, 2.85 | π/2 | 0 | 1.62 | 1.62 |
| towel | 1.55, 3.30 | π/2 | 0 | 1.62 | 1.62 |
| mirror | 0.95, 3.50 | π/2 | 0 | 1.62 | 1.62 |
| settee | 3.20, 5.95 | π | 0 | 1.24 **[integration]** | 1.24 (seat 0.44 + 0.80; at 1.00 the eye sat inside the towel wrap) |
| stand (after the pipe) | 2.35, 5.70 | π/2 | 0 | 1.62 | 1.62 |
| out (early exit or climb-out) | 1.55, 3.30 | π/2 | 0 | 1.62 | 1.62 |

- PIPE_SEAT = { x:3.20, z:5.95 } = anchors.settee.
- The ritual lands: tray at (3.20, 0.50, 6.71); lie view at (3.20, 0.86, 5.67), in front of the settee back; prep view at
  (3.20, 1.00, 6.21).
- Sightline: the tub eye (3.20, 0.38, 1.54) looking at the window sill (y 1.20, z 7.20) passes at y 0.81 over the plinth (top 0.70) and
  at y 0.92 over the settee back (top 0.85). The view is the lion centred low, the rain window above (confirmed in the skeleton).

### 3.4 Attendant spots (LB.spots)

For STAND the value is the root on the floor. For RIMSIT, SITPOUF and HOVERKNEEL, (x, z) is the HIP joint in plan and y is the support
surface; FIGURES computes the root height. Wynn's spots mirror Elenwë's where noted: x' = 6.40 − x, yaw' = −yaw.

LB.spots.elenwe:

| Spot | x | y (support) | z | Yaw | Pose |
|---|---|---|---|---|---|
| idle | 4.90 | 0 | 1.40 | 1.42 (faces the hatch side) | stand |
| rim | 3.92 | 0.04 | 1.62 | π−0.25 | rimsit |
| rimArms | 3.92 | 0.04 | 1.62 | π | rimsit |
| rimBack | 3.92 | 0.04 | 1.46 | π−0.35 | rimsit |
| rimStand (stand-up point on the pier) | 3.95 | 0.04 | 1.40 | π | stand |
| towel | 1.05 | 0 | 3.40 | −π/2 (faces east, toward you) | stand |
| mirror | 1.20 | 0 | 4.15 | π/2−0.25 | stand |
| pouf | 3.95 | 0.42 | 6.50 | π/2+0.35 | sitpouf |

LB.spots.second (Wynn, or any later second attendant):

| Spot | x | y | z | Yaw | Pose |
|---|---|---|---|---|---|
| idle | 1.15 | 0 | 3.95 | π/2 (reading the mirror) | stand (hover) |
| basin | 1.35 | 0 | 3.40 | 0.63 | stand (hover) |
| rim | 2.48 | 0.04 | 1.62 | −(π−0.25) | rimsit |
| rimArms | 2.48 | 0.04 | 1.62 | π | rimsit |
| rimBack | 2.56 **[integration]** | 0.04 | 1.46 | −(π−0.35) | rimsit (moved 8 cm in so her left arm reaches the shoulder without stretch) |
| feet | 3.05 **[integration]** | −0.12 (the water surface) | 2.70 **[integration]** | 0 (faces north, at your feet) | hoverkneel |
| towel | 1.45 | 0 | 2.80 | −2.94 | stand (hover) |
| mirror | 1.20 | 0 | 2.85 | π/2+0.25 | stand (hover) |
| pouf | 2.45 | 0.42 | 6.50 | −(π/2+0.35) | sitpouf |

Ghost hover for Wynn (FIGURES): Folk's update writes root.position.y = f.lift + bob, with f.lift 0.14 and a bob of ±0.035. FIGURES puts
f.root inside its own holder group and places and turns the holder. In stand: holder.y = support. In rimsit, sitpouf and hoverkneel:
holder.y = support + poseRootHeight − 0.09, so she floats about 5 cm above the seat, never 14. Never touch her materials, renderOrder or
depthWrite.

### 3.5 Free slots for helpers (LB.slots) and walking paths (LB.paths)

LB.slots, each { x, y, z, yaw }, each at least 0.6 m from every companion spot and every path segment below:

| Slot | x | y | z | Yaw | Note |
|---|---|---|---|---|---|
| besideElenwe | 4.95 | 0 | 2.15 | π/2 | |
| second | 5.20 | 0 | 4.40 | π/2+0.5 | |
| overTub | 3.70 | 1.10 | 3.40 | 0 | floating |
| vanity | 0.35 | 0.91 | 3.00 | −π/2 | on the vanity top |
| windowSill | 3.20 | 1.25 | 7.02 | 0 | |
| stoveTop | 6.05 | 0.78 | 3.00 | π/2 | |
| tray | 3.20 | 0.50 | 6.71 | π | reserved: where the pipe ritual puts its tray; not a standing place |

LB.paths: waypoints in (x, z). Figures walk them with the bedroom gait at 1.25 m/s. Wynn glides in straight lines at 0.9 m/s and ignores
them unless told.
- playerIn: (1.60,3.30) (2.15,3.25) (2.45,3.20) (2.75,3.10) (3.10,2.85) (3.20,2.10); then turn to yaw π and settle back to the seat
  (3.20,1.54).
- playerOut: (3.20,2.05) (3.10,2.85) (2.75,3.10) (2.45,3.20) (2.15,3.25) (1.55,3.30), ending at yaw π/2.
- toMirror: (0.95,3.50).
- toSettee: (1.30,4.95) (2.45,5.95); then onto the seat (3.20,5.95), yaw π.
- elenweIdleToRim: (4.60,1.05) (3.95,1.05) (3.95,1.40), then sit to rim.
- elenweRimToTowel **[corrected]**: (3.95,1.40)[0, stand-up] (3.95,1.10) (3.20,1.14) (2.40,1.15) (1.85,1.15) (1.62,1.90)[5, pick up
  'towel'] (1.62,2.55) (1.05,3.40).
- elenweTowelToMirror: (1.20,4.15).
- elenweMirrorToPouf: (1.40,5.10) (3.95,5.10) (3.95,6.10), then sit to pouf.
- elenwePoufToIdle **[named]**: (3.95,5.10) (4.90,5.10) (4.90,1.40). Otherwise to idle: the reverse of whichever path she is on.

### 3.6 Reach reference (for SCENE and FIGURES)

Elenwë's shoulders at the rim spot (hip 0.14 + torso 0.40): R (toward you) (3.755, 0.54, 1.58); L (4.085, 0.54, 1.66).
The player's body points (world): head centre (3.20, 0.40, 1.50), crown (3.20, 0.50, 1.50); shoulders (3.20 ± 0.19, 0.12, 1.52).
Wynn's numbers mirror these, with a shorter arm (measured max 0.429 at 98.5%) and shoulders about 0.565 high.

Tuning protocol, for whoever sees a clamp in LB.reachReport(), in this order:
1. Add tilt up to 0.35.
2. Add lean up to 0.6.
3. Move the target toward the attendant by up to 6 cm along the surface being touched.
4. Slide the hip spot toward the bay, by at most 8 cm.

Never accept a stretched arm. Record the final numbers in SCENE's step table and in the room README.

## 4. Module contracts

The scene graph belongs to these modules:
- SHELL: LB.groups.shell. Static geometry; casts and receives shadows; not streamed.
- FURNISH: LB.decor (small static props, ViewStream root, castShadow false); LB.groups.furnish (vanity, mirror stack, caddies, settee,
  poufs, stove, towel horse, sconce meshes, the duck); all E.lamp and E.flame lights.
- FIGURES: LB.groups.figures. Both figure holders and all LB.prop objects.
- BODY: LB.you, plus first-person hands parented to E.camera (no E.use1 on them, correction 5).
- WATER: LB.groups.water. Water surface, caustics, ripples, streams, droplets, foam, bubbles and steam. The hair-crown foam is parented
  to E.camera.
- SCENE: LB.groups.scene. Invisible hit boxes (including the step prompt, correction 5), and helpers' objects if they ask api.scene.

Probe-hidden objects (LB.probeHide): FIGURES the holders; BODY LB.you and the camera hands; WATER water, foam, bubbles, steam, ripples
and streams; FURNISH the mirror glass, fog and blur planes.

### 4.1 SHELL (lb-shell.js)

Builds: the floor, border, coping and piers, keyhole linings, frieze, medallion and treads; the rail, plinth, lion, taps, valves and
posts; the walls, dado, rails and vault with ribs; the window, leading, sill and rain; the hatch with its LB.use1.

Sets E.ground, E.slow and E.windowDist.

Exports: LB.tub, LB.waterY, LB.steps, LB.rim, LB.seat, LB.anchors, LB.spots, LB.slots, LB.paths (data, final in the stub);
LB.ground(x, z); LB.lion = { mouth, impact }; LB.valve = { pos, obj, turn(rad, dur) }; LB.colliders.{plinth, postSW, postSE, rail};
LB.hatch = { obj, ix }.

update: valve wheel easing only.

Acceptance:
1. The syntax check passes. With the other modules removed from index.html, the room loads with no errors.
2. Screenshot at `?go&nopolish=1&dpr=1&at=1.2,0.8,3.74,-0.25`: the vault and ribs, the keyhole tub, the three steps and the lion at the
   far end.
3. Screenshot at `at=3.2,1.54,3.14,-0.1` with P.eye 0.84: the lion centred low and the window visible above the plinth.
4. LB.ground: (3.2, 1.5) −0.46; (3.2, 2.0) −0.92; (2.5, 2.0) −0.46; (2.15, 3) −0.23; (2.45, 3) −0.46; (2.75, 3) −0.69; (3.5, 3.5) −0.92;
   (4.2, 3) −0.46; (3.9, 1.5) 0.04; (1.0, 1.0) 0. (All pass in the skeleton.)
5. Walking from (1.6, 3.3) east (a tween on P.x in the harness) moves P.y down in steps. E.slow returns 0.55 below −0.3.
6. The window pane shows rain droplets (ry π).
7. Shell draw calls at most 45 (renderer.info with the other groups hidden).
8. The hatch's ix exists with the right label, and its fn calls E.go with the right URL (stub E.go in the eval).

### 4.2 FURNISH (lb-furnish.js)

Builds: everything in 3.2; lights (section 6); mood tuning (LB.cfgParts.env and .moods registered at file load); the mirror stack
(section 8), the room probe and ViewStream; the Baths-side polish (section 11).

Exports:
- LB.mirror: glass (the glass mesh); hit (an invisible box over the glass); fog(base 0..1) sets the fog's resting density (default
  0.85 × mood.mirrorFog); wipe(u, v, r) clears a soft circle (u, v 0..1; u = 0 is the viewer's left, the south end; u = 1 the north end;
  v = 0 the bottom; r in UV units of the glass height); stroke(points, r, dur) clears along a path (flat array [u0,v0,u1,v1,…]);
  write(text, u, v, size) copperplate text cleared into the fog; reveal(k, dur) fades the painted blur layer to opacity k;
  worldAt(u, v, out) the world point on the glass; refog: +0.02 × steam per 0.5 s, back toward base.
- LB.sinks (3.2). LB.lights = { chandelier, pierW, pierE, sconceN, sconceS, stove, plinth, under } (kit lamp objects).
- LB.decor, LB.duck, LB.shell, LB.rules, LB.vs (the ViewStream instance).
- LB.colliders.settee, .vanity, .stove, .horse, .poufE, .poufW, .side.
- LB.probe(): recaptures the environment now.

update: mirror canvas redraw at 4 Hz, only while dirty; basin levels; first vs.tick only after E.loading() === 0, then vs.tick(dt) every
frame; probe scheduling.

onMood: sets glassSteam (0.5 lanterns, 0.2 morning), sets the mirror fog base, and schedules a probe recapture 2.5 s later.

Room probe: runs 1.0 s after E.loading() === 0 and after LB.figuresReady settles. Hide everything in LB.probeHide first.
CubeCamera(0.1, 30, new T.WebGLCubeRenderTarget(128, { encoding:T.sRGBEncoding })) at (3.2, 1.4, 3.0). Then update(renderer, scene);
PMREMGenerator.fromCubemap; scene.environment = result; unhide. Dispose the previous result on recapture.

ViewStream: traverse LB.decor first with `o.castShadow = false` for meshes, then ViewStream.attach(T, { camera, root: LB.decor }). Keep
async models out of LB.decor until loaded, or delay the first tick as above. Never toggle a zone's .visible yourself.

Acceptance:
1. The mirror screenshot from the mirror anchor (pitch 0.18): gilt frame, fogged glass with a faint warm reflection.
2. After eval LB.mirror.wipe(0.5, 0.55, 0.18) and reveal(1, 0): a clear oval showing soft room colour and the painted blobs. No figure
   geometry appears in the mirror.
3. Brass and marble show the probe's candles after load. scene.environment is not the kit's gradient after 3 s.
4. LB.sinks[0].tap(true) turns the handle and raises the water disc. With WATER present, a stream shows.
5. Point lights: exactly 8 PointLights; exactly 1 with castShadow.
6. vs.stats() reports zones. Panning the camera never hides an on-screen prop.
7. Furnish draw calls at most 50; triangles at most 90k (the lion is SHELL's).
8. The Baths note text no longer says cedar (section 11).

### 4.3 FIGURES (lb-figures.js)

Loading:
- Elenwë: `await Folk.load(T, 'elenwe', { height:1.83, bust:1.2 })`. Then hide every *_CLOTH mesh (her dress); add the ear cones; add
  the rest-space bikini shell (section 7.3). (The stub still wears the old room's cut-out two-piece, so she is never shown without a
  suit; replace it.)
- Second attendant by default: `LB.addAttendant({ id:'wynn', name:'Wynn', folk:'wynn', ghost:0.62, height:1.72 })`, run if
  window.BEDFOLK['wynn-body'] exists and !LB.flags.nowynn. Wynn loads ONLY through Folk.load with { height:1.72, ghost:0.62 }.
- Both are wrapped in a holder group each in LB.groups.figures. Call f.update(dt, t) every frame for the ghost float and opacity.

Exports:
- LB.FOLK[id] = { id, name, role:'elenwe'|'second', ghost:bool, f (the Folk object), holder, bone, s (scene scale), scrub, smileGoal,
  hit (invisible 0.5 × 1.7 × 0.5 box, child of the holder, for LB.use1), block (LB.collideCircle r 0.25, on only while idle; never for
  a ghost), spot, moving **[added]** }. FOLK holds at most elenwe plus one second. Helpers never go in FOLK.
- LB.figuresReady: Promise<{ elenwe:bool, second:string|null }>, resolving when both loads settle, success or failure.
- LB.role(r): the id for 'elenwe' or 'second', or null.
- LB.hands(who, L, R, lean = 0, scrub = 0, opts = {}):
  - L and R are world Vector3 targets for the palm centre, or null for the pose's own rest (on the thighs when sitting, at the sides
    when standing).
  - lean: radians of forward spine bend, 0..0.75.
  - scrub 0..1 oscillates the targets: ±0.04 m at 5 Hz for hands, ±0.10 m at 6 Hz for tool tips, along the figure's local x.
  - opts: tilt (radians of side bend toward the player, positive inward, 0..0.35); flatL, flatR (palm-flat branch); palmL, palmR
    (world direction the palm faces); curlL, curlR (0..1); gaze (Vector3 | 'player' | 'hands' | null).
  - The vectors are copied, so callers may reuse them.
  - If the hand holds a tool with a tip (brush, wand), the target is where the TIP goes. FIGURES works out the grip at
    tip + dir × tipLen toward that shoulder and aligns the fingers along the tool.
  - Pipe ritual calls (world points, lean, scrub) work unchanged.
- LB.hold(who, name | null, hand = 'R'): returns seconds until done.
  - 'R' and 'L' parent the prop to that hand bone at (∓0.055, −0.03, 0) × 1/s.
  - 'both' makes the prop the master, placed by LB.propTo; the hands follow its grip points.
  - If the prop is parked, FIGURES performs the pickup: the nearer hand reaches the park point (0.6 s) and the prop attaches.
  - If that is not the requested hand, a handoff follows: both hands meet 0.35 m in front of the chest, the prop reparents, 0.4 s.
  - Taking a new prop into a hand that holds another returns the old one to its park first.
  - hold(who, null) returns all her props to their parks (0.6 s each, the hand carries it) or to wherever propPark set.
  - The pipe ritual calls hold(id, null); that must be harmless.
- LB.prop[name] = { obj, park: { x, y, z, yaw } | 'hidden', holder: id | 'you' | null, hand, lip (Object3D at the pouring lip, for
  vessels), tip (Object3D at the tool tip), tipLen, grips: { R, L } (local points), curl }. Props held by 'you' are BODY's to position.
- LB.propPark(name, p); LB.propTilt(name, rad, dur = 0.6) (half the roll on LowerArm); LB.propTo(name, pos, yaw, dur).
- LB.pose(who, name, dur = 0.8). Names: 'stand', 'rimsit', 'kneel', 'tallkneel', 'sitpouf', 'hoverkneel'.
- LB.place(who, spot, opts): returns seconds until settled. spot is a key of LB.spots[role] or { x, y, z, yaw, pose }. opts: dur
  (blend); walk: true (the LB.paths route that fits, or straight), an array of waypoints, or false; snap: true places at once;
  pickup: { prop, hand, atWaypoint }. Ghosts glide in straight lines at 0.9 m/s in the stand-hover pose, legs trailing (thighs
  [0,−1,−.15], shins [0,−1,−.2]). Elenwë stands up (0.6 s), walks the bedroom gait at 1.25 m/s, then setState into the spot pose over
  0.8 s.
- LB.look(who, target | 'player' | 'hands' | null): a gaze override until cleared. Default gaze while busy: her hands or the prop 65% of
  the time, with a glance at the camera every 2.5–4 s. Always the camera while talking.
- LB.face(who, key, v): key 'smile', 'blush', 'surprise' or 'shut'; values are eased goals.
- LB.talk(who, seconds): the mouth moves for that long.
- LB.addAttendant(opts): Promise<FOLK entry | null>. opts = { id, name, body, head, folk, at, ghost, height, lines, build }. folk:
  '<name>' loads window.BEDFOLK[name+'-body'/'-head'] through Folk.load. body and head are raw base64 strings: FIGURES sets
  BEDFOLK[id+'-body'/'-head'], loads through Folk.load, and removes the keys on dispose. ghost is the opacity passed to Folk (0.62 for
  wynn); height defaults to 1.72. at: optional idle spot override. build(entry, LB) runs once after load. The figure takes the 'second'
  role; a previous second is removed from the scene and from FOLK, and disposed. lines go to LB.secondLines[id].
- LB.reachReport(): [{ who, side, dist, max, clamped }] from the last frame.

Per-frame order for each figure:
1. Copy the blended state quaternions. Never reset to the T-pose.
2. Lean, then tilt.
3. Reach: two-bone, with scratch vectors.
4. orientHand.
5. Finger curl and thumb.
6. Head and eyes: 0.7 of the gaze on the head, the rest on the eyes.
7. Breathing: UpperChest scale 1 + 0.012 sin(1.25t).
8. Hair and sleeve sway: amplitude 0.012.
9. Blink: every rr(2.4, 6) s, 0.17 s.
10. Mouth: MTH_A, O and I sines while talking; smile morphs; Elenwë's cheek blush at 0.35.

Hair: Elenwë's waist-length hair gets the bedroom layHair bake for rimsit, sitpouf and kneel. If the bake is unstable, use a fixed
backward-and-down bend per HairJoint chain for the sit states. No clipping through the pier.

Pose tables (bedroom format { Bone: [her left, up, her front] }):
- rimsit: hip joint at support + 0.10. J_Bip_C_Spine [0,1,.12], Chest [0,1,.08], UpperChest [0,1,.04]. L_UpperLeg [.06,−.08,1],
  R_UpperLeg [−.06,−.08,1]. Lower legs [0,−1,.08]. Feet [0,−.45,1]. Her feet hang just above the north bench at −0.46.
- sitpouf: the bedroom SIT, hip joint at support + 0.10 (pouf top 0.42).
- kneel: the bedroom KNEEL, hip at support + 0.22 × s/1.1075.
- tallkneel: thighs [±.06,−1,.05], shins [0,−.08,−1], feet [0,−.3,−1], hip at support + 0.50.
- hoverkneel: kneel, with the support at the water surface, plus the ghost hover rule from 3.4.

Props owned by FIGURES (LB.prop). Every park point is on a caddy socket, the towel horse or the side table.

| Prop | What it is | Park | Hold | Notes |
|---|---|---|---|---|
| ewer | jug_1.glb ({ dir:'../web/assets/textiles-wash/' }), scaled 0.24 tall | (4.24, 0.18, 1.50) | one-hand R by the handle, curl 0.9 / 1.0 / 0.6 | lip = spout child |
| soap | rounded box 0.08 × 0.03 × 0.055, cream canvasTex with flecks | (4.24, 0.19, 1.70) | | |
| sponge | noisy icosahedron r 0.045, honey 0xd9a85a | (4.24, 0.18, 1.64) | curl 0.4 | |
| brush | walnut lathe handle 0.70, bristle box head 0.12 × 0.04 × 0.06 | standing at (4.24, 0.18, 1.76), grip top y 0.55 | one-hand R | tipLen 0.68 |
| jug (Wynn's) | brass lathe 0.13 tall, procedural | (2.16, 0.18, 1.50) | | lip |
| sponge2 | as sponge, paler | (2.16, 0.18, 1.64) | | |
| wand | brass torus r 0.035 on a 0.18 stick, standing in a brass cup | (2.16, 0.18, 1.76) | | tipLen 0.20 |
| towel | sage, PlaneGeometry 1.1 × 0.9 with 10 × 8 segments, curly_teddy_natural | draped over the horse top bar at (1.30, 1.05, 1.80) | 'both' master, top-edge vertices follow the palms, sine sag below | |
| towel2 | rose, 0.8 × 0.6 | draped at (1.30, 1.05, 2.05) | 'both' | |
| teapot | assets/props/teapot.glb | side table (4.28, 0.55, 6.12) [integration] | | lip |
| cup | assets/props/teacup_saucer.glb | side table (4.38, 0.55, 6.27) [integration: the near edge, toward her pouf] | | |

Every prop stays opaque, including in Wynn's hands.

Acceptance:
1. Both figures load. Every Wynn mesh's renderOrder, transparent and depthWrite flags equal folk.js's values (the pre-pass clones at
   −1, colour 1/2).
2. Bikini screenshots (front, back, three-quarter) in both moods at the rim and standing: clean curved edges, the painted undergarment
   fully covered, opaque sage 0x5b8a72 with the under-band stripe.
3. With LB.place both 'rim' snap: hips sit on the piers with no visible clipping over 2 cm; feet hang above the bench; Wynn floats about
   5 cm above the stone.
4. For every hands() call in SCENE's step table: LB.reachReport() shows clamped false (Elenwë ≤ 0.473·(s/1.1075); Wynn ≤ her measured
   max, correction 20).
5. hold pickup and handoff: the prop's world distance to the grip is under 3 cm from attach until release. No floating props.
6. Gaze follows the camera when the player moves; a blink happens within 6 s; LB.talk(id, 2) moves the mouth.
7. ?nowynn=1: figuresReady resolves { elenwe:true, second:null }. Deleting window.BEDFOLK['elenwe-body'] before boot gives
   { elenwe:false }, with no errors.
8. addAttendant({ id:'hesketh', folk:'hesketh', height:1.70 }) (the hesketh glb.js files injected by eval; they are in
   web/shared/folk/) replaces Wynn. FOLK keys are then ['elenwe', 'hesketh'].
9. Code review: the per-frame path allocates nothing.

### 4.4 BODY (lb-body.js)

**[2026-11-29, Forest's request]** The body is no longer drawn in code. It is the CC0 VRoid sample HairSample Male (bare skin only,
`web/shared/folk/player-body.glb.js`, credits in `web/shared/folk/CREDITS.md`), posed each frame from the same pose tables: a two-bone
reach for each arm and leg (elbow and knee toward their targets), the hand turned to its direction and palm roll, fingers curled, the
sole along the ankle-to-toe line. First-person hands (LB.bodyHand) now bend the real arm toward the target instead of a camera-parented
forearm. The hips sit 0.06 m behind the eye and the neck is folded away (no head in the file). The torso wrap, collar and sleeves are
gone: a man's bare chest, with a linen wrap at the waist (band seated, skirt to the knees standing); the sage towel is worn round the
waist. joints now report where the model's joints really are. The geometry notes below describe the old code-drawn body.

Exports:
- LB.you: the existing T.Group (correction 12). Local frame: +x the player's left, +y up, +z ahead. Origin at the seat surface (tub and
  settee) or at the floor under the camera (standing). rotation.y = anchorYaw − π. BODY follows sc.seat and P each frame. Fields:
  joints (world-space Vector3s, updated every frame: head, chest, shoulderL/R, elbowL/R, wristL/R, handL/R, hipL/R, kneeL/R,
  ankleL/R, toeL/R); radius { arm:0.035, shin:0.045, foot:0.05 }; wet (0..1); pose (name).
- LB.bodyPose(name, dur = 0.6): joints ease toward the targets (smoothstep).
- LB.bodyHand(side, target | null, opts): a first-person hand for standing poses. The forearm is camera-parented from (±0.20, −0.35,
  −0.10) in camera space to the target world point. The target Vector3 is read every frame, so the caller can animate it without
  allocation. opts { curl, palm }.
- LB.youHold(name | null, side = 'both'): takes LB.prop[name].obj into the player's hand or hands (holder 'you'). null tweens it back to
  its park in 0.4 s.
- LB.towel(on, which = 'wrap' | 'drape'): wrap: a sage terry open cylinder r 0.22 (scale x 1.15, z 0.85), y 0.45–1.40 above the floor
  when standing; on the settee, wrapped over the lap. drape: a rose towel over the shoulders, r 0.25, y 1.30–1.45 standing.

Geometry (2–4 draw calls): one InstancedMesh of a unit open 12-sided tapered cylinder for every limb segment; one InstancedMesh of a unit
sphere for joints, toes and knuckles. Hands: palm ellipsoid 0.042 × 0.018 × 0.05; four 2-joint fingers r 0.0085; a thumb; curl. Skin:
MeshStandard 0xd9a98a, roughness 0.6, emissive 0x3a1a12 at 0.12.

Wrap: rough_linen 0xefe6d4. A lathe torso from local y 0.04 to 0.52, scaled (1.15, 1, 0.80). Rolled collar of two bulged tori. Cap
sleeves over the first 40% of each upper arm. Lap drape to the knees, with a hem torus. Sage sash torus at y 0.22. Shoulders, chest and
thighs are covered; only forearms, the lower upper-arms, shins and feet show. onBeforeCompile world-y varying: below LB.waterY the colour
×0.62 tinted teal, with a 1 cm darker waterline. Skin roughness ×0.6 below the waterline.

Joint targets (local; s = ±1 for left and right). Fixed torso: shoulders (s·0.19, 0.58, −0.02); hips (s·0.10, 0.08, 0.02); chest
(0, 0.42, 0); head (0, 0.86, −0.02).

| Pose | Elbow | Wrist | Knee | Ankle | Toe |
|---|---|---|---|---|---|
| tubRest | (s·.25, .34, .08) | (s·.16, .19, .30) | (s·.12, .06, .42) | (s·.13, −.37, .50) | (s·.14, −.43, .68) |
| tubArmL (R stays at rest) | L (.44, .54, .08) | L (.46, .54, .34); hand flat (.47, .53, .44), palm down: forearm on the east pier edge | rest | rest | rest |
| tubArmR | mirror of tubArmL in x | | | | |
| tubArms | both arms out | | | | |
| tubLean (torso pitched 0.25: shoulders to (s·.19, .56, .12); camera +0.10 ahead, −0.05 down, applied by SCENE) | | (s·.05, .12, .40), clasped on the knees | rest | rest | rest |
| tubFeet (hands grip the seat edge) | | (s·.26, .06, .08) | (s·.12, .22, .42) | (s·.13, .47, .78): heels on the rail | (s·.14, .58, .86): out of the water |
| tubKick | | | right leg only: knee (−.12, .30, .46) | (−.13, .62, .84) | 0.25 s |

- standing ('stand'): knees (s·.10, .48, .04); ankles (s·.11, .07, 0); toes (s·.12, .02, .18). Wrap hem visible when looking down. Arms
  hidden unless bodyHand.
- settee (origin at the seat top, y 0.44): knees (s·.11, .10, .40); ankles (s·.12, −.35, .44); toes (s·.13, −.40, .60). Wrists on the
  lap at (s·.10, .14, .28).
- setteeReach: left wrist to (.30, .36, .25). setteeCup: wrists (s·.07, .36, .30); the cup at (0, .40, .32).
- hidden: the inner group is invisible (used during scripted walks).
- Toes wiggle ±0.2 rad in tubFeet.

Acceptance:
1. Seated tub screenshot looking down (pitch −0.6): your knees under tinted water, hands on the thighs, the wrap from collar to knees,
   the cap sleeves.
2. The arm, lean and feet poses each match their screenshots, with no limb through the pier, the rail or the seat.
3. The towel anchor looking down: the towel's lower edge, shins and feet on the mat.
4. LB.you.joints update every frame; WATER can read them.
5. LB.you.visible = false (the pipe ritual's toggle) hides everything, including the camera hands.
6. renderer.info shows at most 4 calls for the body.

### 4.5 WATER (lb-water.js)

Exports:
- LB.pour(on, from, opts = {}): one stream per key. from: 'lion' (a TubeGeometry on a quadratic from LB.lion.mouth, control
  (3.20, 0.26, 4.24), to the impact; r 0.022 at rate 1; setDrawRange grows the stream from the mouth); 'sink0', 'sink1' (from
  LB.sinks[i].spout down to the bowl); an Object3D lip (a vessel, read each frame through a scratch vector: a parabola of 12 instanced
  stretched droplets and a unit cylinder strand down to opts.to, or to the first surface below (LB.waterY over the tub, else the
  floor); at the impact a ripple every 0.18 s, splash droplets, and foam pushed outward). A null/undefined from must be harmless. opts
  { rate 0..1 (default 1), to: y or Vector3 }. It also calls LB.snd.pour(key, on, level, pos).
- LB.lather(part, on, amount = 1). parts: 'hair' (camera-space crown, 8 to 14 instances at camera-local (0, 0.16, −0.22): a soft fringe
  at the top edge of view); 'armL', 'armR', 'handsYou', 'shoulderL', 'shoulderR' (on the linen sleeve top); 'shinL', 'shinR', 'footL',
  'footR'; 'all'; 'suds:<id>' (at most 16 instances on that attendant's hands and forearms). Anchors ride LB.you.joints, or the
  figures' hand and LowerArm bones. Blobs grow toward their goal and pop one by one when off.
- LB.blow(x, y, z, n, dir): emits n air bubbles from a world point. dir is a Vector3 or, by default, toward the camera with spread.
- LB.splash(x, z, size = 1): ring, droplets and sound. A size above 1.2 also throws three foam clumps.
- LB.steam(level): multiplies mood.steam (0..2).
- LB.water: y = −0.12; mesh; foamLevel 0..1 (read and write; decays at 0.01/s); popped (count, read); ripple(x, z, size = 0.5,
  strength = 0.25, y = LB.waterY); float(obj, x, z) (bobs on ripples and drifts slowly, pushed by wading); unfloat(obj);
  popNear(point, r) (pops the nearest bubble within r); bubbles, foam (the InstancedMeshes, for __bathhouse).

Surface: ShapeGeometry of the keyhole at y −0.12, renderOrder 3. MeshStandard 0x63a6a0, roughness 0.04, opacity 0.80, depthWrite false,
envMapIntensity 1.6. A procedural canvas normal map (baths/room.js:91-104 recipe), repeat [4, 3.5], scrolled.

Caustics: an additive canvasTex plane 1 cm above the deep floor and the benches, opacity 0.18, renderOrder 1, two diagonal scrolls.
Ripples: 24-instance InstancedMesh of RingGeometry(0.9, 1, 40), additive, renderOrder 4. Scale 0.05 → size and opacity strength → 0 over
1.4 s. Droplets: 40 instanced spheres r 0.008, ballistic, killed at the water, renderOrder 4.

Surface foam: 260 spheres scaled y 0.45, centred on the water plane, opaque; 0xf4f1ec, roughness 0.55, emissive 0x6a6f74 at 0.3. Seven
islands, kept 0.08 inside the opening. Never within 0.35 m (plan distance) of LB.you.joints.chest. Drift: 0.02·(sin(0.3t + 1.7z),
cos(0.27t + 1.3x)). Pushed off the spout at 0.08 m/s while it runs, and away from any palm within 0.12. Wobble ±6%. Life: each blob pops
(0.08 s shrink, one in four makes a ripple, one in six makes a sound while seated) and regrows with probability ∝ foamLevel.

Air bubbles: 90 instanced spheres with a fresnel thin-film ShaderMaterial, transparent, depthWrite false, renderOrder 6, fog false. Rise
0.05–0.15 m/s, with wobble and drag. They pop on life end (3–9 s), on touching the water (ripple), the walls or the ceiling, or within
0.05 m of Wynn's fingertip. A pop is a scale 1.2 → 0 over 0.08 s, four droplets, LB.snd.pop and popped++. Fallback if the shader fails:
transparent MeshStandard, opacity 0.22, envMapIntensity 2.5.

Steam: E.particles({ count:60, size:1.4, opacity:0.12, region:[2.0, 4.4, −0.10, 2.4, 1.3, 4.5], speed:0.07 }), pts.renderOrder 4,
amount = mood.steam × LB.steam level; 16 more over a running sink; 10 over a teacup in the player's hands. (E.particles adds its Points to
the scene directly; WATER removes and disposes them in its dispose.)

Hard rule, checked in code: no foam instance may be placed within 0.12 m of LB.you.joints.chest, the wrap collar, or any attendant's
Spine, Chest or UpperChest bone. Attendant suds live only on Hand and LowerArm.

Acceptance:
1. A 600-frame eval loop asserting the hard rule passes during the hair, arms, back and feet steps.
2. LB.pour(true, 'lion'): the stream, the impact patch and ripples show in a screenshot from the tub anchor.
3. LB.pour(true, LB.prop.ewer.lip) while held: the strand follows the lip.
4. popped increases over 30 s. Bubbles visibly wobble and pop. Pops are rate-limited.
5. Water FX total at most 10 draw calls.
6. Wynn hover-kneeling at her feet spot: the water does not vanish in front of her legs below the surface (section 9).
7. No per-frame allocation.

### 4.6 SOUND (lb-sound.js)

All voices are guarded by `const A = () => (E.amb && E.amb.started && E.amb.sfx) ? E.amb : null`. Custom synths are created only after
a user gesture, through E.amb.ctx, connecting to E.amb.kit.dry and .wet. Never a second AudioContext. Synths are muted while
#snd[aria-pressed="false"]. All nodes are tracked and disconnected in dispose.

LB.snd:
- pop(pitch = 1, level = 1, pos): a sine 900–1500 Hz falling to 300 Hz in 40 ms. At most 8 per second.
- scrub(level = 0.12, pos): a one-shot `scrape`.
- pour(key, on, level = 0.5, pos): a looped bandpassed noise (900–2600 Hz, slow LFO) per key; gain 0.02 at a trickle, 0.06 at full.
  'lion' and the sinks use it. Vessels also play E.sfx('../../web/assets/bulk-sounds/kettle/water-to-teapot', { volume:0.55 }), with
  'tea/tea_pour' as the fallback.
- splash(level = 0.3, pos, big): the `splash` voice.
- giggle(who): Elenwë: three triangle blips around 470 Hz, low-passed at 1.8 kHz. Wynn (or any ghost): a sine 760 → 620 Hz with 9 Hz
  tremolo plus breathy noise, heavy wet, and a chimes-soft tail at 0.25.
- sigh(who): bandpassed noise at 600 Hz, a 1.1 s swell. Wynn's goes wetter.
- chime(level = 0.05): the `chime` voice.
- tap(kind): 'open' or 'close' is `clink` plus a short noise; 'creak' is `creak`; 'clank' is `clank`.
- cloth(level = 0.5): E.sfx('foley/cloth_blanket_', { variants:2 }).
- voice(name, opts): a guarded E.amb.sfx. file(path, opts): a guarded E.sfx. ready(): bool.
- pos is a world Vector3 and is optional. Pan = clamp(dot(pos − camera, cameraRight) / 1.5, −1, 1).

SOUND's own update: surface E.amb.setSurface('puddle') while LB.ground(P) < −0.05, else 'marble'; auto-scrub (for each FOLK entry with
scrub > 0.3, a scrape every 0.35 s at 0.10, panned by figure position); foam fizz (a 3 kHz highpass noise grain at level
0.015 × LB.water.foamLevel while seated); Wynn's drift (`ghost` at 0.08 whenever she glides more than 1 m).

rooms.js: the bathhouse preset from main already exists. Tune it to: reverb 'stone', surface 'marble', beds air + water 0.05 + simmer
0.015, events drip, bubble and candlePop. Update the SOUNDSCAPE.md row to match.

Acceptance:
1. eval `E.amb && E.amb.constructor.name` shows no thrown "unknown room". No `new AudioContext` in web/bathhouse.
2. Every LB.snd function can be called headless with no errors.
3. Muting through #snd silences the synths: inspect the gain value in an eval.
4. Pops are capped at 8 per second: call pop() 50 times in one frame and count the voices.

### 4.7 SCENE (lb-scene.js and wynn-lines.js)

Owns: sc semantics, STEPS, next(), sit(), standUp(), basin(), say(), look(), the camera, ensure(), the line tables, every interactable
except the hatch, the helpers, window.__bathhouse, the secrets and the docs.

API (also on __bathhouse):
- say(id, line, small): shows `<b>Name:</b> line` through E.note; LB.talk(id, len/16) with bracketed cues skipped;
  LB.face(id, 'smile', 0.9) for 3.5 s, then 0.5 during the wash or 0.25 otherwise; cue sounds: `[giggl|[laugh|[soft laugh` →
  LB.snd.giggle(id); `[sigh` → LB.snd.sigh(id). Names come from FOLK[id].name, else LB.names[id], else nothing.
- look(yaw, pitch, dur = 1.2): tweens sc.yaw to sc.seat.yaw + yaw and sc.pitch, writing P.yaw and P.pitch. Positive yaw turns left,
  toward Elenwë.
- While seated in the tub: E.slow is 0 (sc.lock); free look is clamped to the target ± 0.6 yaw and ± 0.45 pitch; sc.lean adds camera
  offsets (+0.10 ahead, −0.05 down) written to E.camera directly in update; sc.wob adds a gentle sway (0.012 m). SCENE never writes
  E.camera, and never clamps P, while sc.pipeActive.
- ensure(stepIndex) **[corrected, correction 7]** runs before every step: places the player at the step's `from` anchor (snap with a
  0.3 s #fade if more than 0.5 m away); places each figure at the step's `eAt`/`sAt` spot (walk if within 2.5 m, or if she is
  off-screen and within 5 m; otherwise snap; skipped if already there, correction 8); sets the body pose; turns colliders on or off as
  needed; returns the seconds to wait. This makes `sc.step = k; next()` work for every k, from outside the wash too.

next(): returns if busy; otherwise runs the next STEPS entry (after ensure's wait), the pipe hook, or standUp. Helpers' onStep(i, step) are
called at each step start.

Pipe hook:

```js
PipeRitual.start({ E, FOLK, sc, hands, hold, say, look, V, prop, you: LB.you, seat: { x:3.20, z:5.95 },
                   done, slots: LB.slots, spots: LB.spots, STEPS, water: LB.water, tray: LB.slots.tray, LB })
```

Set sc.pipe = sc.busy = sc.pipeActive = true before the call; done clears busy and pipeActive. Fallback if PipeRitual is missing: the
old room's pipe beat, Elenwë's lines only, her pipe target at V(0.30, 0.95, 0.35). (Verified in the skeleton: the ritual starts with
comps elenwe + wynn, the camera goes to the prep view, and stop() leads to done().)

sit():
- If figuresReady has resolved with elenwe false: the quiet soak (empty-room fallback). The player walks in; LB.pour lion and foamLevel
  0.6; the note from section 5.10; the next prompt is "stand up".
- Otherwise: assign sc fields (on:true, step:−1, pipe:false, …); visits++ and store; helpers' onSit; the player walks LB.paths.playerIn
  (4.2 s; rail collider off; body hidden; splash at each riser; eye 1.62 → 0.84 during the final settle); LB.place('elenwe', 'rim',
  { walk:true }); LB.place(second, 'rim', { walk:true }) starts at +1.8 s, so Wynn never glides through you; sit lines (5.1); busy until
  4.4 s.

standUp(): early (tub steps 0–5): walk playerOut, eye back to 1.62; figures LB.hold(*, null), then LB.place(*, 'idle', { walk:true });
early lines; sc.on false; helpers' onStand. After the pipe: the player goes to anchors.stand with the eye back to 1.62; settee
collider back on; the 'washed' secret the first time, else the "again" note; helpers' onStand; the figures stay on their poufs.

basin(): the sink beat, section 5.0.

Interactables (LB.use1 on invisible MeshBasic boxes):
- 'step down into the bath' on the top step: a 0.9 × 0.3 × 1.0 box at (2.15, −0.1, 3.3), range 3, enabled while !sc.on && !sc.busy.
  The same label on the seat bay, range 3.2.
- 'wash your hands and face at the basin' on LB.sinks[0].hit, range 2.0, while !sc.on. 'turn the tap' on LB.sinks[1].hit, toggling it.
  (Wired at runtime, correction 9.)
- The step prompt **[corrected, corrections 5 and 6]**: a 1.4 × 0.6 box kept at camera-local (0, −0.15, −0.9), not parented to the
  camera. Label: STEPS[sc.step+1].label, else 'ask for your pipe', else 'stand up, clean and warm'; 'stand up' while looking up during
  tub steps 0 to 5; 'stand up' in the quiet soak. Enabled while sc.on && !sc.busy && !sc.pipeActive.
- 'wipe the mirror' on LB.mirror.hit, free use while !sc.on: a free wipe at the aim point (uv from the hit point).
- 'talk to Elenwë' and 'talk to Wynn' on FOLK hit boxes, while !sc.on: chat lines.
- 'put the duck in the water' on LB.duck.obj: LB.water.float(duck, 4.10, 4.20); Elenwë: "[soft laugh] That is the Headmaster's. We do
  not speak of it."; E.secret('duck', 'The duck floats. It has clearly done this before.', 'the Lantern Bath').
- 'hold the shell to your ear': E.sfx('castle/sea_surf_distant', { volume:0.5 }) and the note "The sea, or the plumbing. Both are older
  than you."
- 'read the House Rules': E.page with the rules text.

Helper hook:
- window.BathHelpers is drained after figuresReady settles. An entry with `attendant: {...}` is passed to LB.addAttendant, and its lines
  are registered. An entry with setup is a helper. Later pushes onto BathHelpers still work; __bathhouse.addHelper(h) works any time.
- Every setup(api) call and every update, onSit, onStep and onStand is wrapped in try/catch, logged once.
- api = { E, FOLK, sc, hands, hold, say, look, V, prop, seat: sc.seat, scene: LB.groups.scene, STEPS, slots: LB.slots, spots: LB.spots,
  LB }.
- say(h.id, line) shows h.name (registered in LB.names).

__bathhouse.addAttendant(opts) = LB.addAttendant(opts), then lines = opts.lines || window.BATH_SECOND_LINES[opts.id].

window.__bathhouse:

```js
{ sc, FOLK, next, sit, standUp, basin, STEPS, slots: LB.slots, spots: LB.spots, addHelper, addAttendant, ensure, say, look,
  bubbles /* getter */, foam /* getter */, vs /* getter */, LB }
```

Lines: Elenwë's tables live in lb-scene.js. The second attendant's lines come from (in order) LB.secondLines[id],
window.BATH_SECOND_LINES[id], or nothing (the step's line slot stays silent). Pick = arr[(LB.visits + k) % arr.length], where k is a
per-key counter. An optional solo variant is used when no second attendant is present.

Acceptance:
1. Plan: sit; next × 9 with idle and a screenshot after each; next (pipe), idle; next (stand). No errors, sc.busy toggles correctly, and
   every screenshot shows the framing in the step table.
2. `sc.step = k; next()` for k = −1..7, each from a fresh load: every step runs and places everyone.
3. The same run with ?nowynn=1: every step works solo, with the solo lines.
4. A fake helper via BathHelpers ({ id:'moth', name:'Moth', setup(api) { … } }) logs onSit, onStep × 9 and onStand. A second helper
   that throws in update breaks nothing. say('moth', 'hi') shows "Moth:".
5. addAttendant replaces Wynn (with FIGURES check 8). FOLK has two keys. The pipe ritual's second helper is the new one (the ritual
   rebuilds when the FOLK key set changes).
6. An automated check: every Elenwë line has 25 words or fewer, after stripping bracketed cues.
7. LB.dispose() leaves no running updates and no errors over 5 s.
8. The docs from section 11 are updated.

## 5. The wash: step table

Notation: t is seconds from the step's timeline start (after ensure's wait). V(x, y, z) is relative to sc.seat (x to your left, z ahead,
y world). E is Elenwë; S is the second attendant (Wynn). Every S part is skipped when no second attendant exists; the "Solo" notes say
what Elenwë does instead. Line slots: Elenwë's line at t 0.3 unless stated; the second attendant's line at the stated t, never before
3.2, so the single note slot stays readable. Every step starts with ensure(i) and helpers' onStep. Props held at the end of a step stay
in hand unless the table says otherwise; hold rules return them when the next step needs that hand.

Step `from` / `anchor` / `eAt` / `sAt` **[added]**:

| # | id | from | anchor | eAt | sAt |
|---|---|---|---|---|---|
| 0 | warm | tub | tub | rim | rim |
| 1 | hair | tub | tub | rim | rim |
| 2 | arms | tub | tub | rim | rim |
| 3 | back | tub | tub | rimArms | rimArms |
| 4 | feet | tub | tub | rimBack | rimBack |
| 5 | rinse | tub | tub | rim | feet |
| 6 | towel | tub | towel | rim | rim |
| 7 | mirror | towel | mirror | towel | towel |
| 8 | tea | mirror | settee | mirror | mirror |

### 5.0 Basin beat (not in STEPS; optional; from the sink hit box)

Duration 6.5 s, anchor basin.
- t0: the player tweens to the basin anchor (0.8 s); look(0, −0.75); bodyHand('R', sink0.handle) at t0.2; sink0.tap(true) at t0.5.
  S: LB.place(S, 'basin', { walk:true }).
- t1.8: both hands cup in the bowl: bodyHand L and R at LB.sinks[0].pos ± 0.05; LB.water.ripple(0.36, 2.85, 0.15, 0.3, 0.98).
- t2.8: hands rise to the camera (camera-local (±0.05, −0.06, −0.18)); the camera dips 0.05; #fade 0.2 for 0.3 s; LB.snd.splash(0.25);
  LB.mirror.fog(+0.1).
- t3.6: sink0.tap(false); bodyHand both null.
- S at t2.0: her inner hand dips a finger at sink0.pos plus (0, −0.02, 0.06); ripple rings.
- Sets sc.washedHands = true.

Lines: E (from wherever she stands): "Hands and face first, dear. The tub is for soaking, not for whatever you carried up the stairs." /
"Cup your hands. The left tap is warm; the right tap is a liar." / "[soft laugh] You splash like a duckling. Pat, do not scrub."
S at t3.4: "Is it warm? Do tell me. I can't feel it anymore, so I've rather taken up asking." / "I believe the entry reads: two copper
basins, polished weekly. Never once by me."

### 5.1 Getting in: sit()

Lines: E at t0.5: "Mind the steps, dear. One, two, three, and sit. The ledge is warm; I checked." / "Down you go, slowly. The marble is
honest but slippery." / "[soft laugh] Into the warm. I shall take the rim, as ever." S at t3.4: "I'll go the short way. [giggles]
Straight through, I'm afraid." / "The bath remembers you, I think. It's being very gentle." Note (small) at the end: "look down: those
are your own knees, and a wren in the tiles".

### Step 0: id 'warm', label "let the lion run the warm water"

Duration 6.5 s, anchor tub.
- Camera: look(0, 0.0) at the lion and the window; at t3.6 look(0.30, −0.05).
- You: bodyPose tubRest.
- E (spot 'rim'):
  - t0: hands(E, LB.valve.pos, null, 0.1, 0, { tilt:−0.15, curlL:0.6 }).
  - t0.4: LB.valve.turn(1.6, 1.4); LB.snd.tap('creak').
  - t1.0: LB.snd.tap('clank'), then LB.snd.voice('bubble', { big:true }) three times, 0.25 s apart.
  - t1.4: LB.pour(true, 'lion'); LB.steam(1.5); foamLevel → 0.7 over 3 s.
  - t1.8: hold(E, 'ewer', 'R'). A pickup from the caddy plus a handoff, about 1.2 s.
  - t3.1: hands(E, null, V(0.20, 0.44, 0.04), 0.2, 0, { tilt:0.25 }). The ewer is over your left shoulder.
  - t3.4: propTilt('ewer', 1.2); LB.pour(true, LB.prop.ewer.lip).
  - t5.4: propTilt('ewer', 0); LB.pour(false, lip).
  - t5.8: hold(E, null).
- S (spot 'rim'): t0.6: hands(S, V(−0.40, 0.30, 0.30), null, 0.1, 0, { tilt:0.15, palmL:up }). Her palm is over the rising steam; the
  steam passes through it. Gaze at the steam.

Lines: E (if sc.washedHands, this opener once instead: "You washed your hands first. [soft laugh] Somebody read the rules."): "Lean back,
dear. I am waking the lion. He grumbles first, then he pours." / "Warm water down your shoulders. Tell me if it is too hot, and I shall
pretend not to hear." / "Eyes on the window. Rain out there, warm in here. That is the whole arrangement." S at t3.8: "His name is
Bartholomew. The lion, I mean. I named him my first winter here, and nobody objected." / "[sighs] I can't tell if it's hot anymore.
[brightens] But you've gone pink, so I shall note 'satisfactory'." / "Steam! It's the only weather I can keep indoors. I believe the
entry reads: 'water, warm, to the shoulders.'"

### Step 1: id 'hair', label "let them soap your hair"

Duration 7 s.
- Camera: look(0.35, 0.18); sc.wob 0.6 from t1.5.
- You: tubRest.
- E (spot 'rim'):
  - t0: hold(E, 'soap', 'R') (about 1.2 s).
  - t1.3: hands(E, null, V(0.10, 0.50, −0.04), 0.15, 1, { tilt:0.30, palmR:down, curlR:0.35 }); LB.lather('hair', true);
    LB.lather('suds:elenwe', true, 0.5).
  - Air bubbles: LB.blow(V(0.05, 0.55, 0), 1) every 0.2 s from t1.5 to t6. Reuse a scratch vector.
  - Solo: at t3.5, hands(E, null, V(−0.02, 0.52, −0.06), 0.25, 1, { tilt:0.35 }) for the far side.
  - t6.2: hold(E, null).
- S (spot 'rim'): t1.0: hands(S, V(−0.10, 0.50, −0.02), null, 0.15, 0.8, { tilt:0.30, palmL:down }); t3.8: hands(S, V(−0.30, 0.62,
  0.30), null, 0.1) lifts a fingertip of foam; t4.2: LB.blow(fingertip world, 12) toward the camera; LB.snd.giggle(S).

Lines: E: "Rosemary soap. Hold still, or you will be wearing it as a hat." / "[soft laugh] Too late. It is a hat now. A tall one, very
distinguished." / "There is a quill behind your ear. There is always a quill. I shall put it with the others." S at t3.6: "May I take
this side? [giggles] Oh, look, that bubble has a little window in it." / "Two hundred years ago it was egg yolk and vinegar. You've no
idea how lucky you are." / "I believe the entry reads: 'hair washed, much splashing, nobody drowned.' Same as ever."

### Step 2: id 'arms', label "rest your arm along the rim"

Duration 7 s.
- Camera: look(0.90, −0.60), on your forearm and her hands; at t3.5 look(−0.90, −0.60) only if S exists.
- You: bodyPose tubArmL at t0; tubArms at t3.4 if S exists.
- E: t0: LB.place(E, 'rimArms', { dur:0.8 }); hold(E, 'sponge', 'R'). t1.3: hands(E, null, V(0.45, 0.10, 0.30), 0.5, 1,
  { palmR:down }); LB.lather('armL', true). t3.6: retarget to V(0.44, 0.10, 0.20) (mid-forearm). Solo: at t3.6, target
  V(0.47, 0.10, 0.40), the back of your hand, with LB.lather('handsYou', true). The L hand rests (null).
- S: t3.4: LB.place(S, 'rimArms', { dur:0.8 }); hold(S, 'sponge2', 'L'). t4.4: hands(S, V(−0.45, 0.10, 0.30), null, 0.5, 1,
  { palmL:down }); LB.lather('armR', true).

Lines: E: "Arm on the rim, dear. Ink, candle wax, and is that jam? Do not explain." / "Wrist to elbow and back. I learned on chandelier
chains. You complain far less." / "Scholar's wrists. All quill and no gardening. I approve, mostly." E solo, at t3.6: "One arm at a time.
I have only the two hands, and one of them is holding me up." S at t3.8: "And this one to me, please. My hands go a little through things
when I'm nervous." / "[giggles] The sponge squeaks. It sounds exactly like the archive door." / "Tell me if I press too hard. I simply
can't judge it anymore."

### Step 3: id 'back', label "lean forward: shoulders and back"

Duration 7 s.
- Camera: sc.lean = 1 (+0.10 ahead, −0.05 down); look(0, −0.42), over the water and foam to the lion. Nobody is framed.
- You: tubLean.
- E: t0: LB.place(E, 'rimBack', { dur:0.8 }); the sponge stays in R. t0.9: hands(E, null, V(0.16, 0.12, −0.10), 0.3, 0.7,
  { tilt:0.30 }); LB.lather('shoulderL', true) (on the linen sleeve). Solo: at t3.2, hands(E, null, V(0.30, 0.45, 0.25), 0.2), a
  scooped palm of foam; at t3.8, LB.blow(that point, 8) and a giggle. t6.4: sc.lean → 0; bodyPose tubRest.
- S: t0: LB.place(S, 'rimBack'). t0.9: hands(S, V(−0.16, 0.12, −0.10), null, 0.3, 0.7, { tilt:0.30 }); LB.lather('shoulderR', true).
  t3.6: hold(S, 'wand', 'R'). t4.4: hands(S, null, V(−0.55, 0.62, 0.30), 0.1). t4.8: LB.blow(LB.prop.wand.tip world, 14, dir toward
  V(0, 0.5, 1.1)); LB.snd.chime(0.04).

Lines: E: "Lean forward. Shoulders down. You carry half the castle up there, and none of it is yours tonight." / "Long strokes, the way
you would brush a horse. A very well-read horse." / "[soft laugh] You sighed. That is the noise I was waiting for." E solo, at t3.4:
"[soft laugh] A palmful of foam and one little puff. I learned that before this castle had a roof." S at t3.8: "Pardon me, I've drifted
into the rim a little. [giggles] Your shoulder is just here." / "I kneaded bread for the kitchens once. My hands remember, even if
they've misplaced the rest." / "[sighs] Nobody has needed my hands in ages. [brightens] There. That knot is filed away."

### Step 4: id 'feet', label "put your feet up on the rail (it tickles)"

Duration 7 s.
- Camera: look(0.05, −0.40), at your toes on the brass rail with the lion beyond.
- You: tubFeet; LB.lather('footL'), ('footR'), ('shinL'), ('shinR') true at t1.4.
- E: t0: LB.place(E, 'rim'); hold(E, 'brush', 'R') (a tool with a tip). t1.4: hands(E, null, V(0.13, 0.04, 0.80), 0.3, 1): the brush
  tip on your left sole and toes. t3.4 kick: bodyPose('tubKick', 0.25), then tubFeet at t3.8; LB.splash(V(−0.13, 0, 0.88).x, .z, 1.4);
  LB.blow(V(−0.13, 0.10, 0.85), 6); LB.snd.splash(0.4, …, true). Solo: at t4.2, retarget the brush to V(−0.13, 0.04, 0.80).
- S: t0.2: hold(S, 'jug', 'L'), then LB.place(S, 'feet', { walk:true }): she glides down over the water and hover-kneels on its surface,
  facing your feet. t3.0: hands(S, V(−0.13, 0.22, 0.86), null, 0.5); propTilt('jug', 1.1); LB.pour(true, LB.prop.jug.lip,
  { rate:0.4 }). t4.8: pour off; propTilt 0.

Lines: E: "Heels on the brass rail. Yes, it tickles. That is the brush, not me." / "Toes out of the bubbles. They look like ten little
hermits." / "Hold still, you wriggling eel. It tickles because it is working." E kick line, at t3.6: "[laughs] You splashed Bartholomew.
He will sulk about it all week." / "[laughs] You kicked. I shall take that as a review." S at t4.6: "Feet! I'd forgotten about feet. May I
count your toes? An archivist's habit." / "[giggles] A bubble sat on your big toe. That deserves its own entry." / "A little warm water
over them? I can't tell how warm. Wiggle if it's wrong."

### Step 5: id 'rinse', label "close your eyes for the rinse"

Duration 6.5 s.
- Camera: look(0, 0.30). At t2.1 the #fade overlay goes to 0.55 for 1.0 s (eyes shut). At t4.4 look(0, −0.15).
- You: tubRest.
- E: t0: hold(E, 'ewer', 'R') (the brush goes back automatically). t1.4: hands(E, null, V(0.12, 0.64, 0.02), 0.2, 0, { tilt:0.35 }):
  the ewer above your head. t2.0: propTilt('ewer', 1.5); LB.pour(true, lip). t2.2: LB.lather('all', false); LB.lather('suds:elenwe',
  false); LB.lather('suds:<S>', false); foamLevel → 0.35; three LB.snd.splash(0.25) calls, 0.4 s apart. t4.0: pour off, tilt 0.
  t5.6: hold(E, null).
- S: t0: LB.place(S, 'rim', { walk:true }) (glides back up). t2.6: hands(S, V(−0.18, 0.40, 0.04), null, 0.2); propTilt('jug', 1.2);
  pour from t3.0 to t4.6 (the jug over your right shoulder). t5.0: hands(S, V(−0.35, 0.70, 0.45), null); LB.water.popNear(that point,
  0.3): she catches a last bubble.

Lines: E: "Eyes shut. On three. I never reach three, so brace at two." / "There goes the foam. And the jam. And whatever that was." /
"Clean as a polished bell, dear." S at t3.6: "Goodbye, bubbles. [sighs] They never stay. [brightens] But there are always more." / "I'll
do this shoulder. Tell me when it's too much. I'll guess, and probably guess wrong." / "I believe the entry reads: 'rinsed thoroughly,
emerged pink.'"

### Step 6: id 'towel', label "climb out for a warm towel"

Duration 8 s, from tub, anchor towel.
- Camera: follows the walk direction, then at t5.8 look(0, 0.05) at Elenwë's face over the towel.
- You: t0: stand, the eye 0.84 → 1.62 over 0.9 s; walk LB.paths.playerOut (3.4 s); bodyPose hidden while walking. At each riser:
  LB.splash(x, z, 0.6) and LB.snd.splash(0.25). At arrival: bodyPose 'stand'; sc.seat becomes the towel anchor; four drips
  (LB.snd.voice('drip')). Wet footprint sprites are optional.
- E: t0: LB.place(E, 'towel', { walk: LB.paths.elenweRimToTowel, pickup: { prop:'towel', hand:'both', atWaypoint:5 } }). She opens the
  towel as she approaches: propTo('towel', V(0, 1.15, 0.30), openYaw, 0.6) (relative to the towel anchor). t6.2: propPark('towel',
  'hidden'); hold(E, null); LB.towel(true, 'wrap'); LB.snd.cloth(); hands(E, V(0.20, 1.40, 0.12), V(−0.20, 1.40, 0.12), 0.1, 0,
  { flatL:true, flatR:true }) for 1 s; then rest. Solo: at t7.0, LB.towel(true, 'drape').
- S: t0: LB.place(S, 'towel', { walk:[[1.62, 2.05]], pickup: { prop:'towel2', hand:'both', atWaypoint:0 } }). t6.6: propPark('towel2',
  'hidden'); hold(S, null); LB.towel(true, 'drape'); LB.snd.cloth(0.35).

Lines: E at t4.0: "Up the steps, the second one is slippery. Arms in. There: a very clean parcel." / "Warm off the rail. I checked it
with my elbow, the proper way." / "Do not drip on the good marble, dear. It sulks worse than the lion." E solo, at t7.0: "And a small one
for your shoulders. There. Very scholarly." S at t6.6: "I brought the rose one for your shoulders. Is it warm? Please say yes. I can't
tell." / "[giggles] You look like a letter folded for posting." / "They hung towels just there, long ago. My dear, it's lovely to see it
used again."

### Step 7: id 'mirror', label "wipe the steamed mirror"

Duration 7 s, from towel, anchor mirror.
- Camera: look(0, 0.18).
- You: t0: walk to the mirror anchor (1.0 s). t1.2: bodyHand('R', scratch target); SCENE moves the target through a figure-eight on the
  glass (LB.mirror.worldAt(u, v, scratch)) around u 0.5, v 0.55, radius 0.16, over 1.4 s, calling LB.mirror.wipe(u, v, 0.10) each frame
  and LB.snd.scrub(0.05) every 0.3 s. t1.4: LB.mirror.reveal(1, 1.5). t2.8: bodyHand null.
- E: t0: LB.place(E, 'mirror', { walk:true }). Rest, gaze at the mirror, smile 0.8.
- S: t0: LB.place(S, 'mirror'). t2.5: hands(S, null, R toward a point 0.4 m in front of her, at height 2.2, in the mirror's direction):
  she traces a heart in the air; at the same time LB.mirror.stroke(HEART, 0.03, 1.6), with HEART centred at u 0.84, v 0.28. The fog
  clears along it without her touching the glass.
- Solo: at FURNISH init, LB.mirror.write(word, 0.80, 0.25, 0.06) has already been written in the fog, chosen by LB.visits % 6 from:
  "hello again", "mind the second step", "tea?", "the lion bites", "W.", "bubbles: " + popped.
- Mirror content: the towel blob for you and the tall pale-haired blur for Elenwë at u about 0.30. Never a blob for Wynn.

Lines: E: "Go on, wipe a window in it. Everyone does. The mirror expects it." / "There you are. Pink, damp, and much improved." / "[soft
laugh] A tall blur with tea on her mind. That is me. The towel is you." S at t3.6: "I never show up in these. I find it restful,
honestly." / "[giggles] I always drew a little heart in the corner. Nobody ever caught me." / "[sighs] Two hundred years, and it still
fogs at the edges first. [brightens] Some things keep."

### Step 8: id 'tea', label "settle on the settee for tea"

Duration 9.5 s, from mirror, anchor settee.
- Camera: look(0.10, −0.45) from t3.6, at your hands and the cup, with the window ahead.
- You: t0: walk LB.paths.toSettee (2.4 s) with the settee collider off; onto the seat (1.0 s); the eye 1.62 → 1.24 [integration]; bodyPose 'settee'
  with the towel wrap. t8.0: bodyPose 'setteeReach'. t8.6: LB.youHold('cup', 'both'); bodyPose 'setteeCup'; LB.snd.file('tea/cup_clink_',
  { variants:2, volume:0.5 }); cup steam on.
- E: t0: LB.place(E, 'pouf', { walk: LB.paths.elenweMirrorToPouf }) (about 5 s). t5.2: hold(E, 'teapot', 'R'). t5.9: hands(E, null,
  side-table cup point + (0, 0.16, 0)); propTilt('teapot', 0.9); LB.pour(true, LB.prop.teapot.lip, { rate:0.3, to: cup world point });
  LB.snd.file('tea/tea_pour', { volume:0.4 }). t7.0: pour off; hold(E, 'cup', 'R') (the teapot returns automatically). t8.0: hands(E,
  null, V(0.30, 0.80, 0.25), 0.5): she holds the cup out. t8.6: the cup transfers to you (youHold); hands rest.
- S: t0: LB.place(S, 'pouf', { walk:true }) (a straight glide). From t6: hands on her knees; gaze at the teapot steam, then at you.

Lines: E at t5.4: "Feet up. Barley tea and honey. Drink it while it is too hot; that is the rule." / "You sat, you soaked, you only
kicked me once. Very well done." / "Listen: rain, the lion dripping, the stove ticking. Best sound in the castle." S at t8.8: "I'll watch
you drink it. Watching tea is nearly as good as tea, I've found." / "[sighs] I had a cup with a chip just there. [brightens] I believe
it's still in the archive." / "Steam off the tea, steam off you. The whole room is breathing out."

### 5.9 Pipe, and the end of the wash

Pipe: label "ask for your pipe". Before the call: LB.youHold(null) (the cup returns to the side table). Then PipeRitual.start, as in 4.7.
Elenwë and Wynn are already on the ritual's sides.

Fallback when PipeRitual is missing: the old room's beat and lines: "Your pipe, dear. Moonmint and starflower, the blend that smokes in
little lilac rings. Mind the towel." / "[coughs] ...Every time. [laughs] Do not look at me like that. Take it back, it is yours." No
Juniper line.

Finish: label "stand up, clean and warm" calls standUp(). First time: E.secret('washed', 'Scrubbed, rinsed, towelled and full of tea. You
have never been this clean.', 'the Lantern Bath, and ' + popped + ' bubbles popped'). Later visits: the note "Clean again. Wynn says the
bubble count stands at N." If there is no Wynn, "Elenwë says…". E line: "Clean, warm, and full of tea. My work in this world is nearly
done."

### 5.10 Other lines

Early exit: E: "Out already? [soft laugh] The water will keep. So shall I." S: "Oh. [sighs] Well. The bubbles will wait for you. They're
patient, for bubbles."

Chat, while not washing: E: "The lanterns have been lit an hour. I was beginning to think you preferred being dusty." / "Yes, a bathing
costume. Sensible, green, and older than the plumbing." / "I found this room because the wall hiccupped. I have never told the
Headmaster. Neither will you." S (key 'chat'): "Good evening. I was reading the mirror. It has nothing to say about me, which is
restful." / "[sighs] I catalogued this room once. Then someone lost the page. [brightens] I'm so glad it's found." / "I believe the entry
reads: 'one lion, two basins, no ghosts.' I've amended it in pencil."

Empty-room note: "You sink onto the warm ledge. The lion is pouring, but whoever lit the lanterns has stepped out." Small: "the figures
did not load".

wynn-lines.js (done in the skeleton): window.BATH_SECOND_LINES = window.BATH_SECOND_LINES || {}; BATH_SECOND_LINES.wynn = { … }. Keys:
basin, sit, warm, hair, arms, back, feet, rinse, towel, mirror, tea, early, chat, finish. finish: "[sighs] Clean and cosy. I believe the
entry reads: 'a very good evening.'"

## 6. Lights (FURNISH)

Exactly 8 point lights.

| # | Light | Position | Settings |
|---|---|---|---|
| 1 | Chandelier: lantern_chandelier_01.glb ({ dir:'../web/assets/bulk-decor/lighting/' }), normalised to 0.8 m, on a chain to the vault | (3.20, 2.55, 3.10) | E.lamp color 0xffb36b, i 1.4, dist 7.5, shadow true, group 'night', flicker 0.06, glow 0.6. Fallback: a procedural brass ring of 6 candles. Measure fps; drop the shadow if it costs more than 15%. |
| 2 | Hanging brass lantern over the west pier (procedural cage or brass_diya_lantern ×1.6 on a chain) | (2.20, 2.20, 1.25) | i 0.8, dist 4.5, group 'niche' |
| 3 | The same over the east pier | (4.20, 2.20, 1.25) | i 0.8, dist 4.5, group 'niche' |
| 4 | Sconce N | (0.15, 2.12, 2.15) | E.flame |
| 5 | Sconce S | (0.15, 2.12, 4.85) | E.flame |
| 6 | Stove | (5.85, 0.35, 3.00) | 0xff7a3a, i 0.6, dist 3, flicker 0.25, glow 0 |
| 7 | Plinth lanterns: brass_diya_lantern ({ dir:'lighting/' }) at (2.85, 0.70, 4.75) and (3.55, 0.70, 4.75), pooled into one light | (3.20, 0.90, 4.80) | 0xffa860, i 0.6, dist 3.5 |
| 8 | Underwater | (3.25, −0.55, 3.20) | 0x7fd0c8, i 0.35, dist 2.6, glow 0, flicker 0 |

Lamp glow sprites within 1.5 m of the water: spr.renderOrder 4.

Moods (LB.cfgParts.moods): keep the old room's 'lanterns' and 'morning' values. Add steam (1 / 0.6) and mirrorFog (0.85 / 0.7). lamps
{ night, niche }: 1 / 0.35 and 1 / 0.3.

env fallback (until the probe replaces it): top '#4e4236', mid '#b08758', bot '#241a12'. Spots: four warm '#ffd9a0', a cream band at the
mirror's azimuth, and a cool '#cfe0ff' window spot.

## 7. Materials and prop paths

BT = '../../web/assets/bulk-textures/' (E.mat resolves it under assets/textures/, which lands in web/assets/bulk-textures; checked).

### 7.1 Surfaces

| Use | Call |
|---|---|
| Deck floor | E.mat('monastery_stone_floor', { size:1.6, ao:true, rough:0.9, env:0.5, tint:[1.05, 1.0, 0.94] }) |
| White marble: coping, piers, treads, seat, plinth, vanity top, sill, post caps, settee feet | E.mat(BT+'stone/acg-marble-marble001', { size:1.1, rough:0.55, env:1.0, tint:[1.0, 0.97, 0.92] }). Wet treads: a .clone() with roughness ×0.6. |
| Black marble: border, chair rail, skirting, posts, splashback cap | E.mat(BT+'stone/acg-marble-marble002', { size:0.9, rough:0.6, env:0.9 }) |
| Mosaic: linings, risers, tub floor | E.mat(BT+'roof-tiles/acg-tiles-3-tiles070', { size:0.35, ao:true, rough:0.5, env:1.1 }). SHELL checks the albedo is the teal hex. Fallback volcanic_rock_tiles. |
| Splashback | E.mat(BT+'roof-tiles/acg-tiles-4-tiles099', { size:0.45, ao:true, rough:0.35 }) |
| Walls and vault | E.mat('limewash_plaster', { size:2.0, ao:true, tint:[1.02, 0.96, 0.88] }), a DoubleSide variant for the vault |
| Dado | E.mat('castle_wall_varriation', { size:1.6, ao:true, tint:[0.9, 0.88, 0.85] }) |
| Ribs | E.mat('stone_wall', { size:1.2, ao:true }) |
| Vanity | 'walnut_veneer' { size:0.8, ao:true }; panels 'dark_wood' { size:0.6, ao:true } |
| Settee frame, caddies | 'dark_wood' and 'walnut_veneer'; brass bands |
| Brass | E.mat('brass_aged', { metal:1, env:1.3, size:0.3 }); bright knobs E.mat(BT+'metal/acg-metal-2-metal034', { metal:1, env:1.4 }) |
| Copper (basins, flue) | E.mat('copper_hammered', { metal:1, env:1.3, size:0.4 }) |
| Iron (stove, leading) | E.mat('cast_iron', { metal:0.6, env:0.8 }) |
| Settee upholstery | 'rose_damask' { size:0.5, ao:true }; bolster 'moss_velvet' { size:0.5, ao:true } |
| Poufs | 'velour_velvet' { ao:true, tint:[1.0, 0.75, 0.72] } |
| Towels | 'curly_teddy_natural' { size:0.25, ao:true, tint:[0.75, 0.85, 0.74] } (sage) and { tint:[0.95, 0.8, 0.76] } (rose) |
| Player wrap | 'rough_linen' { size:0.5, ao:true, c:0xefe6d4 } |
| Hatch | 'rough_pine_door' { ao:true, tint:[0.7, 0.62, 0.55] } |
| Bath mat | 'wool_boucle' { ao:true } |

Retired from this room: japanese_cedar_planks, flagstone_floor, volcanic_rock_tiles (except as the mosaic fallback), paper lanterns.
Never pass ao:true for a set without ao.jpg (brass_aged, copper_hammered and the marbles have none).

### 7.2 Models

E.model dirs are relative to assets/.

| Model | dir |
|---|---|
| fancy_picture_frame_01, lambis_shell, planter_pot_clay | props/polyhaven/ (the default) |
| candle_pillar, candle_taper, teapot, teacup_saucer | props/ |
| brass_diya_lantern, oil_lamp_vintage | lighting/ |
| lion_head, brass_vase_03, brass_vase_04 | ../web/assets/bulk-decor/decor-and-art/ |
| lantern_chandelier_01 | ../web/assets/bulk-decor/lighting/ |
| rubber_duck_toy | ../web/assets/bulk-decor/leisure/ |
| jug_1, basket_wicker_2 | ../web/assets/textiles-wash/ |
| wooden_bowl_02 | ../web/assets/tavern-kitchen/ |
| fern_02, moss_01 | ../web/assets/plants-instruments/ |

Each model loads once; clone() for copies. Every model has a procedural fallback. Measure the Box3 on load, then rotate and scale to the
numbers in section 3. Read positions with getX/getY/getZ (the attributes are interleaved).

### 7.3 Elenwë's bikini (FIGURES)

- The scout's verified recipe verbatim: a SkinnedMesh shell on the body geometry with skinning:true and alphaToCoverage; vRest =
  position; push along `normal` by 0.004; the newline after the injected GLSL; castShadow false.
- The suitD() mask from the figure notes. A second darker stripe where p.y − 1.112 is below 0.03, for the wide under-band.
- Colour 0x5b8a72, roughness 0.85. Check it in both moods. Opaque and fully visible, no cut-outs.

## 8. The mirror stack (FURNISH)

All planes face +x, sized to the frame's canvas Box3. From the wall outward:

1. Glass at x 0.040: MeshStandard 0xdfe6e8, metalness 1, roughness 0.07, envMapIntensity 1.0. It reflects scene.environment, the room
   probe: a soft panorama of candles and brass.
2. Blur layer at x 0.043: a 512 × 384 canvasTex, drawn once with ctx.filter 'blur(18px)' (fallback when unsupported: radial gradients).
   Content: a sage towel blob centred u 0.50, v 0.30–0.70; a tall blur with pale hair and sage at u 0.30, v 0.25–0.85; warm candle blobs
   at the sconces' mirrored positions. Opacity 0 until LB.mirror.reveal.
3. Fog layer at x 0.046: a 512 × 384 RGBA canvas on MeshStandard, transparent, roughness 1, renderOrder 6. Fill rgba(235, 232, 225,
   base), with noise, a few clear drip streaks and dots. wipe, stroke and write use destination-out with soft edges, down to a floor of
   alpha 0.30; never fully clear. Re-fog: every 0.5 s add rgba(235, 232, 225, 0.02 × steam). Redraw at 4 Hz, only while dirty.

No figure, and no player face, is ever rendered in the mirror.

## 9. Render order and Wynn

On main, Wynn's ghostify adds depth-only clones that are opaque, colorWrite false and renderOrder −1. They render in the opaque pass,
before every transparent object. Her colour parts are transparent at renderOrder 1 (cut-outs 2).

- Any transparent object behind her silhouette fails the depth test. That is correct for her; it cannot be changed, and must not be.
- Water at renderOrder 3 draws after her colour pass, so her parts below the surface are tinted by the water.
- The only cosmetic loss is the water tint missing through her translucent body when she is in front of open water. The choreography
  keeps her on the rim, on her pouf or kneeling on the surface, so this is small. Do not "fix" it by touching her materials.

| Object | renderOrder |
|---|---|
| caustics | 1 |
| water surface | 3 |
| ripples, streams, droplets, steam, lamp glows near water | 4 |
| kit rain | 5 |
| air bubbles | 6 |
| kit glass and mirror fog | 6 |
| kit shafts | 7 |

Foam, the body and Elenwë are opaque.

## 10. Budget

- At most 8 point lights; 1 point-light shadow plus the sun.
- At most 140 draw calls and about 230k triangles, including both figures. (The skeleton's placeholders already draw 146 calls and 89k
  triangles at the hatch view, mostly unmerged shell slabs: SHELL must merge.)
- The lion (47k triangles) is the only heavy model.
- Pooled or instanced foam, bubbles, ripples, droplets, candles and limbs.
- Measure in the harness at the tub anchor and the mirror anchor with renderer.info, and report the numbers.

## 11. Shared files and docs

- web/baths/room.js (FURNISH only): change the entry note to "You duck under the lintel. Marble, steam, a lion's trickle, and two voices
  that stop and then start again, delighted."; keep the fish panel, both presses and the URL; optional polish: a brighter brass fish and
  a steam puff when the panel drops.
- web/shared/rooms.js and SOUNDSCAPE.md (SOUND only): tune the existing bathhouse entry and its row.
- web/bathhouse/README.md (SCENE): the room plan; the module split and the LB contract (point at this file); the step table; "Hook for
  extra attendants" (BathHelpers, addHelper, api, slots, say, and addAttendant with its fields, with Mother Hesketh as the example); the
  test flags (?nowynn=1, ?noelenwe=1); known weak points.
- web/README.md and web/wing-kit/README.md (SCENE): a short entry on the Lantern Bath as the first wing room using E.model, bulk-texture
  paths through E.mat, and the room probe.
- docs/design_bible.md section 20 row 38 (SCENE): describe the new sunken marble bath, Elenwë's full-coverage sage bikini, Wynn as the
  second attendant and the steam-fogged mirror; keep every limit already in the row; remove Juniper from the row. Do not edit prompt.md
  decisions or any CSV.
- Remove from web/bathhouse every Juniper reference: the figure, the script tags, CHAT, lines, notes and README (done in the skeleton's
  code; the README was rewritten as a short interim note).

## 12. Known risks (check first, cheapest first)

1. Model facing and size (frame, lion, chandelier, jug_1, duck): measure Box3 on load; every model has a fallback.
2. Reach: the numbers in section 3.6 are hand-computed. Follow the tuning protocol and report final targets (correction 20 lists the
   stub's clamps).
3. Elenwë's hair in rimsit and sitpouf (layHair).
4. The instanced ShaderMaterial in r128 (instanceMatrix) has a fallback.
5. Probe timing against the kit's mood env rescale: recapture after moods.
6. Pipe ritual geometry: confirm the table lands clear of the settee; confirm the lie view is in front of the settee back; confirm the
   companions on the poufs reach the grinder and matchbox without visible stretch (it clamps at 98.5%).
7. Sound cannot be heard headless; verify by eval only.
8. **[added]** Anything that calls `camera.clone()` (ViewStream, the pipe ritual) deep-copies camera children's userData: never hang an
   interactable on the camera (correction 5).
