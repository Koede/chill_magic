# Wrenhaven soundscape kit

One object that gives every room its sound, weather and music. Everything except the recorded rain, wind, thunder and fire in `assets/audio/` is **made in code** (Web Audio API, no samples), so it costs nothing to download and sounds the same everywhere.

Try it: from the repo root run `python3 -m http.server`, then open `web/shared/soundscape-demo.html`. It has a button for every room, weather, time of day, music piece, footstep surface, interface sound and one-shot, plus volume sliders and a level meter.

## Using it in a room page

```js
import { Soundscape } from '../shared/soundscape.js';

const ss = new Soundscape({ base: '../../assets/audio/' });
startButton.onclick = async () => {          // browsers only allow sound after a click or tap
  await ss.start();
  ss.goTo('kitchen');                         // see the room list below
  ss.setWeather('steady');                    // 'off' | 'drizzle' | 'steady' | 'storm'
  ss.setTime('golden');                       // 'dawn' | 'day' | 'golden' | 'dusk' | 'night'
};

// every frame
ss.walk(metresMovedThisFrame, { running });  // footsteps on the room's floor, in step with movement
ss.setWindowDistance(metresToNearestWindow); // the window patter swells as you approach the glass

// events
ss.ui('open');            // interface sounds
ss.sfx('pageTurn');       // a one-shot, e.g. when the player turns a page
ss.onLightning = strength => flashTheRoom(strength);
```

`goTo()` crossfades everything at once: the room's beds, its echo, the recorded rain and fire, and the music. `goTo('library', { fade: 5 })` takes longer. Calling it before `start()` just remembers the room.

## API

