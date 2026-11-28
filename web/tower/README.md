# The Wren Tower, in a browser

The four little landings under your bedroom, and the tower from outside. Each is its own small walkable three.js page, in the same soft storybook style as the bedroom (`web/bedroom/`).

| Page | What it is |
| --- | --- |
| `index.html` | A cutaway of the tower. Click a floor to step into it. |
| `coats.html` | Third landing. Pegs with cloaks, a hat and a scarf, a boot bench, a mirror, an umbrella stand, and the ladder up to your room's trapdoor. |
| `greenhouse.html` | Second landing. A curved glass bay of herbs, a lemon tree and ivy. Water the plants, pick mint, open the vent, make the moonbells open. |
| `kettle.html` | First landing. A pot-belly stove and kettle, a pantry dresser, Pip the cat. Put the kettle on, make tea, carry a cup upstairs. |
| `door.html` | Ground floor. The round front door, a lantern, a bell pull, a boot scraper and the post on the mat. Open the door and step outside. |
| `exterior.html` | The tower on its bluff in a redwood forest above a lake, and the view out of your big window: the lighthouse, rock stacks, a ferry, and a castle on the far shore. About 1,100 redwoods (real CC0 models in three levels of detail, instanced, view-culled with `shared/view-stream.js`; see `assets/forest/README.md`). |

## Open it

The pages load three.js from a CDN, and use the shared asset pack in `assets/` (textures, props, sounds, fonts). Browsers will not hand images or models to WebGL from a page opened straight off the disk, so for the full look serve the repository root and open the tower from there:

```
python -m http.server 8000
```

then go to http://localhost:8000/web/tower/. Opened by double-clicking instead, the pages still work, but with flat colours and simple stand-in props.

## Controls

| Do | How |
| --- | --- |
| Walk | W A S D or the arrow keys (Shift to hurry) |
| Look | Drag the mouse, or click once to hold the mouse (Esc lets go) |
| Use what you're looking at | E, Enter, or a click |
| Night, rain, golden hour, storm | 1, 2, 3, 4 (or T to cycle). The choice follows you from floor to floor. |
| Sound on or off | M |
| Change floor | Use the stair or ladder, or the links at the bottom right |
| Phone or tablet | Drag the left side to walk, the right side to look |

Add `?mood=storm` (or night, rain, golden) to any page to start in that light.

## How it's built

`kit.js` is the shared engine every page uses: renderer and walking, the round room shell with its windows, the stair that hugs the wall, the sea and sky outside, rain on the glass, lightning, the four lights, sound, interactions and the links between floors. `TowerKit.PLAN` holds the shared layout, so the floors line up:

- Floor to floor is 2.8 m; the room is 2.6 m inside with walls 0.55 m thick.
- The stair switches sides each floor: it leaves the ground floor on the west, the kettle landing on the east, the greenhouse on the west, and from the coat landing a ladder on the east climbs to the trapdoor.
- The stovepipe from the kettle-landing stove rises up the north-west wall through every floor above it.

Each page is one HTML file that calls `TowerKit.start({...})` with a `build(ctx)` function placing its own furniture. Sizes are metres, x points east, z south toward the sea, y up.

## Not here yet

- Walking continuously between floors. Each landing is its own page, and the stair takes you to the next one.
- Saving. Only the light you chose and whether you carried a cup of tea up are remembered.
