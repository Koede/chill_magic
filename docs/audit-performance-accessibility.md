# Audit: performance and accessibility (web/ pages, PRs #2 to #6)

Date: 2026-11-28. Read-only audit. No pages were edited. This file is the only change.

## What was checked

Pages were taken from each open PR branch (`git archive` of `web/`) and served locally.

| PR | Branch | Pages audited |
|----|--------|---------------|
| #2 Rainy Evening bedroom | `claude/project-thread-ar5g3n` | `bedroom/index.html` (+ 5 `*.glb.js` model files) |
| #3 Attic Loft and balcony | `claude/project-thread-0rob06` | `attic/index.html`, `library-balcony/index.html` |
| #4 sounds, textures, ambience | `claude/project-thread-0hqif2` | `shared/ambience-demo.html`, `shared/ambience.js` |
| #5 walkable library | `claude/project-thread-tu1ztd` | `library/index.html`, `library/library-assets.js`, `library/library-models.js`, plus its attic and balcony copies |
| #6 Wren Tower | `claude/project-thread-a02a0o` | `tower/index.html`, `coats.html`, `door.html`, `exterior.html`, `greenhouse.html`, `kettle.html`, `kit.js` |

Method:
- **Load and runtime:** headless Chromium (Playwright), phone viewport 390x844 with touch and desktop 1440x900. Each page was loaded, given 4 s to settle, then sampled for 3 s with `requestAnimationFrame`. Three.js r128 was loaded from npm and routed in place of the CDN, because the CDN is blocked from this sandbox.
- **Accessibility:** static reading of the HTML, CSS and JS for keyboard, touch, ARIA, reduced-motion, captions and text-size support. Contrast was computed for the sampled colour pairs only.

## Limits of these numbers

- Headless WebGL uses SwiftShader (software rendering). **FPS figures here are far below what a real GPU would give and are only useful relative to each other.** Real frame rates need a test on a phone and a desktop with a GPU.
- Draw calls were not captured. The 3D renderer is not exposed as a global in these pages, so `renderer.info` could not be read. Triangle counts come from the scene graph, and only the library page exposed its scene for counting (986 meshes, about 189k triangles).
- Nothing was tested with a screen reader, on a real phone, or with a real audio device.
- The 31 matches for the word "flash" in the bedroom page were not checked one by one. No setting for reduced flashing was found.

## Measured numbers

Load is wall time to the `load` event in headless Chromium, with the three.js CDN requests served locally. Heap is `performance.memory.usedJSHeapSize` after settling. Phone / desktop.

| Page | Size on disk | Load (phone / desktop) | Heap MB | FPS, SwiftShader (phone / desktop) | Notes |
|------|--------------|------------------------|---------|-----------------------------------|-------|
| PR2 bedroom | 331 KB HTML + 13.2 MB of `*.glb.js` | 3.7 s / 4.3 s | 77 / 81 | 4 / 2 | 404 on `web/shared/ambience.js` (see fix 1) |
| PR3 attic | 65 KB | 2.3 s / 2.0 s | 8 / 9 | 10 / 3 | Three.js from CDN only |
| PR3 library-balcony | 62 KB | 1.9 s / 2.1 s | 10 / 7 | 12 / 4 | |
| PR4 ambience-demo | 4 KB HTML + 10 KB JS | 0.03 s / 0.04 s | 2 / 1 | 60 / 61 | No 3D, so FPS is not a useful signal |
| PR5 attic | 65 KB | 1.6 s / 2.0 s | 8 / 9 | 10 / 3 | Same as PR3 attic |
| PR5 library-balcony | 66 KB | 2.0 s / 2.1 s | 9 / 10 | 11 / 4 | Differs from PR3 copy (62 KB) |
| PR5 library | 128 KB HTML + **10.7 MB** `library-assets.js` + **6.5 MB** `library-models.js` = 17.2 MB | **8.8 s / 9.5 s** | 72 / 74 | 5 / 2 | 986 meshes, about 189k triangles |
| PR6 tower index | 6 KB | 0.03 s / 0.04 s | 1 / 1 | 60 / 61 | Three fonts 404 (see fix 4) |
| PR6 coats | 18 KB + kit.js 55 KB | 2.1 s / 2.9 s | 10 / 8 | 11 / 4 | Fonts 404 |
| PR6 door | 47 KB + kit.js | 2.5 s / 3.4 s | 12 / 8 | 10 / 3 | Fonts 404 |
| PR6 exterior | 65 KB + kit.js | 3.5 s / 4.9 s | 20 / 13 | 6 / 3 | Fonts 404 |
| PR6 greenhouse | 65 KB + kit.js | 3.4 s / 4.8 s | 23 / 33 | 6 / 2 | Fonts 404 |
| PR6 kettle | 65 KB + kit.js | 2.6 s / 3.5 s | 14 / 11 | 9 / 3 | Fonts 404 |

Accessibility checks, by page:

