# Plan: one unified game shell

Status: proposal for the creator's review. No code changed. Written 2026-11-28.

## Why this exists

Today Wrenhaven is about 27 separate web pages, one per room, joined by links (`location.href = '../<room>/index.html?from=<room>'`). Every door is a full page load. The player feels a set of demos, not one game. The goal is one entry point, one continuous world, and rooms that come and go inside it.

This plan does not touch the Unreal question in `prompt.md` (still open). It is a plan for the web build only, and the room contract below would map onto an Unreal level-streaming design just as well.

## How it is built today

Findings from reading `web/`:

- **One page per room**, each with its own `WebGLRenderer`, canvas, `requestAnimationFrame` loop, input handlers and HUD. 27 files use `requestAnimationFrame`.
- **Two three.js flavours.** 23 rooms use r128 as a global script (`THREE.*`, plain `<script>` tags). The halls (`entrance-hall`, `dining-hall`, via `halls/boot.js`) and `towers/` use r170 ES modules with an import map. They cannot share one scene or one `THREE` today.
- **Room sizes vary a lot.** The bedroom (`playable.html`, 3,666 lines) and the library (1,511) are large single files. Most others are small `index.html` plus `room.js` (100 to 450 lines) built on a family kit: `wing-kit`, `courtyards/court-kit`, `tower/kit`, `towers/kit`, `halls/common`, `underground/core`, `shared/cozy-*`.
- **Shared code is already decent**, and is where the shell should start:
  - `shared/rooms.js`: one soundscape preset per room (weather, reverb, footstep surface, beds, events). This is effectively a room manifest already.
  - `shared/ambience.js`, `soundscape.js`, `sfx-synth.js`, `music.js`: weather and room-tone audio.
  - `shared/arrive.js`: runs first in every room; reads `?from=` and `localStorage["wrenhaven.world"]`, then rewrites the URL with query params that carry weather and time of day. This is the current "shared state" and it works by redirecting the page.
  - `shared/polish.js` and `shared/castle.js`: the overlay layer on every room (Map pill, captions, Journal, save code, residents, companions). Their state is in `localStorage`.
  - `shared/folk/`, `shared/companions/` (Elenwë, Juniper, Wynn, Hesketh models and data), `shared/pipe-ritual.js`, `shared/view-stream.js` (view culling), `shared/render-kit.js`, `shared/prop-kit*.js`.
  - `hub/` (title screen, map of rooms, `settings.js`) is the closest thing to a front door. `hub/data.js` already lists every room.
- **Movement between rooms** is by link only. Examples: bedroom trapdoor to `tower/coats.html`, wardrobe ladder to `attic/`, blue door to `library-balcony/`, then stairs to `library/`. Later wings (halls, courts, herbology, baths, greenhouse, bathhouse, potion lab) hang off the hub map. Arrival position is passed as `?from=` and, for a few rooms, `?at=x,z,yaw,0` (`arrive.js`).
- **State sharing** is a handful of `localStorage` keys, per-room settings, and query strings. There is no single player, clock or weather object, and no single audio context.
- A page-test harness (`tests/run-page-tests.mjs`) walks every page under `web/` automatically.

## Inventory of the school

Everything under `web/`, grouped by area and kit. Sizes are lines of the main page and script. "Kit" is the shared build family, which decides the port cost.

| Area | Rooms (folder) | Kit | Notes |
| --- | --- | --- | --- |
| **Your tower, upper** | `bedroom` (3,666), `attic` (817), `library-balcony` (801) | bespoke / `prop-kit` | The heart of the game. Bedroom links to attic, balcony, trapdoor, window. |
| **Your tower, landings** | `tower` (door, kettle, greenhouse, coats; `kit.js`), `towers` (r170, `trial.html`), `exterior` | `tower/kit` | Stair and cutaway map; `exterior` is the window view above. |
| **Library** | `library` (1,511), `library-restricted` (521), `library-balcony` | bespoke | One continuous space on four storeys; `charms` is entered from here. |
| **Cozy rooms** | `study`, `kitchen`, `elenwes-room`, `lantern-nook`, `rain-room` | `shared/cozy-*` (`lantern-nook` and `rain-room` are small bespoke) | Personal rooms; study and bedroom are the only ones the player decorates. |
| **West wing** | `herbology`, `charms`, `baths`, `headmaster`, `observatory`, `potion-lab` (in `towers/`) | `wing-kit` | The kit family with the most rooms. |
| **Greenhouse** | `greenhouse` (page) and `tower/greenhouse.html`, `towers/greenhouse.js` | `towers/kit` | Two versions exist; pick one during migration. |
| **Bath** | `bathhouse` (384, overhaul in progress), `baths` (353) | `wing-kit` | Joined by the brass fish and the hatch. |
| **Halls** | `entrance-hall` (445), `dining-hall` (396) | `halls/common` (r170 modules) | Already modular. |
| **Courts and outdoors** | `fountain-court`, `tree-court` | `courtyards/court-kit` | Open sky; the places the exterior shows from outside. |
| **Underground** | `catacomb`, `dungeon-archive`, `wine-cellar` | `underground/core` | Dark rooms; music scale 0 in the catacomb. |
| **Not rooms** | `hub`, `shared`, `wing-kit` (a demo page), `props`, `charms/tarot-data.js` | n/a | `hub` becomes the shell's start screen. |