| Call | What it does |
| --- | --- |
| `new Soundscape({ base, volume, quality, music, time, weather })` | `base`: the `assets/audio/` folder. `quality`: `'high'` or `'low'` (chosen for you: phones get `'low'`). `music: false` turns the soundtrack off. |
| `await start()` | Creates the audio context. Call from a click or tap. |
| `goTo(room, { fade })` | Move to a room. `ss.rooms` lists the keys; `ss.roomInfo` is the current preset. |
| `setWeather(level)` | Outside weather. Rooms that are always raining (`rainroom`) ignore it. |
| `setTime(t)` | Changes which events fire (owls at night, birds by day) and which music plays. |
| `setMusic(mode)` | `'auto'` (default), `'off'`, or a piece: `wrenhaven`, `golden`, `night`, `rain`. |
| `walk(metres, { running })` | Plays a step every 0.72 m (1.1 m running). Call every frame. |
| `footstep({ surface, weight })` | One step. |
| `setSurface(name)` | Override the room's floor (`null` to go back to it). Surfaces: `ss.surfaceNames`. |
| `ui(name)` / `sfx(name, opts)` | Interface sounds (`ss.uiNames`) and one-shot voices (`ss.sfxNames`). `sfx` options are `level`, `pan`, `wet` (echo) and per-voice ones such as `pitch`. |
| `setVolumes({ master, ambience, music, sfx, ui })` | Each 0 to 1.5. Leave out what you don't change. |
| `setFire(0..1)`, `setWindowDistance(m)`, `lightning(strength)` | From `ambience.js`, which `Soundscape` extends. |
| `music.duck(true)` | Dip the soundtrack under in-world music (the gramophone, the self-playing harp). `duck(false)` brings it back. |
| `pause()` / `resume()` | Suspend the whole audio context (when the game's menu opens). |
| `level()` | Current loudness 0..1 for a meter. |
| `onRoom = (key, preset) => ...` | Called after each `goTo()`. |

## How a room is described

Every room is one entry in `rooms.js` (`ROOMS`). Change a preset there and every page that uses the kit picks it up. A preset says:

- **weather**: how the outside reaches the room (roof, windows, walls, hearth, sea), passed to `ambience.js`
- **fire**: starting fire level
- **reverb**: one of `dead snug room stone hall atrium vault cavern glass open outdoors`
- **surface**: the footstep floor (`fir flagstone basalt marble rug moss grass gravel wetstone metal puddle`)
- **beds**: continuous layers, each `{ type, level, when? }`. Types: `air` (room tone), `hush`, `simmer` (a pot), `water`, `fountain`, `wind`, `leaves`, `murmur` (distant conversation, made live from vowel filters), `hum`
- **events**: sounds that recur at random, `{ v: voice, every: [min, max] seconds, level, when?, rain?, rainBoost?, opts? }`. `when` limits them to times of day, `rain` to rain levels, and `rainBoost` makes them more frequent when it is raining
- **music**: a scale for the soundtrack in that room (`0` is silence, as in the catacomb)

### Rooms

| Key | Room | Floor |
| --- | --- | --- |
| `bedroom` | Your Bedroom | Third |
| `attic` | The Attic Loft | Above the bedroom |
| `study` | The Study | Second |
| `rainroom` | The Rain Room | Nowhere (pocket room) |
| `library` | The Library | Ground to third |
| `lanternnook` | The Lantern Nook | Behind the library, second floor |
| `catacomb` | The Catacomb Reading Chamber | Below 2 |
| `entrance` | The Entrance Hall | Ground |
| `dining` | The Grand Dining Hall | Ground |
| `alcove` | The Candlelit Alcove | Ground |
| `kitchen` | The Kitchen and Pantry | Ground |
| `herbology` | The Herbology and Alchemy Classroom | Ground |
| `charms` | The Charms and Divination Classroom | Second |
| `baths` | The Baths | Second |
| `cellar` | The Wine Cellar | Below 1 |
| `archive` | The Dungeon Archive | Below 2 |
| `tower` | Wren Tower room | Tower top |
| `stairwell` | Tower stairwell | Towers |
| `potionlab` | The Potion Lab | West Tower, lower |
| `greenhouse` | The Greenhouse | West Tower, top |
| `observatory` | The Observatory | East Tower, top |
| `fountain` | The Fountain Court | Grounds |
| `treecourt` | The Tree Court | Grounds |
| `garden` | The Overgrown Garden | Grounds |
| `corridor` | Corridors | Any |
Voices for `sfx()`: `drip bubble pageTurn pageRiffle bookClose quill clank clink chop sizzle candlePop creak clock splash scrape keys distantSteps gust bird owl frog chime ghost thud stir`. Interface sounds for `ui()`: `hover click open close confirm cancel error notify page write pickup putdown spell secret warm journal`.

### Music

Four original pieces, written as chords and melody in `music.js` and played live by synthesised instruments (celesta, music box, felt piano, plucked harp, strings, flute, bass, lo-fi drums). They rest for 35 to 80 seconds between plays so the castle isn't wallpapered. Each one is slightly different every time (the harp patterns and ornaments are randomised).

| Piece | Plays when | Feel |
| --- | --- | --- |
| `wrenhaven` "Wrenhaven, Quietly" | day and dawn | F major, 66 bpm, celesta and flute over harp |
| `golden` "Golden Hour" | golden hour | D major with a lydian lift, 84 bpm in three |
| `night` "Lantern Light" | dusk and night | A minor, 54 bpm, music box and soft strings |
| `rain` "Rain on Slate" | any rain | jazzy lo-fi: felt piano, brushes and vinyl crackle |

Add a piece by adding an entry to `PIECES` in `music.js`; `setMusic` and the demo pick it up.

## Performance

- Phones get `quality: 'low'`: shorter echoes, fewer conversation voices, fewer partials per note. Force it with `?quality=low` on the demo page or `new Soundscape({ quality: 'low' })`.
- The scheduler wakes every 100 ms (150 ms on low). Hidden tabs look further ahead so nothing is missed, and a tab that slept does not fire a backlog of events.
- Echo impulses and noise buffers are made once per context and cached. The interface echo is only built the first time `ui()` is used.
- Output goes through a gentle limiter, so a storm plus music plus a hug never clips.

## Testing and previews

`ss.tick(now)` and `ss.music.tick(until)` can be driven by hand with `new Soundscape({ ctx: new OfflineAudioContext(...), timer: false })`, which is how the preview clips were rendered.

## Files

| File | What |
| --- | --- |
| `soundscape.js` | The `Soundscape` class (this document) |
| `rooms.js` | Presets for all rooms, courtyards, the garden and corridors |
| `sfx-synth.js` | One-shot voices, footsteps, interface sounds, shared noise and echo buffers |
| `music.js` | The player and the four pieces |
| `ambience.js` | Recorded rain, wind, thunder, fire and sea (the base class) |
| `soundscape-demo.html` | Listening page |
