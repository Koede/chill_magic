# The Lantern Bath (`web/bathhouse/`)

A small secret bathhouse behind the Baths: cedar walls, paper lanterns, a round soaking tub, a wash stool and a copper basin, rain on one round-topped window. Built on the wing kit (`../wing-kit/kit.js`), same controls and URL options as the other wing rooms.

**How to find it (spoiler):** in the Baths, press the little brass fish set in the south wainscot near the west corner. The panel sinks; duck through. The low hatch inside leads back.

## Who is here

Elenwë and Juniper, the bedroom's two companions (both adults: bible section 20, rows 26 to 29 and 38). They use the bedroom's model files (`../bedroom/*.glb.js`) Elenwë wears a plain sporty two-piece swimsuit (a tank top and swim shorts, cut from her own body mesh in `room.js`); Juniper keeps her own clothes with a linen bath wrap over them. Talk to either while you are on your feet.

## The wash (sit on the stool, then E for each step)

1. Elenwë pours warm water (it falls past your eyes).
2. Juniper soaps your hair. Bubbles start.
3. Arms: a cloth on one side, a sponge on the other. Foam builds on your arms and lap.
4. Shoulders and back. Juniper blows bubbles at your nose.
5. Feet, with the long brush. It tickles.
6. The rinse. The foam pops away a bubble at a time.
7. A warm towel and a cup of barley tea.
8. Ask for your pipe: the full ritual from `../shared/pipe-ritual.js` (pick a plant, grind, pack, strike a match, light, lie back and smoke; see `../shared/PIPE-RITUAL.md`), then stand up.

Looking up and pressing E stands you up early. Looking down shows your own arms and legs in a linen bathing wrap. Air bubbles drift, wobble and pop on their own after a few seconds or when they touch a wall; foam on you pops and regrows while you are being scrubbed. Giggles and pops are tiny synthesised sounds (no voice acting), and only play once sound is on.

## Limits (bible section 7 and section 20 row 29)

Cozy and silly, never sexual. Nobody is undressed, the swimsuit is opaque and always fully visible, bubbles are never clothing, and during the wash the two of them stand at your sides so the view is of hands, water and foam.

## Hook for the pipe ritual

After the tea, `room.js` checks for `window.PipeRitual.start`. If a script defines it, it is called with `{ E, FOLK, sc, hands, hold, say, look, V, prop, seat, done }` and takes over until it calls `done()`:

- `hands(who, leftPoint, rightPoint, lean, scrub)` puts a companion's hands at points in the room (`V(x, y, z)` is relative to the stool: x toward your left, z ahead of you).
- `hold(who, propName, 'both' | 'L' | 'R')` shows a prop from `prop` in her hands; `say(who, line)` speaks (a line with `[giggles]` also giggles); `look(yaw, pitch)` turns your head.

`index.html` loads `../shared/pipe-ritual.js`, which defines it: a tray is set down in front of the stool, Elenwë and whoever else is in `FOLK` each offer one prep step and hold the pipe with their own hands, and `you` (also passed) is hidden while you lie back. Without that script, a short placeholder runs: Elenwë brings the pipe, lilac smoke and a ring, and she coughs.

## Technical notes

- Small props (shelf, sill bottles, spare stools, the notice) are four zones under one group handed to `../shared/view-stream.js`, which hides the ones outside the view.
- `window.__bathhouse` exposes `sit()`, `next()`, `standUp()`, the scene state and the figures for testing.
