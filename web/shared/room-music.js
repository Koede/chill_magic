// Room music for pages that make their own sound and do not run the full Soundscape: just the soundtrack, made on the page's
// own AudioContext, with the tune and loudness the room asks for in rooms.js.
//   import { startRoomMusic } from '../shared/room-music.js';
//   const rm = await startRoomMusic(ctx, 'attic', { raining: true, time: 'night' });
//   rm.setOn(false);            // the page's sound button
//   rm.duck(true);              // in-world music is playing: dip the soundtrack
import { Music, PIECES } from './music.js';
import { ROOMS, roomPiece } from './rooms.js';

export async function startRoomMusic(ctx, room, { raining = true, time = 'night', level = 0.6 } = {}) {
  const cfg = ROOMS[room]; if (!cfg) throw new Error('unknown room ' + room);
  const scale = cfg.music ?? 1;
  const bus = ctx.createGain(); bus.gain.value = 0; bus.connect(ctx.destination);
  const music = new Music(ctx, bus, { quality: /Mobi|Android|iPhone/.test(navigator.userAgent) ? 'low' : 'high' });
  const piece = roomPiece(cfg, raining, time);
  let on = true;
  const apply = (secs = 1.5) => { bus.gain.cancelScheduledValues(ctx.currentTime); bus.gain.setTargetAtTime(on && scale > 0 ? level * scale : 0, ctx.currentTime, secs / 3); };
  if (scale > 0 && PIECES[piece]) { music.play(piece, { fade: 5 }); apply(2); }
  return {
    music, piece,
    setOn(v) { on = !!v; apply(0.5); },
    duck(d, o) { music.duck(d, o); },
    stop() { music.stop({ fade: 2 }); },
  };
}