The `docs/rooms/` folder has a design page for every room and `docs/design_bible.md` has the castle map; the shell's route table should be generated from `hub/data.js` and checked against those.

## What "unified" has to mean

1. One URL and one title screen, `web/game/` (the hub becomes the start screen).
2. Doors never reload the page. Fade, swap, arrive.
3. One player, one clock, one weather, one audio engine, one save, shared by every room.
4. Companions (Elenwë, Juniper) and residents are part of the world, not per-page add-ons.
5. The bath work, and every later room, is a module the shell loads.

## Step one: the window view (forest and lake exterior)

The new forest and lake exterior, `web/tower/exterior.html`, is not a separate game. It is **the view from inside the bedroom, through the Sea Bay window**, and the player always returns to the interior.

What exists: `exterior.html` already has two views, "outside" (orbit the tower, click a door or window) and "window" (a fixed seat at the bedroom window, `WCAM = (0, 12.78, 2.35)`, looking south over the lake to the lighthouse, far castle, ferry and cottage). `?view=window` opens straight into the window seat, `?look=<yaw>,<pitch>` sets the gaze, and `[data-view]` buttons plus V and O/Esc switch views. Its "outside" view still leaves by links (`location.href`) to the tower rooms and `../bedroom/index.html`.

**Integration point (a contract for the thread wiring it now):**

- **Entry.** In the bedroom, the Sea Bay window seat gets an interaction ("look out"). It calls `Wrenhaven.go('window-view', { from: 'bedroom', at: 'sea-bay', look: [yaw, pitch] })`. Until the shell exists `Wrenhaven.go` falls back to `exterior.html?view=window&from=bedroom&look=...`.
- **What carries over.** Weather, rain level, time of day and season come from the shared world state, so the lake matches the rain on the bedroom glass (`arrive.js` already passes weather and time; the shell later passes them by message). The camera starts at the player's eye position at the seat and the gaze they had.
- **No outside view from this entry.** When opened from the bedroom the window view hides the orbit controls and the click-through doors. The only exit is the one back: Esc, E, or "step back from the window", which calls `Wrenhaven.go('bedroom', { from: 'window-view', at: 'sea-bay' })` and seats or stands the player at the window again.
- **The orbit view stays as a dev and map tool** (and the way the "tower from outside" cutaway is reached from the hub map), but it is not part of normal play.
- **Rendering split.** Stage A: the exterior runs in its own frame (it is already self-contained: r128, `TowerKit`, `view-stream`, 709 lines) and the shell crossfades to it and back. Stage B: it becomes a module with the same `enter`/`exit` and is also drawn as the **backdrop of the bedroom's window**. First as a cheap prerender or a low-rate second pass into a texture on the window glass, so the player sees the lake from anywhere in the room, not only at the seat. The seat then becomes a camera move onto that same scene, not a separate page. Any reuse of the exterior scene by other windows (tower landings, library, study) goes through the same texture path, keyed to each window's facing.
- **Outside the school.** The exterior also becomes the place the courts and the garden are seen from; do not give it its own save or settings.

## The smallest sound approach: two stages

Rewriting 27 rooms into one three.js scene is large and risky for a solo beginner. The smallest sound plan gets the "one game" feel quickly with a thin shell, then converts rooms one at a time. The room contract is the same in both stages, so no work is thrown away.

### Stage A: shell around the existing pages (iframe host)

`web/game/index.html` is a small page that owns the things that must be continuous and hosts each room page in an iframe.

