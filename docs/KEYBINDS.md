# Keybinds

Every key the web pages respond to, read from the code in `web/` (as of 29 November 2026). Phone and touch controls are in the last section. The per-page table lists the key codes each file checks; "Space" and "Enter" count as keys even though they are not letters.

## Keys by action

| Key | Action | Where |
| --- | --- | --- |
| W A S D or arrow keys | Walk | Bedroom, tower, library, restricted library (WASD); tower and library (arrows) |
| Shift | Hurry while walking | Bedroom, tower |
| Mouse drag, or click to hold | Look | Bedroom, tower |
| Q (hold), then drag | Cast a spell: trace its sigil with the mouse or a finger, then let go (Godot wing rooms; flame lights, arch opens, three waves call rain) | Godot wing rooms |
| Esc | Back out, close a card or page, let go of the mouse | Most pages |
| E | Use what you are looking at, talk, move a conversation on | Most pages |
| Enter | Confirm, advance a line | Most pages |
| Space | Take the step in the pipe ritual, use | Attic, library, library balcony, pipe ritual, wing kit |
| 1, 2, 3 | Choose a reply in conversation; in the bedroom, weather: 1 drizzle, 2 rain, 3 storm | Bedroom, attic, library, library balcony, library restricted |
| 4 | Storm (weather choice) | Tower (tower README says 1 to 4) |
| W and S, then E | Choose a reply by moving the highlight | Bedroom |
| Arrow up and down | Move the highlight in conversation choices | Bedroom |
| T | Cycle the time of day: night, dawn, golden hour | Bedroom, study, courtyards, halls, tower |
| G | Toggle golden-hour light | Library, halls |
| M | Sound on or off | Attic, library, library balcony, halls, shared pages |
| J | Open or close the journal | Attic, library, library balcony, library restricted, courtyards |
| K | Open or close the journal card | Every castle page that loads `shared/castle.js` |
| A and D, or left and right arrows | Turn the page of an open book | Library, library restricted |
| H | Hum (a small sound) | Herbology |
| V, O | Change the view from the window | Tower exterior |
| B | Close the window view | Tower exterior (when embedded) |
| Tab | Not documented; see `web/bedroom/playable.html` | Bedroom (playable page) |

## Per-page key codes

The codes each file checks (`e.code`), from the code itself.

| File | Keys |
| --- | --- |
| `web/attic/index.html` | Digit1, Digit2, Digit3, Enter, Escape, KeyE, KeyJ, KeyM, Space |
| `web/bedroom/classic.html` | ArrowDown, ArrowUp, Digit1, Digit2, Digit3, Enter, Escape, KeyE, KeyM, KeyS, KeyT, KeyW, Space |
| `web/bedroom/playable.html` | ArrowDown, ArrowUp, Digit1, Digit2, Digit3, Enter, Escape, KeyE, KeyM, KeyS, KeyT, KeyW, Space, Tab |
| `web/courtyards/court-kit.js` | Enter, Escape, KeyE, KeyJ, KeyM, KeyT |
| `web/halls/common.js` | ArrowLeft, ArrowRight, Digit1, Digit2, Digit3, Enter, Escape, KeyE, KeyG, KeyJ, KeyM, KeyT |
| `web/library/index.html` | ArrowLeft, ArrowRight, Digit1, Digit2, Digit3, Enter, Escape, KeyA, KeyD, KeyE, KeyG, KeyJ, KeyM, Space |
| `web/library-balcony/index.html` | Digit1, Digit2, Digit3, Enter, Escape, KeyE, KeyJ, KeyM, Space |
| `web/library-restricted/index.html` | ArrowLeft, ArrowRight, Digit1, Digit2, Digit3, Enter, Escape, KeyA, KeyD, KeyE, KeyJ, KeyM, Space |
| `web/shared/castle.js` | KeyK (also checks Ctrl and Meta) |
| `web/shared/cozy-core.js` | KeyE, KeyM, Space |
| `web/shared/pipe-ritual.js` | Enter, Escape, KeyE, Space |
| `web/shared/window-view.js` | Escape |
| `web/study/study.js` | KeyT |
| `web/tower/exterior.html` | Escape, KeyB, KeyO, KeyV |
| `web/tower/kit.js` | Enter, Escape, KeyE, KeyM, KeyT |
| `web/wing-kit/kit.js` | Enter, Escape, KeyE, Space |
| `web/herbology/room.js` | KeyH |

The `key` checks (`e.key`) in the same files cover Escape, Enter and Space on the older pages.

## Phone and touch

- Drag the left side of the screen to walk, and the right side to look (tower README).
- Tap a room on the castle map. Tap to use, talk and choose.
- There are no on-screen keys for the tower pages. See `docs/audit-performance-accessibility.md`.

## Open questions

- The meaning of Tab in `web/bedroom/playable.html` is not written down.
- Digit 4 works on the tower pages per the README, but the code checks only Digit1 to Digit3 in the file list above. Confirm before relying on it.
