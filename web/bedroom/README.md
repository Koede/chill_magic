# A Rainy Evening: the bedroom, in a browser

Your bedroom at Wrenhaven: the round room at the top of Wren Tower, in the rain, with Elenwë and Juniper Wren in it. One page, three.js, no build step.

## Open it

Open `index.html` in a browser. It needs a connection the first time, for the 3D library. Served over http next to the repository's `assets/` folder it also uses the photographed textures, modelled props and recorded sound; opened as a plain file it draws and synthesises its own.

## Controls

| | |
|---|---|
| Walk | W A S D, Shift to hurry |
| Look | Drag, or click the room to hold the mouse |
| Use, talk, move a conversation along | E, Enter or a click |
| Choices | A number key, or W and S then E. Esc backs out |
| Weather | 1 drizzle, 2 rain, 3 storm |
| Hour | T: night, dawn, golden hour |
| Sound | M |
| How finished the picture is | The word at the end of the bottom row: film, clear, light, plain |
| Phone or tablet | Drag the left side to walk, the right side to look, tap the room or the hint to use. Menus and the typing line have a × |

## What you can do

- **Move the room.** Nearly everything folds out of the walls: the bed rolls out, the desk folds down, the tea table rises through the rug, the lanterns come down, the skylight winds open, the shutters close. The four words at the bottom left set the whole room at once.
- **Light it.** Strike a match, touch it to a wick or to the stove.
- **Be greeted.** When you come up through the trapdoor the two of them run over and hug you.
- **Talk to either of them.** Walk up and press E: talk a while, flirt, hold her, kiss her, pat her head, dance, ask her to stay close, or say something of your own. Under "Do something together" are Juniper's tea-leaf fortunes, Elenwë reading aloud, stargazing under the skylight, two small gifts to find and give, and spin the bottle at the tea table.
- **They notice things.** They look up when you come near, react to candles, the stove, storms and the hour, talk to each other, and now and then ask how you are.
- **Get into bed.** They lie one on each side of you and stroke your chest over the quilt. E turns to them: a kiss, slow circles, being held, being tucked in with a lullaby, being read to, sleeping until morning. Rarely, one of them leans up and kisses you unasked.
- **Hearts.** How close you are to each of them grows with what you do and is kept in the browser between visits, with the name you gave.

The line all of this keeps: romantic and flirtatious, never sexual or explicit. They are also written to care about your life outside the tower.

## What is lying about

The room is furnished as if the three of you live in it. None of this needs anything from you; it is there to be noticed.

- **On the walls.** An oil of the tower in the rain over the reading bench, a pressed-fern plate and a star chart, a small ink drawing of a wren in the desk, postcards pinned up, and a crayon drawing of the three of you taped to the cupboard door. A wall clock by the desk shows the time where you are.
- **By the way in.** A cloak, a scarf and an umbrella on a peg rail, and two pairs of boots by the trapdoor.
- **Juniper's side.** Two shelves of tea tins and jars across the back of the stove alcove, herbs drying on a string, copper pans, fire irons, her knitting basket by her cushion, and a pair of slippers warming on the hearth.
- **Elenwë's side.** Her sword leaning in its scabbard by the desk, spectacles by the journal, an hourglass and a small plant on the desk shelf, a pile of books under the little window with a cup left on top.
- **Elsewhere.** A basket of blankets, curtains at the little window, a skirting board, an embroidery over the bed, candle stubs, a matchbox and mugs on the sills.
- **Up on the gallery.** A brass telescope, a globe, a trunk, rolled charts, crates, a quilt over the rail, ivy, and paper stars on threads under the roof.

Everything painted or built in code is there however the page is opened. The small models (stubs, mugs, the carafe, books, postcards) and the scanned cloth for the curtains arrive only when the page is served with the assets folder. The pieces that never move are welded into a few meshes when the page starts, so the room costs about a quarter more drawing than it did bare, not several times more.

## How it is drawn

The room is drawn the way a film camera would see it, in two stages.

- **The lens.** The room is first rendered in real light units, then passed through soft shading in the corners, glow around flames, depth of field (the eye settles on what is in the middle of the view, or on a face in a close moment), a little haze, an exposure that opens in the dark and stops down at dawn, the ACES film curve, a warm grade, a vignette and fine grain.
- **The room's own light.** A small camera in the middle of the room photographs it in all six directions, one direction a frame, and every surface is lit by that picture as well as by the lamps. Plaster takes the fire's colour on the side that faces it; copper, china and the waxed floor show the windows and the flames; skin, hair and cloth catch light along their edges.
- Lamplight falls off by the square of the distance. A small warm light by the lens fills a face that comes close.

