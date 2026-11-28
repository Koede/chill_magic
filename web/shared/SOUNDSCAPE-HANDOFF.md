# Soundscape kit: work in progress (handoff)

Branch `claude/project-thread-t4jiye`, based on PR #4's branch (`claude/project-thread-0hqif2`), which owns `web/shared/ambience.js`.

Done (untested in a browser yet):
- `sfx-synth.js`: shared noise/reverb buffers, ~25 synthesised one-shot VOICES (drip, bubble, pageTurn, clank, chop, bird, owl, frog, chime, ghost ...), `footstep()` on 11 SURFACES, 16 UI sounds.
- `rooms.js`: presets for 27 rooms/courtyards (weather config for ambience.js, fire, REVERBS key, footstep surface, beds, timed events with time-of-day/rain filters).
- `music.js`: Music player + four original pieces (wrenhaven, golden, night, rain), instruments (celesta, musicbox, felt piano, KS harp, strings, flute, bass, lo-fi drums), rests between plays, duck(), offline-friendly `tick(until)`.

Still to do:
1. `soundscape.js`: Soundscape class. Subclass Ambience so it shares one AudioContext (create ctx/master/outside itself, give it a muted roomTone gain). Buses: master -> ambience / music / sfx / ui. Room reverb as two convolvers crossfaded on goTo(). Beds by type: air, hush, simmer, water, fountain, wind, leaves, murmur (live formant chatter voices), hum. Event scheduler (100 ms timer, lookahead) honouring every/when/rain/rainBoost. API: start(), goTo(room,{fade}), setWeather(), setTime(), music auto-pick (rain -> 'rain', golden -> 'golden', dusk/night -> 'night', else 'wrenhaven'; room.music scales it), footstep(), walk(metres), ui(name), sfx(name), setVolumes(), pause()/resume(). Quality 'low' on phones.
2. `soundscape-demo.html`: buttons for every room, weather, time, music piece, footsteps, UI, one-shots; volume sliders. Audio base from `?audio=` or `../../assets/audio/`.
3. `SOUNDSCAPE.md` docs; a row in `assets/CREDITS.md` "Made for this project" (all code-synthesised, no third-party material).
4. Test in headless Chromium (no console errors, audible RMS per room), render preview clips offline, open a draft PR against `claude/project-thread-0hqif2`, tell the coordinator so room threads can adopt it.
