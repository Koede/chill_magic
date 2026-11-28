# Screenshot gallery

Opens every HTML page in a headless browser, moves to camera spots, waits for
textures, saves stills, and builds `docs/gallery/index.html` grouped by room.

## One-command runner

```bash
node tools/shots/shoot.cjs
```

That scans `web/` by default. Point it elsewhere with `--root`, repeatable:

```bash
node tools/shots/shoot.cjs --root path/to/pages --root another/folder
```

Other flags: `--moods night,rain,golden`, `--sizes desktop,phone`,
`--timeout 30000`, `--out docs/gallery`, and `--build-only` to rebuild
`index.html` from the last `manifest.json` without taking new shots.

Needs Playwright with Chromium. In this environment both are preinstalled and
`require('playwright')` resolves on its own.

## What it captures

- **Sizes:** `desktop` is 1920×1080 at 1×. `phone` is 390×844 at 2×, with touch and mobile emulation.
- **Moods:** `default` is always captured. `night`, `rain` and `golden` are captured only where the page supports them. A page supports a mood if it defines `window.setMood(name)` or the spots file gives that mood a `js` snippet. Other moods are listed as "not supported", not failed.
- **Spots:** one still per spot. With no spots file there is one `spawn` still, taken from the page's own starting view.
- **Textures:** the runner waits for fonts, images, network idle and two animation frames. A page that builds textures asynchronously should set `window.__shotsReady = false` at start and `true` when done.

## Spots file

Put `tools/shots/spots/<slug>.json` in the repo, or `<page>.shots.json` next to
the page. The slug is the path relative to the root, with `/` turned into `__`,
for example `web/library/fireplace.html` becomes `library__fireplace`.
See `tools/shots/spots/_example.json`.

```json
{
  "spots": [{ "name": "doorway", "js": "window.setView({ x: 0, y: 1.6, z: 4 }, { x: 0, y: 1.2, z: 0 });" }],
  "moods": { "night": "window.setMood('night');" }
}
```

`js` runs as the body of an async function inside the page.

## Output

- `docs/gallery/shots/<room>/<slug>__<mood>__<spot>__<size>.jpg`: the stills, JPEG at quality 85.
- `docs/gallery/manifest.json`: one entry per page, mood, spot and size, with its status (`ok`, `unsupported` or `error`) and any note.
- `docs/gallery/index.html`: the gallery itself. Open it in a browser, or serve the repo with GitHub Pages.

A room is the first folder under the root. Pages directly in the root take the root folder's name.
