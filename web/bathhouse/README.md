# The Lantern Bath (`web/bathhouse/`)

**Interim note (rebuild in progress).** The room is being rebuilt as the Lantern Bath: a stone and marble bath under a ribbed vault, a sunken keyhole tub with a brass lion fountain, a vanity with two copper basins and a steamed mirror, and a rain window. The current files are a working skeleton. Every module exists at its real coordinates with placeholder geometry, and each engineer fills in one module.

The module split, the `LB` namespace contract, the load and update order, the step table and the pipe ritual hook are all in [`CONTRACT.md`](CONTRACT.md). Read it before changing any file here. SCENE replaces this note with the full room README when the rebuild lands.

**How to find it (spoiler):** in the Baths, press the little brass fish set in the south wainscot near the west corner. The panel sinks; duck through. The low hatch inside leads back.

## Who is here

Elenwë, and Wynn, the castle's gentle ghost (both adults). Elenwë uses the bedroom's model files (`../bedroom/elenwe-*.glb.js`). Wynn loads only through `Folk.load(T, 'wynn', { height: 1.72, ghost: 0.62 })` from `../shared/folk/`. Another attendant can be added with `LB.addAttendant` (see CONTRACT.md).

## Files

- `room.js`: the thin boot file. It sets up the `LB` core, calls the module factories in order, and handles moods and dispose.
- `lb-shell.js`, `lb-furnish.js`, `lb-figures.js`, `lb-body.js`, `lb-water.js`, `lb-sound.js`, `lb-scene.js`: one module each (see CONTRACT.md for who owns what).
- `wynn-lines.js`: Wynn's lines, one list per step.
- `../shared/polish.js`: shared polish, loaded last (deferred).

## Limits

Cozy and silly, never sexual. Everyone is fully clothed, the swimwear is opaque and always fully visible, and bubbles are never clothing.

## Testing

`window.__bathhouse` exposes `sit()`, `next()`, `standUp()`, the scene state and the figures. URL flags `?nowynn=1` and `?noelenwe=1` drop a figure.