- **Shell owns:** the title screen, the Map and Journal, settings, the clock and weather state, the single `AudioContext`, music, the save, and the fade between rooms.
- **Room page stays as is**, plus one tiny helper, `shared/door.js`, exposing `Wrenhaven.go(room, from, at)`. When embedded, it does `parent.postMessage({go, from, at})`. When not embedded, it falls back to `location.href` as today. Every existing `location.href = '../x/index.html?from=y'` is replaced by a call to it (a find-and-replace across about 30 files, which the page tests will verify).
- **Double-buffered frames:** the shell loads the next room in a hidden second iframe as soon as the player nears a door, then crossfades. This hides most of the load.
- **State handoff by message, not by URL:** the shell hands the incoming room weather, time of day, player pronouns, love level and arrival point on load. `arrive.js` and the `wrenhaven.world` key become a thin compatibility layer reading what the shell supplies.
- **Cost of this stage:** each room still loads its own three.js and kit, and only one frame runs at a time (the hidden frame is paused). That is acceptable. It is the cheapest way to make doors feel seamless.

### Stage B: room modules in one scene host

Convert rooms, in the order below, from "a page" to "a module" implementing the room contract. The shell gains a room manager that imports modules, mounts them into one canvas and renderer, and disposes them on exit. Pages migrated this way no longer need an iframe.

**Room contract** (a plain ES module, no top-level side effects):

```js
export const manifest = { id, name, floor, doors: { <doorId>: { to, at } }, soundscape: 'bedroom' };
export async function load(ctx)            // fetch assets, build the scene graph (not yet visible)
export function enter(ctx, { from, at })   // add to scene, place the player, start room audio
export function update(dt, ctx)            // one tick; the shell owns requestAnimationFrame
export function exit(ctx)                  // fade-out hook, stop room audio
export function dispose(ctx)               // free geometry, materials, textures, listeners
```

