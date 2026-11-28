# Page test report

Generated 2026-11-28T05:43:25.522Z (started 2026-11-28T05:37:20.825Z). Viewports: desktop 1280x800, phone 390x844. Walk: 8 steps with E at each step, 15 controls clicked per page.

**30 of 30 runs failed.** Run `node tests/run-page-tests.mjs` to reproduce.

## Summary

| Source | Commit | Pages | Runs | Failing runs |
|---|---|---|---|---|
| claude/project-thread-0hqif2 | d673892 | 1 | 2 | 2 |
| claude/project-thread-0rob06 | df1cd2b | 2 | 4 | 4 |
| claude/project-thread-a02a0o | aa56f97 | 6 | 12 | 12 |
| claude/project-thread-ar5g3n | 120e4c1 | 1 | 2 | 2 |
| claude/project-thread-eyg37w | 87f40ae | 0 | 0 | 0 |
| claude/project-thread-t4jiye | 774bc56 | 1 | 2 | 2 |
| claude/project-thread-tu1ztd | d7568ed | 4 | 8 | 8 |
| claude/project-thread-9c7qq6 | 7744bce | 0 | 0 | 0 |
| main | 1a6f326 | 0 | 0 | 0 |

## Failures

### claude/project-thread-0hqif2 (d673892)

- **shared/ambience-demo.html** at desktop ([screenshot](out/claude_project-thread-0hqif2/shared__ambience-demo.png))
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/weather/wind_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/castle/sea_surf_distant.ogg
  - `missing-asset` HTTP 404: assets/audio/fire/fire_hearth.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_greenhouse_glass.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_storm.ogg
- **shared/ambience-demo.html** at phone ([screenshot](out/claude_project-thread-0hqif2/shared__ambience-demo.png))
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/weather/wind_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/castle/sea_surf_distant.ogg
  - `missing-asset` HTTP 404: assets/audio/fire/fire_hearth.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_greenhouse_glass.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_storm.ogg

### claude/project-thread-0rob06 (df1cd2b)