**Four looks.** The word at the end of the bottom row steps through them, and the choice is kept for next time.

| Look | What it draws |
|---|---|
| film | Everything, at up to twice the screen's pixels. The default on a desktop |
| clear | No depth of field, smaller shadows. The default on a phone |
| light | Also no corner shading; the fire casts no shadow |
| plain | No film stage at all: the room drawn straight to the screen, as it was before |

A machine that struggles steps down by itself unless you chose the look by hand. If the film cannot be drawn at all (an old graphics card), the page notices and falls back to plain.

Address flags for testing: `?look=0` to `?look=3`, `?nolens`, `?noprobe`, `?quiet` (no greeting, no chatter), `?shot` (no automatic stepping down).

**Sound.** Served beside `web/shared/`, the page uses `soundscape.js` when it is there (the recordings plus the room's own air, its echo, an owl at night, a robin at dawn), and `ambience.js` otherwise. The kit's soundtrack is left off: this room has its own music box.

**What has not been checked.** All of this was tested in a headless browser with software rendering. It has not been seen on a real graphics card or a real phone, and nobody has listened to it.

## The companions pack

`companions.js` holds the written content from `web/shared/companions` (`elenwe.json`, `juniper.json`, `memory.json`, `duo.json`), packed into one script so that the page still opens as a plain file. If the file is missing, the page carries on with the lines written in `index.html` and none of the following happens.

- **More of what they say.** The pack's lines join the page's own for greetings by hour and by time away, the weather, the room, idle remarks, compliments, check-in questions, bed whispers, kisses, hugs, the bottle, Juniper's fortunes and Elenwë's stories. Lines marked for certain hearts are only said at those hearts.
- **Names for you.** Each heart has its own pet names, and the line she says on reaching it comes from the pack.
- **Hearts.** With the pack, hearts come from points: each girl gives at most eight a day, and hearts never fall. An older save keeps the hearts it had.
- **The two of them talking.** An exchange between them, at most one every three to six minutes, never over a scene or a menu, never the same one twice in a visit, never with `?quiet`.
- **More dares.** The pack's dares join spin the bottle. Dares that are a touch (a kiss on the cheek, brow or hand, holding hands, a head on your shoulder, a cuddle, a whisper, a small sway) use the moves the game already has; the rest are spoken. You can pass any dare.
- **Remembering.** What you type is looked over for a few everyday topics (work, school, an exam, a friend, family, a pet, a trip, feeling unwell or low, a hobby, good news). One short note of your own words is kept, and the next time you come up, some hours later, the girl you told asks after it once: it went well, it was rough, or not yet. Notes expire on their own. They are kept in this browser only (`localStorage`, key `wrenhaven.tower`) and are never sent anywhere.
- **Forgetting.** Under "Do something together" is "What you remember about me": hear what is kept, have it forgotten, have everything forgotten (hearts and name too), or ask them not to keep things. Typing "forget what I told you" to either of them opens the same choices.
- **When it is serious.** If what you type sounds like real danger to yourself, she steps out of the story and asks you to reach a person you trust or a crisis line.

To rebuild after the content changes: `node tools/build-companions.mjs ../shared/companions` from this folder. It needs nothing installed.

## Voices and free conversation

On the published page the girls can answer anything you type, in character, and speak their lines aloud. Both come from the host page and ask your permission the first time. Anywhere else they use the lines written in `index.html` and a small babble sound.

## Changing it

Everything is in `index.html`, in labelled sections: materials, the tower room, windows, the bed, candles, the two figures, photographs and models, sound, things your hands can do, company (speech, choices, hearts, walking, scenes, the bed), things to do together, spin the bottle, voices, the companions pack, input, movement, frame. Sizes are in metres. The room is laid out in plan coordinates and turned into the world by `W3`.

## The figures

Each figure is two files, a head (face and hair) and a body (body and clothes), joined onto one skeleton by bone name when the page loads. The skeleton is posed for each of her places (stool, cushion, bed) and for standing, holding and kneeling anywhere; she walks between them, her arms reach by a small two-bone solver, and her face has expressions for speaking, a kiss, a wink, a pout, surprise and a blush.

- Where the models come from and their licences: `CREDITS.md`.
- To rebuild the files: `cd tools && npm install`, then run `build-bedfolk.mjs` as described at the top of that file.
- If the model files are missing, the page falls back to an older hand-made Elenwë beside you in bed, and the companions' scenes are switched off.