`ctx` is what the shell hands every room: `THREE`, `renderer`, `camera`, `player` (position, yaw, hands, pronouns), `world` (clock, season, weather, rain level), `audio` (the shared engine plus the room's soundscape preset), `input`, `ui` (diegetic prompt, caption, door fade), `save` (namespaced get/set), `companions`, and `go(roomId, doorId)`.

**Shell services** (built once, used by both stages):

| Service | Built from | Notes |
| --- | --- | --- |
| World state (clock, season, weather) | `arrive.js`, `polish.js` `wrenhaven.world`, `hub/settings.js` | Bible requires pause and set time, and always-possible rain. One object with events (`onweather`, `ontod`). |
| Player state | scattered per-room keys | Pronouns, hands, love level, discoveries, visited rooms. |
| Save | `castle.js` save code | One versioned JSON, one key, namespaced per room. |
| Audio | `shared/rooms.js`, `ambience.js`, `soundscape.js`, `sfx-synth.js`, `music.js` | One `AudioContext`; the room preset crossfades on `enter`. `shared/rooms.js` is already the manifest data. |
| Lighting | per-room code | Gap noted in the audit: the 8 lighting states. Define them once in the shell and let rooms read them; do this alongside time of day, not before. |
| Companions and residents | `shared/companions/`, `folk/`, `castle.js` | They follow through `ctx.go`, with an entrance beat after the fade. |
| Culling | `shared/view-stream.js` | Reuse inside the manager so only the current room, and at most one neighbour, is resident. |

## Three.js version: decide once

The shell can host only one `THREE`. Recommendation: **r170 modules** (current, matches the halls and `towers/`). The 23 r128 rooms are ported room by room as part of their migration step. r128 global rooms keep working in Stage A frames in the meantime. Ask the creator to confirm before porting begins, because it touches every kit.

## Migration order

Step 0 is the window view. Then the shell, shared services, and the room contract; then the smallest rooms and kit families; the bedroom and library last.

| # | Step | What | Effort | Model |
| --- | --- | --- | --- | --- |
| 0 | Window view | Bedroom Sea Bay seat enters `exterior.html?view=window` and returns (the contract above). Being wired now by another thread. | 0.5 to 1 day | Sonnet |
| 1 | Shell skeleton (Stage A) | `web/game/index.html`: title screen reused from `hub/`, iframe host with double buffering, fade, Map and Journal in the shell, route table generated from `hub/data.js`. | 1 to 2 days | Opus for the design, Sonnet to build |
| 2 | `shared/door.js` and the doors | Add `Wrenhaven.go`; replace every `location.href` door; keep standalone fallback; run `tests/run-page-tests.mjs`. | 0.5 day | Sonnet (mechanical, test-driven) |
| 3 | Shared world state | One world and player object in the shell; message handoff to rooms; `arrive.js` reads it. Weather, time of day and rain carry through every door. | 1 day | Sonnet |
| 4 | One audio engine | Single `AudioContext` and music in the shell; frames request sound through it instead of creating their own; preset crossfade from `shared/rooms.js`. | 1 to 2 days | Opus (audio graph ownership is easy to get wrong) |
| 5 | Companions and save | Move `castle.js` services (Journal, residents, companions, save code) up to the shell; one save format with a version number and import from the old `localStorage` keys. | 1 to 2 days | Sonnet |
| 6 | Room contract and manager (Stage B core) | Write the contract, `ctx`, the manager and a loader; port one small r128 room, for example `lantern-nook` (113 lines), as the pilot. Includes the r170 decision. | 2 to 3 days | Opus |
| 7 | Bathhouse module | Bring the bath overhaul in as the first real module (see next section). | 1 day after the overhaul lands | Sonnet |
| 8 | Small rooms, per kit family | `wing-kit` rooms (herbology, charms, baths, headmaster), then court-kit (fountain and tree courts), `tower/`, `towers/`, `underground/` (catacomb, dungeon archive, wine cellar), cozy-kit (study, kitchen, elenwes-room), rain room. About 15 rooms. Port a kit once and the rooms using it follow. | 0.5 to 1 day per kit family, about 0.25 day per room | Opus for each kit port, Haiku or Sonnet for the room files that use it |
| 9 | Halls | `entrance-hall`, `dining-hall` (already r170 modules, so these are cheapest). | 1 day | Sonnet |
| 10 | Bedroom | `playable.html` is 3,666 lines and the heart of the game (companions, pipe ritual, bed). Split into manifest, room scene, and companion and ritual code that moves to shared. | 3 to 5 days | Opus |
| 11 | Library, balcony, restricted | 1,511 plus 801 plus 521 lines; one continuous space is the natural fit for a single module with streaming. | 2 to 3 days | Opus |
| 12 | Attic, retire Stage A | Last pages out of iframes; remove `arrive.js` query hacks; keep standalone preview pages for rooms as dev tools only. | 1 day | Sonnet |

Rough total: 3 to 4 weeks of focused agent time, much of it parallelisable after step 6 (kit families are independent). The visible win, doors without a page reload and shared weather, sound and save, arrives after steps 1 to 5, about one week.

Cheap-model rule of thumb for this repo: Haiku for find-and-replace door edits, README table rows, `hub/data.js` entries and per-room manifests; Sonnet for glue, state, tests and ports of rooms whose kit is already done; Opus only for the contract and manager, the audio engine, kit ports and the two large rooms.

## The bath overhaul

The bath work in `web/bathhouse/` (currently an `index.html` plus a 384-line `room.js`, loading `wing-kit`, `pipe-ritual`, `view-stream`, and the companion models) is in progress in another thread. To avoid rework, ask that thread to keep three habits now:

1. Keep everything in `room.js` free of top-level side effects as far as it can: build inside functions, hold state in one object, and expose `build()` and `dispose()`-style entry points the shell can call later.
2. Use `Wrenhaven.go()` (or the existing `leaveTo`) for the hatch back to `baths/`, not raw `location.href`.
3. Keep its preset in `shared/rooms.js` and read weather and time of day from the shared world values, not new query strings.

When step 7 arrives, the bathhouse should need a manifest and a thin `enter` and `exit` wrapper, not a rewrite.

## Risks

- **Two three.js versions** are the main cost driver; deciding early (r170) avoids doing kits twice.
- **Memory on a long session.** A single canvas that unloads rooms must truly dispose geometry and textures. Use `view-stream.js` and a dispose test (heap size after a round trip through all rooms).
- **Doors that carry puzzles** (steam handprint, brass fish, wardrobe ladder) keep their local logic inside the room; the shell only sees "door X was used".
- **Scope creep.** Keep the shell a host. Do not add the typed-text parser, brewing, or lighting states as part of this work; they come after the shell exists, and the audit lists them.

## Decisions for the creator

1. Is r170 the right single three.js version? (Recommended: yes.)
2. Is Stage A (iframe shell first, about a week) acceptable as the first deliverable, or should the plan skip straight to modules?
3. ~~Is the web shell the long-term build?~~ **Answered by Forest (2026-11-29): the web build is a prototype that sits beside a 3D engine at some point.** So keep the shell and room contract light, keep content in `data/` and the shared JSON, and do not over-invest in porting every kit.

## Suggested next action

Finish step 0 (in progress), then do steps 1 and 2 together as one thread: the shell skeleton plus `door.js`. That is the smallest change that makes the castle feel like one game, and it does not conflict with the bath overhaul.