| Check | Bedroom (#2) | Attic and balcony (#3, #5) | Shared ambience (#4) | Library (#5) | Tower (#6) |
|-------|--------------|----------------------------|----------------------|--------------|------------|
| Keyboard controls | Yes (`keydown`) | Not found | Not found | Yes (`keydown`) | Partial: exterior uses `V`, `O`, `Esc`. Other pages not checked for key handling |
| Touch | Yes (`touchstart`) | Not found | Not found | Yes (`touchstart`) | Pointer events only (`pointerdown` in `kit.js` and exterior). No on-screen touch controls found |
| ARIA labels | 5 `aria-label`, `role="dialog"`, `aria-live` | `aria-pressed` on buttons | `aria-pressed` | `aria-label`, `aria-live` | `aria-label`, `role="img"` on index |
| Reduced motion | Partial: CSS transitions off and hearts animation shortened. The 3D camera and room animation do not check it | Not found | Not found | Partial: CSS transitions only | `kit.js` has a `prefers-reduced-motion` block |
| Reduced flash | Not found | Not found | Not found | Not found | Not found |
| Captions or text for sounds | **None found** (no captions, subtitles or sound labels) | None found | None found | None found | None found |
| Smallest text size | 11 px (one element), 13 px, 14 px | Not checked | Not checked | 13 px | 14 px (in `kit.js`) |
| Contrast (sampled pairs) | Not sampled | Not sampled | Not sampled | Not sampled | `#5b3a26` on `#f3ead6` 8.45:1; `#8a5634` on `#f3ead6` 5.07:1; `#fff3c4` on `#06070a` 18.1:1; `#ffb066` on `#06070a` 11.2:1. All pass WCAG AA for normal text |
| Text size setting | Not found | Not found | Not found | Not found | Not found |

## Ranked fixes

Ranked by user impact first, then by cost. Effort is an estimate for one developer.

1. **Fix the missing shared module on the bedroom branch (bug).** PR #2 loads `web/shared/ambience.js`, which exists only on PR #4 and #5. Alone, the bedroom page loses its ambience and logs a 404. Effort: **S (under 1 hour)**. Either merge #4 before #2, or copy the module into the bedroom folder. Merging #4 first is the cleaner fix.
2. **Stop shipping the library as 17 MB of JavaScript (#5).** `library-assets.js` (10.7 MB) and `library-models.js` (6.5 MB) are parsed before anything shows, and the page takes about 9 s to load on desktop in headless tests. Move the data into binary `.glb` or `.bin` files, fetch them after the first frame, and compress them (gzip or Brotli on the host). Effort: **M (1 to 2 days)**.
3. **Stop shipping the bedroom models as JavaScript (#2).** Five `*.glb.js` files total 13.2 MB and make the bedroom load about 4 s. Serve them as `.glb` and compress the meshes with Draco or meshopt. Load the bedroom before the characters. Effort: **M (1 to 2 days)**.
4. **Fonts 404 on every tower page (#6).** The three fonts live in `assets/fonts` on PR #4, not on the tower branch. This is a dependency and not a bug on #6 alone, but it leaves the tower falling back to default fonts until #4 merges. Effort: **S (under 1 hour)**. Merge #4 first, or copy the fonts.
5. **No caption or text alternative for sounds (all pages).** Nothing in the audited pages tells a viewer what the rain, fire or ambience is. Add a small "sounds" panel that shows a short text label when a sound starts, and a toggle to turn captions on. Effort: **M (1 to 2 days)**.
6. **Add a reduced-flash setting and honour reduced motion in the 3D loop (#2, #5, #6).** The CSS checks cover transitions only. Lightning and flicker, and the camera moves, do not check `prefers-reduced-motion`. Add a reduced-motion switch to the scene and a reduced-flash option that caps lightning and flicker. Effort: **M (1 to 2 days)**.
7. **Make the tower pages usable by touch with on-screen controls (#6).** The tower pages rely on pointer events and keys. There are no on-screen controls for phones and no obvious way to move on touch. Add visible on-screen buttons that duplicate the key controls. Effort: **M (1 to 2 days)**. Verify on a real phone first.
8. **Add a text-size setting and raise the smallest text (all pages).** Text as small as 11 px and 13 px appears on several pages. Set a 16 px floor for body text, and add a setting that scales the UI text. Effort: **S (under 1 day)**.
9. **Cap rendering cost on phones (#2, #5, #6).** Bedroom and library both enable soft shadows and set the pixel ratio to 2 on phones. On phones, cap the pixel ratio at 1.5 and reduce shadow resolution. This needs a real device to tune. Effort: **S to M (1 day)**.
10. **Self-host three.js r128 and GLTFLoader (all 3D pages).** Every 3D page loads three.js and up to three more scripts from a CDN. The CDN can block or slow them, and the pages then fail with no message. Vendor the files under `web/vendor/` and load them locally. Effort: **S (under 1 day)**.
11. **Remove the duplicate attic and balcony pages (#3 and #5).** The two PRs ship near-identical copies of the attic and balcony pages, and the balcony copies differ in size (62 KB vs 66 KB). Keep one copy and point both PRs at it. Effort: **S (under 1 hour)**.
12. **Re-run these measurements on real hardware.** The FPS and load numbers above are software-rendered. Re-run on a mid-range phone and a laptop with a GPU, and capture draw calls, once the renderer is exposed for measurement. Effort: **S (half a day)**.

## What is fine

- Text contrast on the tower pages passes WCAG AA for the colours sampled.
- The small 2D pages (ambience demo, tower index) load in under 50 ms with no 3D cost.
- Interactive buttons use `aria-pressed`, which is a good base for the sound and view toggles.

## Open questions this audit could not settle

- Real frame rates on a phone and a GPU desktop (fix 12).
- Whether the bedroom's camera and characters stay smooth at 2x pixel ratio on a phone.
- Whether the tower pages work with touch alone, since no on-screen controls were found.