- **attic/index.html** at desktop ([screenshot](out/claude_project-thread-0rob06/attic__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at attic/index.html
- **library-balcony/index.html** at desktop ([screenshot](out/claude_project-thread-0rob06/library-balcony__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at library-balcony/index.html
- **attic/index.html** at phone ([screenshot](out/claude_project-thread-0rob06/attic__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at attic/index.html
- **library-balcony/index.html** at phone ([screenshot](out/claude_project-thread-0rob06/library-balcony__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at library-balcony/index.html

### claude/project-thread-a02a0o (aa56f97)

- **tower/coats.html** at desktop ([screenshot](out/claude_project-thread-a02a0o/tower__coats.png))
  - `page-error` TypeError: Cannot read properties of undefined (reading 'TextureLoader') \| at http://127.0.0.1:38731/tower/kit.js:55:25
- **tower/door.html** at desktop ([screenshot](out/claude_project-thread-a02a0o/tower__door.png))
  - `page-error` TypeError: Cannot read properties of undefined (reading 'TextureLoader') \| at http://127.0.0.1:38731/tower/kit.js:55:25
- **tower/exterior.html** at desktop ([screenshot](out/claude_project-thread-a02a0o/tower__exterior.png))
  - `page-error` TypeError: Cannot read properties of undefined (reading 'TextureLoader') \| at http://127.0.0.1:38731/tower/kit.js:55:25
- **tower/greenhouse.html** at desktop ([screenshot](out/claude_project-thread-a02a0o/tower__greenhouse.png))
  - `page-error` TypeError: Cannot read properties of undefined (reading 'TextureLoader') \| at http://127.0.0.1:38731/tower/kit.js:55:25
- **tower/index.html** at desktop ([screenshot](out/claude_project-thread-a02a0o/tower__index.png))
  - `missing-asset` HTTP 404: assets/fonts/EBGaramond-Variable.ttf
  - `missing-asset` HTTP 404: assets/fonts/IMFellEnglish-Regular.ttf
  - `missing-asset` HTTP 404: assets/fonts/IMFellEnglish-Italic.ttf
  - `missing-asset` HTTP 404: bedroom/index.html
- **tower/kettle.html** at desktop ([screenshot](out/claude_project-thread-a02a0o/tower__kettle.png))
  - `page-error` TypeError: Cannot read properties of undefined (reading 'TextureLoader') \| at http://127.0.0.1:38731/tower/kit.js:55:25
- **tower/coats.html** at phone ([screenshot](out/claude_project-thread-a02a0o/tower__coats.png))
  - `page-error` TypeError: Cannot read properties of undefined (reading 'TextureLoader') \| at http://127.0.0.1:38731/tower/kit.js:55:25
- **tower/door.html** at phone ([screenshot](out/claude_project-thread-a02a0o/tower__door.png))
  - `page-error` TypeError: Cannot read properties of undefined (reading 'TextureLoader') \| at http://127.0.0.1:38731/tower/kit.js:55:25
- **tower/exterior.html** at phone ([screenshot](out/claude_project-thread-a02a0o/tower__exterior.png))
  - `page-error` TypeError: Cannot read properties of undefined (reading 'TextureLoader') \| at http://127.0.0.1:38731/tower/kit.js:55:25
- **tower/greenhouse.html** at phone ([screenshot](out/claude_project-thread-a02a0o/tower__greenhouse.png))
  - `page-error` TypeError: Cannot read properties of undefined (reading 'TextureLoader') \| at http://127.0.0.1:38731/tower/kit.js:55:25
- **tower/index.html** at phone ([screenshot](out/claude_project-thread-a02a0o/tower__index.png))
  - `missing-asset` HTTP 404: assets/fonts/EBGaramond-Variable.ttf
  - `missing-asset` HTTP 404: assets/fonts/IMFellEnglish-Regular.ttf
  - `missing-asset` HTTP 404: assets/fonts/IMFellEnglish-Italic.ttf
  - `missing-asset` HTTP 404: bedroom/index.html
- **tower/kettle.html** at phone ([screenshot](out/claude_project-thread-a02a0o/tower__kettle.png))
  - `page-error` TypeError: Cannot read properties of undefined (reading 'TextureLoader') \| at http://127.0.0.1:38731/tower/kit.js:55:25

### claude/project-thread-ar5g3n (120e4c1)

- **bedroom/index.html** at desktop ([screenshot](out/claude_project-thread-ar5g3n/bedroom__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at bedroom/index.html
- **bedroom/index.html** at phone ([screenshot](out/claude_project-thread-ar5g3n/bedroom__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at bedroom/index.html

### claude/project-thread-t4jiye (774bc56)

- **shared/ambience-demo.html** at desktop ([screenshot](out/claude_project-thread-t4jiye/shared__ambience-demo.png))
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/weather/wind_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/castle/sea_surf_distant.ogg
  - `missing-asset` HTTP 404: assets/audio/fire/fire_hearth.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_greenhouse_glass.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_storm.ogg
- **shared/ambience-demo.html** at phone ([screenshot](out/claude_project-thread-t4jiye/shared__ambience-demo.png))
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/weather/wind_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/castle/sea_surf_distant.ogg
  - `missing-asset` HTTP 404: assets/audio/fire/fire_hearth.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_greenhouse_glass.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_storm.ogg

### claude/project-thread-tu1ztd (d7568ed)

- **attic/index.html** at desktop ([screenshot](out/claude_project-thread-tu1ztd/attic__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at attic/index.html
- **library-balcony/index.html** at desktop ([screenshot](out/claude_project-thread-tu1ztd/library-balcony__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at library-balcony/index.html
- **library/index.html** at desktop ([screenshot](out/claude_project-thread-tu1ztd/library__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at library/index.html
- **shared/ambience-demo.html** at desktop ([screenshot](out/claude_project-thread-tu1ztd/shared__ambience-demo.png))
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/weather/wind_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/castle/sea_surf_distant.ogg
  - `missing-asset` HTTP 404: assets/audio/fire/fire_hearth.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_greenhouse_glass.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_storm.ogg
- **attic/index.html** at phone ([screenshot](out/claude_project-thread-tu1ztd/attic__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at attic/index.html
- **library-balcony/index.html** at phone ([screenshot](out/claude_project-thread-tu1ztd/library-balcony__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at library-balcony/index.html
- **library/index.html** at phone ([screenshot](out/claude_project-thread-tu1ztd/library__index.png))
  - `frozen-loop` requestAnimationFrame stopped for 5+ s at library/index.html
- **shared/ambience-demo.html** at phone ([screenshot](out/claude_project-thread-tu1ztd/shared__ambience-demo.png))
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_steady.ogg
  - `missing-asset` HTTP 404: assets/audio/weather/wind_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/castle/sea_surf_distant.ogg
  - `missing-asset` HTTP 404: assets/audio/fire/fire_hearth.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_greenhouse_glass.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_drizzle.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_roof_slate_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_window_storm.ogg
  - `missing-asset` HTTP 404: assets/audio/rain/rain_ambient_storm.ogg

### claude/project-thread-9c7qq6

No `web/` folder in this source, so there are no pages to test.

### main

No `web/` folder in this source, so there are no pages to test.

## All runs

| Source | Page | Viewport | Result | Failures | Warnings | Doors followed |
|---|---|---|---|---|---|---|
| claude/project-thread-0hqif2 | shared/ambience-demo.html | desktop | FAIL | 13 | 0 |  |
| claude/project-thread-0hqif2 | shared/ambience-demo.html | phone | FAIL | 13 | 0 |  |
| claude/project-thread-0rob06 | attic/index.html | desktop | FAIL | 1 | 1 |  |
| claude/project-thread-0rob06 | library-balcony/index.html | desktop | FAIL | 1 | 1 |  |
| claude/project-thread-0rob06 | attic/index.html | phone | FAIL | 1 | 1 |  |
| claude/project-thread-0rob06 | library-balcony/index.html | phone | FAIL | 1 | 1 |  |
| claude/project-thread-a02a0o | tower/coats.html | desktop | FAIL | 1 | 3 |  |
| claude/project-thread-a02a0o | tower/door.html | desktop | FAIL | 1 | 3 |  |
| claude/project-thread-a02a0o | tower/exterior.html | desktop | FAIL | 1 | 3 |  |
| claude/project-thread-a02a0o | tower/greenhouse.html | desktop | FAIL | 1 | 3 |  |
| claude/project-thread-a02a0o | tower/index.html | desktop | FAIL | 4 | 0 | tower/index.html -> bedroom/index.html |
| claude/project-thread-a02a0o | tower/kettle.html | desktop | FAIL | 1 | 3 |  |
| claude/project-thread-a02a0o | tower/coats.html | phone | FAIL | 1 | 3 |  |
| claude/project-thread-a02a0o | tower/door.html | phone | FAIL | 1 | 3 |  |
| claude/project-thread-a02a0o | tower/exterior.html | phone | FAIL | 1 | 3 |  |
| claude/project-thread-a02a0o | tower/greenhouse.html | phone | FAIL | 1 | 3 |  |
| claude/project-thread-a02a0o | tower/index.html | phone | FAIL | 4 | 0 | tower/index.html -> bedroom/index.html |
| claude/project-thread-a02a0o | tower/kettle.html | phone | FAIL | 1 | 3 |  |
| claude/project-thread-ar5g3n | bedroom/index.html | desktop | FAIL | 1 | 2 |  |
| claude/project-thread-ar5g3n | bedroom/index.html | phone | FAIL | 1 | 2 |  |
| claude/project-thread-t4jiye | shared/ambience-demo.html | desktop | FAIL | 13 | 0 |  |
| claude/project-thread-t4jiye | shared/ambience-demo.html | phone | FAIL | 13 | 0 |  |
| claude/project-thread-tu1ztd | attic/index.html | desktop | FAIL | 1 | 1 |  |
| claude/project-thread-tu1ztd | library-balcony/index.html | desktop | FAIL | 1 | 1 |  |
| claude/project-thread-tu1ztd | library/index.html | desktop | FAIL | 1 | 2 |  |
| claude/project-thread-tu1ztd | shared/ambience-demo.html | desktop | FAIL | 13 | 0 |  |
| claude/project-thread-tu1ztd | attic/index.html | phone | FAIL | 1 | 1 |  |
| claude/project-thread-tu1ztd | library-balcony/index.html | phone | FAIL | 1 | 1 |  |
| claude/project-thread-tu1ztd | library/index.html | phone | FAIL | 1 | 2 |  |
| claude/project-thread-tu1ztd | shared/ambience-demo.html | phone | FAIL | 13 | 0 |  |
| claude/project-thread-9c7qq6 | - | - | no pages | - | - | - |
| main | - | - | no pages | - | - | - |

## Warnings

- claude/project-thread-0rob06 · attic/index.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-0rob06 · library-balcony/index.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-0rob06 · attic/index.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-0rob06 · library-balcony/index.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-a02a0o · tower/coats.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-a02a0o · tower/coats.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/objects/Reflector.js
- claude/project-thread-a02a0o · tower/coats.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-a02a0o · tower/door.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-a02a0o · tower/door.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-a02a0o · tower/door.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/objects/Reflector.js
- claude/project-thread-a02a0o · tower/exterior.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-a02a0o · tower/exterior.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-a02a0o · tower/exterior.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/objects/Reflector.js
- claude/project-thread-a02a0o · tower/greenhouse.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-a02a0o · tower/greenhouse.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-a02a0o · tower/greenhouse.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/objects/Reflector.js
- claude/project-thread-a02a0o · tower/kettle.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-a02a0o · tower/kettle.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-a02a0o · tower/kettle.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/objects/Reflector.js
- claude/project-thread-a02a0o · tower/coats.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-a02a0o · tower/coats.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/objects/Reflector.js
- claude/project-thread-a02a0o · tower/coats.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-a02a0o · tower/door.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-a02a0o · tower/door.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-a02a0o · tower/door.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/objects/Reflector.js
- claude/project-thread-a02a0o · tower/exterior.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-a02a0o · tower/exterior.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/objects/Reflector.js
- claude/project-thread-a02a0o · tower/exterior.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-a02a0o · tower/greenhouse.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-a02a0o · tower/greenhouse.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/objects/Reflector.js
- claude/project-thread-a02a0o · tower/greenhouse.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-a02a0o · tower/kettle.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-a02a0o · tower/kettle.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-a02a0o · tower/kettle.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/objects/Reflector.js
- claude/project-thread-ar5g3n · bedroom/index.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-ar5g3n · bedroom/index.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-ar5g3n · bedroom/index.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-ar5g3n · bedroom/index.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-tu1ztd · attic/index.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-tu1ztd · library-balcony/index.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-tu1ztd · library/index.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-tu1ztd · library/index.html · desktop: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-tu1ztd · attic/index.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-tu1ztd · library-balcony/index.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js
- claude/project-thread-tu1ztd · library/index.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/loaders/GLTFLoader.js
- claude/project-thread-tu1ztd · library/index.html · phone: `external-unreachable` net::ERR_TUNNEL_CONNECTION_FAILED: https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js

## Limits of this harness

- The walk is a fixed path (W, D, S, A with E at every step and a turn every third step). It presses E where the path happens to pass, not at each object. Objects off that path are not exercised.
- "Frozen" means the requestAnimationFrame counter stopped for 5 s on a page with a canvas. A stuck image on a running loop is not detected.
- Pages that do not expose `window.__harness` (they always get the init script; only the rAF counter is read) are still checked for console and asset errors.
- External URLs are reported as warnings unless `--strict-external` is set, because CDNs can be blocked in sandboxes.
