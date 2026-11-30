# The Library (web prototype)

The heart of Wrenhaven (design bible section 5.1), laid out from the academy plan: a three-storey atrium with tall arched windows into the forest on the north wall, the great basalt fireplace on the west, and two galleries running round all four walls. The top gallery is the balcony in `web/library-balcony/`. This page holds the library floor and the second gallery, and one of the two iron spiral stairs climbs all the way up to the balcony.

Open `web/library/index.html` in a browser. It needs no install, but it needs a connection for three.js.

- Walk with W A S D (Shift to hurry), look by dragging (or click to hold the mouse), **E** to use things, **J** for the journal.
- 1 / 2 / 3 switch drizzle, rain and storm. G toggles golden hour (`?tod=gold` starts there). M toggles sound.
- Books: click or → turns the page, ← goes back, E closes.
- `?from=balcony` starts at the top of the east stair, coming down (the balcony's stair links here). `?fast=4` speeds up time, for testing.

## How it connects

| Where | Leads to |
| --- | --- |
| East spiral stair, from the floor | the second gallery, then on up to the top balcony (`../library-balcony/index.html?from=stair`) |
| West spiral stair | the second gallery |
| Great doors, south wall | the Entrance Hall (barred for the night) |
| Glazed doors, east wall | the Fountain Court (seen through the rain) |
| West door, ground floor | the west wing corridor |
| Second gallery, south / north / west | the Study, Elenwë's room, Charms and Divination (closed for now) |
| Top balcony, the iron gate at the east end | the Restricted Section (`../library-restricted/`), once you have its key |

The balcony page has a matching gap in its rail, the top of the same stair, and the option "go down the spiral stair into the library".

## What's here

On the floor are two long cherry reading tables with green-shaded brass lamps (each has a pull chain) and spindle-backed oak chairs. By the hearth are a big wool rug in blues and rust, two oxblood leather chaises and the rose loveseat. Across the room are the serpent globe and the bog-oak map table, a tall clock that tells the real time, and three window seats under the forest windows. A rolling ladder runs along the east shelves, hanging lanterns light the well, and floating books drift overhead. Sit near the fire long enough and they come to keep you company. Five books from `books/` lie about the room and can be read.

## The night look (November 28 pass)

At night the room is lit the way the bible describes it: deep dark, pools of lamplight on the tables, and the fire carrying the room. The sky panel and the fill light are turned well down, and the exposure with them. Candelabras stand on the reading tables, church candles run along the mantel and stubs in saucers sit along both galleries and on the window sills. Their flames are sprites, and a few shared lights (`CLUSTER`) do the lighting, so phones keep up.

For realism, the fire and the four reading lamps cast soft shadows. The room doesn't move much, so the shadow maps are drawn once and then again only while the ladder, the bookcase door, the rug corner or the bench lid is moving. Phones get the fire's shadow alone. The cherry tables have a lacquer clearcoat. The fir floor is warmer and waxed. The rug is old wool, faded unevenly, with a knotted pile. At night the north windows catch a faint warm reflection of the room.

Golden hour (G) is unchanged.

## Assets

The shared assets are packed by `tools/bundle_assets.py`, so the page works when opened straight from disk. Run `python3 web/library/tools/bundle_assets.py` from the repo root after changing anything it lists (it needs `npx`, which fetches `@gltf-transform/cli` to shrink the model textures). It writes four files, so each page fetches only what it needs:

- `library-assets.js` (6.6 MB, was 10.7): Poly Haven photo textures (old wood floor, white oak, lacquered cherry, walnut, red leather, castle stone, rose damask, moss velvet, limewash plaster, flagstone, aged brass, cast iron), the small script-made props (candle stubs, inkwell, letter, books, tea things, journal, violets, cocoa), the fonts IM FELL English and Caveat, the founders' rune and the five books.
- `library-sounds.js` (4.5 MB): the recordings, fetched by the library when sound starts. Until they decode, painted stand-ins play.
- `library-restricted-assets.js` (4.5 MB): just the textures, sounds and fonts the Restricted Section uses.
- `library-models.js` (6.5 MB, fetched after the room has drawn): the Poly Haven furniture and objects (the velvet sofa, re-covered in rose damask, an armchair, an ottoman, the brass chandelier, an oil lamp, a shell, spectacles, a compass, ferns in pots, a commode).

Credits and licences are in `assets/CREDITS.md`. If a texture is missing, the page falls back to painted wood grain (`fineWood`).

## Secrets (spoilers)

<details><summary>Nine things to find</summary>

1. On the east side of the second gallery, one book sticks out: pull *A Lamp for Every Window* and the bookcase swings open on the Lantern Nook (bible 5.17).
2. In the nook, lift the bench lid for the initials carved inside, a pair for every lantern. (Light the lanterns too. One of them won't light: it is waiting for two people.)
3. Spin the serpent globe and stop it with a finger. When it lands on Wren's Point, press there: it opens, with a star chart inside.
4. Turn back the corner of the hearthrug and light the blue candle on the mantel: the founders' rune glows in the boards.
5. Whisper a wish into the ear of Ember, the brass fox fire dog, and the fire answers.
6. Look closely along the mantel carving: one wave, near the north end, hides a tiny wren.
7. Run your hand over the scratches at the east end of the second cherry table ("M.K. loves the rain").
8. Elenwë's blue ribbon is caught on the third rung of the rolling ladder.
9. In the nook, take down the book with a flower pressed in it: the little brass key to the restricted section falls out. Take it, and the gate at the east end of the top balcony opens. (The key is remembered in this browser, and passed up the stair as `?key=1`.)

</details>
