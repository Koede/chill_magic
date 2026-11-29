# Per-room screenshot regression suite

Loads every room, takes one small screenshot, and compares it with a stored baseline. It catches a room that stops rendering, loses its lighting, drops a model or textures, or changes look by accident.

## Run it

From the repo root, one command (first time only, install the dependencies):

```bash
cd tests && npm install && npx playwright install chromium && cd ..
node tests/screenshots/run.mjs        # or: cd tests && npm run shots
```

Exit code 0 means every room matches its baseline within tolerance; 1 means at least one room differs or could not be captured. A full run takes about 5 to 7 minutes (software WebGL).

When a room fails, `tests/screenshots/out/<room>.actual.png` and `<room>.diff.png` (differing pixels in red) are written, and the run prints the percentage of pixels that differ. If the change is intended:

```bash
node tests/screenshots/run.mjs --update                 # rewrite every baseline
node tests/screenshots/run.mjs --update --room library   # only rooms whose name contains "library"
```

Then commit the changed PNGs in `tests/screenshots/baselines/`.

Options: `--room <text>`, `--jobs <n>` (parallel pages, default 3; use 1 on a slow machine), `--threshold <0-1>` (per-pixel colour distance), `--max-diff <percent>` (pixels allowed to differ). To use a specific Chromium, set `CHROMIUM_PATH`.

## What it does

- **Rooms** are every `web/<room>/index.html`, found by walking `web/`, so a new room is picked up on the next run (its first run writes a baseline and says `new`). `game` is the unified game shell; `bedroom` is opened alone with `?solo` because its entry page redirects into the shell.
- **Repeatable pictures:** a fixed 256x160 viewport, `?clock=day&quiet=1`, a seeded `Math.random`, animation time that advances a fixed 1/60 s per frame, audio suspended, and a clean `localStorage`.
- **Offline:** three.js (r128, its GLTFLoader, and r170 for the two pages that use it) is served from `tests/node_modules`, so no CDN is needed and the version is pinned.
- **UI is hidden:** the "Come in" intro is clicked through, then every fixed or absolute overlay (pills, captions, hints) is hidden, so only the 3D view is compared and copy edits do not fail the run.
- **Small baselines:** colours are reduced to 5 bits per channel before saving and comparing, which strips rain grain. Baselines are 10 to 55 KB each, about 0.9 MB for all rooms.

## Tolerance

A pixel counts as different when its RGB distance is above 12% of the maximum. A room fails when more than 2% of its pixels differ. In practice two runs on one machine differ by 0 to 0.9%. `tree-court` (falling petals and leaves) is allowed 8%. Other rooms with heavy animation can be given looser limits in `ROOM_LIMITS` at the top of `run.mjs`.

## Limits

- One still per room from the starting view; objects out of sight are not covered.
- Baselines were made with Playwright's Chromium and software WebGL. A different GPU, driver or Chromium build can shift shading slightly; if every room fails by a few percent on a new machine, raise `--max-diff` or regenerate with `--update` there.
- It checks that the picture is stable, not that it is right. Look at the baseline PNGs when you accept an update.
