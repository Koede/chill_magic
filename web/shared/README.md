# Shared sound and weather

**For rooms, use `soundscape.js`** (see `SOUNDSCAPE.md`): it adds room beds, one-shot sounds, footsteps, interface sounds and music on top of everything below, and one `goTo('library')` call does the lot. `ambience.js` below is the recorded-weather layer it builds on.

`ambience.js` is the one place every room gets its sound from, so the bedroom, the Attic Loft and the tower rooms all sound like the same castle. It plays the files in `assets/audio/` and mixes them following design bible section 10.

- **Rain strength:** `setRain('off' | 'drizzle' | 'steady' | 'storm')`. All three rain layers crossfade to the matching recordings.
- **Room:** `setRoom('bedroom')`, or `attic`, `tower`, `study`, `library`, `greenhouse`, `corridor`, `cellar`. You can also pass your own `{ roof, windows, fire, walls, sea }`. Roof rain plays only under a roof (`slate` or `glass`). Thick walls muffle and low-pass the outside, and underground almost silences it.
- **Window:** call `setWindowDistance(metres)` every frame. The window patter gets louder as the player walks up to the glass.
- **Fire:** `setFire(0..1)`.
- **Storms:** wind comes in, lightning strikes every 14 to 36 seconds, and thunder follows 3 to 10 seconds after each flash, nearer when the gap is short. Set `amb.onLightning = strength => ...` to flash the room's light.
- **Room tone:** a quiet, warm air layer that sits a touch louder when it isn't raining.
- **One-shots:** `amb.play('candle/match_strike')`. For a random variant, use `amb.play('foley/footstep_fir_', { variants: 4 })`.

```js
import { Ambience } from '../shared/ambience.js';
const amb = new Ambience({ base: '../../assets/audio/' });
button.onclick = () => amb.start();   // browsers only allow sound after a click
amb.setRoom('bedroom');
amb.setRain('storm');
amb.setFire(0.8);
```

Open `ambience-demo.html` through a local server (for example `python3 -m http.server` from the repo root) to try it.

It uses Ogg Vorbis. Chrome, Firefox and Edge play it everywhere. Safari plays it from version 17.4 (macOS 14.4 and iOS 17.4).

# Render kit

`render-kit.js` gives every room the same photoreal or painterly look at a price phones can pay. See [RENDER-KIT.md](RENDER-KIT.md) and open `render-kit-demo.html` for a live room with before and after.
