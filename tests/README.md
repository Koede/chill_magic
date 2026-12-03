# Page test harness

See also [`screenshots/`](screenshots/README.md): the per-room screenshot regression suite (`node tests/screenshots/run.mjs`).

And [`check-arrivals.mjs`](check-arrivals.mjs) (`node tests/check-arrivals.mjs`, or `npm run arrivals` in `tests/`): opens every room plainly and through every `?from=` door, and fails any arrival where holding W, S, A and D cannot move you half a metre. Run it after moving a spawn point, a door or a collider. It finds doors by searching `web/`; add a door whose address is built at run time to `BUILT_DOORS`. `--page <text>`, `--jobs <n>`, `--port <n>`.

An automated check for every page under `web/`. It opens each HTML page at a desktop size (1280x800) and a phone size (390x844), clicks the visible controls, walks the player around while pressing E, follows any door it triggers, and writes a report.

It finds pages by walking `web/` on every run, so a new room is tested with no changes here.

## Run it

One command, from the repo root:

```bash
cd tests && npm install && npx playwright install chromium && cd ..
node tests/run-page-tests.mjs
```

After the first setup, `npm test` inside `tests/` does the same run. The report is written to `tests/report.md`, and the exit code is 1 if any run failed.

Useful options:

| Option | What it does |
| --- | --- |
| `--page bedroom/` | Only pages whose path contains this text |
| `--viewport phone` | Only one size: `desktop`, `phone`, or both (default) |
| `--root <dir>` | Test another checkout's `web/` folder (repeatable, pair with `--label` and `--commit`) |
| `--steps 8` | Player walk steps per page |
| `--clicks 15` | Max visible controls clicked per page |
| `--strict-external` | Treat unreachable CDN/external URLs as failures |
| `--no-screenshots` | Skip screenshots of failing runs |

To test several branches at once, export each one's `web/` folder into a scratch directory and pass each as `--root`:

```bash
git archive origin/<branch> web | tar -x -C /tmp/roots/<branch>
node tests/run-page-tests.mjs --root /tmp/roots/<branch> --label <branch> --commit <sha>
```

If Playwright is installed somewhere else, set `PLAYWRIGHT_MODULE` to its module path. To use a specific Chromium, set `CHROMIUM_PATH`.

## What a run checks

| Check | Fails the run? | How it is detected |
| --- | --- | --- |
| Console error | yes | `console.error` messages, uncaught exceptions logged to the console |
| Page error | yes | Uncaught exceptions and unhandled promise rejections |
| Missing asset | yes | A local (same-server) request that returns 4xx/5xx or fails, or an `<img>` that did not load |
| Frozen frame loop | yes | On a page with a visible `<canvas>`, the `requestAnimationFrame` counter does not change for 5 seconds |
| Unresponsive page | yes | The page cannot run a small script within 8 seconds |
| Load failure | yes | Navigation error or timeout (30 seconds by default) |
| External URL unreachable | no (warning) | A CDN or other non-local URL failed. Shown in the report |
| Page wider than phone screen | no (warning) | `scrollWidth` greater than the viewport on the phone size |

## What a run does on each page

1. Loads the page at the chosen size and waits 1.5 seconds.
2. Clicks each visible, enabled control (buttons, links, `[role=button]`, `[data-interact]`, inputs). Links to other local pages are followed as doors. Links that leave the server are skipped.
3. Clicks the centre of the screen to focus the scene, then walks with W, D, S, A in turn, with E after every step. Every third step it also drags to turn the view and presses E again.
4. Checks for broken images and, on the phone size, for horizontal overflow.
5. Records every navigation as a door (`from -> to`) and reports them in the table.

## Limits

- The walk follows a fixed path. E is pressed where the path happens to pass, not next to each object. Objects off that path are not exercised.
- The frozen check looks at the frame counter, not the picture. A loop that keeps running but shows a stuck image is not caught.
- The harness reads the frame counter by wrapping `requestAnimationFrame`. It does not need any hook in the pages themselves.
- Phone touch controls are not simulated beyond taps on visible controls. The walk still uses the keyboard.

## Files

- `run-page-tests.mjs`: the harness (no dependencies beyond Playwright)
- `package.json`: Playwright as a dev dependency
- `report.md`: last full run (generated)
- `out/`: screenshots of failing runs (generated, not committed)
