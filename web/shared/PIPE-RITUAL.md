# Pipe ritual (`pipe-ritual.js`)

The whole pipe, step by step, as one classic script any three.js room can call. It follows design bible "The pipe": magical herbal blends, smoke in shapes and colours, and Elenwë coughs every time. The herb is fictional and magical, the helpers are adults, and the scene stays cozy.

Try it: serve the repo root and open `web/shared/pipe-ritual-demo.html`, or sit through the wash in the Lantern Bath (`web/bathhouse/`), where it follows the tea.

## The steps

1. **Pick a plant.** Six pots. Hover for the name, blend and effect. Drag a sprig into the grinder (or click the plant, then the grinder). A second, different or same, plant makes a mixed bowl.
2. **Grind.** Drag in circles round the grinder to turn the crank.
3. **Take the ground herb out.** Drag two pinches to the pipe bowl.
4. **Pack it.** Hold your thumb on the bowl: three presses.
5. **Match.** Take one from the box, swipe it along the box to strike it.
6. **Light.** The pipe comes up to your mouth. Bring the flame to the bowl and hold the button to draw until the ember catches. A match burns about 14 seconds; another is always there.
7. **Lie back and smoke.** Hold to draw (you look down at the glowing bowl), let go to breathe out (you look back up). Move to aim. A deep breath (past the mark on the meter) makes the plant's shape, a quick puff makes a ring, holding far too long makes you cough. Tap a shape, a firefly or a bubble to pop it. Sweep the pointer through smoke to scatter it. About ten draws to a bowl, then pack another or set it down.

Helpers: one of them can take **one** prep step per bowl (the first offers to grind, the second to strike the match). Lying back, one holds the pipe for you; the pills pass it to the other, offer either of them a turn (her hand brings the stem to her lips, the ember brightens while she draws, then she breathes out: Elenwë coughs, the other blows a neat ring), or let you hold it yourself. Your arms are never drawn while lying back.

Keyboard: 1 to 6 pick a plant, Enter closes the grinder, Space (or E) does or holds the current step, Esc sets everything down. No fail states anywhere.

## Plants

| Plant | Blend | Smoke | Shapes | Also |
| --- | --- | --- | --- | --- |
| Moth orchid | Lavender-moss | violet | fluttering moths | smoke lingers, everything drifts slower |
| Hearthroot | Sage-and-ember | gold | a flame and stars | 14 draws to a bowl, warm room glow |
| Cloudmint | Cloudmint | pale blue | a cloud that drizzles | bubbles, deeper breaths, never a cough |
| Firefly fern | Firefly | amber | fireflies | each one chimes when tapped |
| Duskrose | Duskrose | rose | hearts and falling petals | |
| Starthistle | Starthistle | deep blue | a constellation | the view dims, the stars rise and stay a while |

Each blend also has its own chord (a soft drone that rises as you smoke, and the notes shapes chime in), a tint at the edge of the view and a coloured light. Plant models are the CC0 Poly Haven scans already in `web/assets/bulk-nature/`; the pipe and matchbox are `assets/props/`. The grinder, pots, tray and thumb are built in code. Each plant also has its own built shape, shown until its scan loads and kept if the scans cannot load (for example when the page is opened from disk), so the six pots never look alike.

## Calling it

```js
// any room
const ritual = PipeRitual.create(THREE, { scene, camera, dom: renderer.domElement, at: { x, y, z, yaw } });
ritual.update(dt);   // every frame, after the room places the camera, before render
ritual.start();      // ritual.stop() sets it down and gives the camera back

// Wing kit room: wires update, the "sit down to the herb tray" prompt, notes, sound and the walk lock
PipeRitual.forWing(E, { at: { x, y, z, yaw }, parent: roomGroup });

// a room that hands over mid-scene (the Lantern Bath does this after the tea)
PipeRitual.start({ E, FOLK, hands, hold, say, V, seat, sc, you, done });
```

`at` is the tray top (y is its height; a low table is built under it unless `table: false`), `yaw` turns the set so its near side faces the player. `ritual.group` is the still set (no lights, no shadow casters, so `ViewStream` can cull it as a zone); `ritual.live` and `ritual.fx` move or glow and are flagged `noStream`.

Options: `companions` (two at most: `{ id, name, side: -1 | 1, color, helps: 'grind' | 'match', mouth(outVector3) }`, where `mouth` puts her lips' world position in the vector, default Elenwë and Wynn; lines come from `PipeRitual.LINES[id]`), `seat` and `lie` (`{ pos: [x, y, z], yaw, pitch }` views), `say(companion, text)`, `note(text, small)`, `sfx(name, opts)`, `soundOn()`, `woodMaterial`, `clothMaterial`, `playerSkin`, `models: false` (no downloads; simple stand-ins), `charm: false` (no hover glints round a held pipe).

Hooks: `onStart`, `onEnd`, `onStep(step)`, `onHelp(companion, 'grind' | 'match')`, `onHold(companion | null, worldPoint, drawAmount)` every frame while smoking (put her hand there), `onOffer(companion, herb)`, `onPuff(companion, 'reach' | 'draw' | 'out' | 'cough' | 'done')`, `onPop(kind, herb)`, and `onEffect({ level, herbs, color, dim, warm, bubbles })` whenever the mood level moves, for a room that wants to tint its own lamps or bubbles.

`PipeRitual.start(ctx)` takes Elenwë plus whichever other figure is in `ctx.FOLK` as the second helper, so the room decides who is on the other stool.

QA: `ritual.state()`, `ritual.where('pot0' … 'pot5' | 'grinder' | 'bowl' | 'matchbox')` gives screen pixels, and `ritual.act` does any step without the pointer.
