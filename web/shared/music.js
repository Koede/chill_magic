// Wrenhaven music: four original pieces, played live by small Web Audio instruments.
//
// Nothing is recorded and nothing is borrowed. Melodies and chords are written out below; the
// accompaniment (harp arpeggios, string pads, a lo-fi beat) is generated from the chords, with a
// little seeded randomness so every pass is slightly different. Design bible section 14 asks
// for silence between pieces, so after a piece plays through it rests for a while, then returns.
//
//   'wrenhaven'   "Wrenhaven, Quietly"  the main theme: celesta over strings and harp (F major, 66 bpm)
//   'golden'      "Golden Hour"         a waltz for flute and harp, warm and a little Lydian (D, 84 bpm)
//   'night'       "Lantern Light"       a sparse music-box melody over a low drone (A minor, 54 bpm)
//   'rain'        "Rain on Slate"       lo-fi felt piano, soft brushed beat and vinyl crackle (70 bpm)
//
// Usage:
//   const music = new Music(ctx, destination);
//   music.play('golden', { fade: 4 });     // crossfades from whatever was playing
//   music.stop({ fade: 6 });
//   music.duck(true);                      // in-world music (the gramophone) is playing: dip the soundtrack
//
// Cheap on phones: a handful of oscillators per note, one reverb, notes scheduled one bar at a time.

import { noiseBuffer, reverbImpulse } from './sfx-synth.js';

const mtof = m => 440 * Math.pow(2, (m - 69) / 12);
const NOTE = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };

export function noteToMidi(name) {
  const m = /^([A-G])([#b]?)(-?\d)$/.exec(name);
  if (!m) throw new Error('bad note ' + name);
  return 12 * (+m[3] + 1) + NOTE[m[1]] + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0);
}

const QUALITY = {
  '': [0, 4, 7], m: [0, 3, 7], maj7: [0, 4, 7, 11], m7: [0, 3, 7, 10], 7: [0, 4, 7, 10],
  maj9: [0, 4, 7, 11, 14], m9: [0, 3, 7, 10, 14], 9: [0, 4, 7, 10, 14], 13: [0, 4, 10, 14, 21],
  sus4: [0, 5, 7], sus2: [0, 2, 7], '7sus4': [0, 5, 7, 10], 6: [0, 4, 7, 9], add9: [0, 4, 7, 14],
};

// 'Dmaj7/F#' -> { root: 2, bass: 6, tones: [0, 4, 7, 11] } (pitch classes)
export function parseChord(sym) {
  const m = /^([A-G])([#b]?)([^/]*)(?:\/([A-G])([#b]?))?$/.exec(sym);
  if (!m || !(m[3] in QUALITY)) throw new Error('bad chord ' + sym);
  const pc = (l, a) => (NOTE[l] + (a === '#' ? 1 : a === 'b' ? -1 : 0) + 12) % 12;
  const root = pc(m[1], m[2]);
  return { root, bass: m[4] ? pc(m[4], m[5]) : root, tones: QUALITY[m[3]] };
}

// the chord's notes packed into the octave starting at lo
function voicing(ch, lo) {
  const set = new Set(ch.tones.map(i => { let n = ch.root + i; while (n < lo) n += 12; while (n >= lo + 12) n -= 12; return n; }));
  return [...set].sort((a, b) => a - b);
}
function bassNote(ch, lo = 36) { let n = ch.bass; while (n < lo) n += 12; return n; }

// 'C5:1.5 A4:0.5 r:1' -> [{ beat, midi|null, beats }]
export function parseLine(s) {
  let beat = 0;
  return s.trim().split(/\s+/).filter(Boolean).map(tok => {
    const [n, d] = tok.split(':'); const beats = +d;
    const ev = { beat, midi: n === 'r' ? null : noteToMidi(n), beats }; beat += beats; return ev;
  });
}

// 'Bb:2 C:2' -> [{ sym, beat, beats }]; a bare 'F' fills the bar
function parseChords(s, meter) {
  let beat = 0;
  return s.trim().split(/\s+/).map(tok => {
    const [sym, d] = tok.split(':'); const beats = d ? +d : meter - beat;
    const ev = { chord: parseChord(sym), sym, beat, beats }; beat += beats; return ev;
  });
}

function mulberry(seed) {
  return () => { seed |= 0; seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
}

// ---------- instruments ----------
// Each takes (m, t, midi, dur, vel): m = { ctx, dry, wet, perf }.

function env(g, t, peak, a, tau, rel, relTau = 0.15) {
  g.gain.setValueAtTime(0, t);
  g.gain.linearRampToValueAtTime(peak, t + a);
  if (tau) g.gain.setTargetAtTime(0, t + a, tau);
  if (rel != null) g.gain.setTargetAtTime(0, rel, relTau);
}
function voiceOut(m, level, send = 0.35) {
  const g = m.ctx.createGain(); g.gain.value = level;
  g.connect(m.dry);
  if (m.wet) { const s = m.ctx.createGain(); s.gain.value = send; g.connect(s); s.connect(m.wet); }
  return g;
}
function osc(ctx, type, f, t, stop, detune = 0) {
  const o = ctx.createOscillator(); o.type = type; o.frequency.value = f; o.detune.value = detune;
  o.start(t); o.stop(stop); return o;
}

const KS = new WeakMap();
// Karplus-Strong plucked string, rendered once per note and cached.
function harpBuffer(ctx, midi) {
  let m = KS.get(ctx); if (!m) { m = new Map(); KS.set(ctx, m); }
  if (m.has(midi)) return m.get(midi);
  const sr = ctx.sampleRate, f = mtof(midi);
  const N = Math.max(2, Math.floor(sr / f - 0.5));
  const T60 = Math.max(1, 3.2 - (midi - 48) * 0.06);
  const len = Math.floor(sr * Math.min(3.5, T60 * 1.1));
  const buf = ctx.createBuffer(1, len, sr), d = buf.getChannelData(0);
  const rho = Math.pow(0.001, N / (sr * T60));
  let lp = 0;
  for (let i = 0; i < N && i < len; i++) { lp += 0.35 * ((Math.random() * 2 - 1) - lp); d[i] = lp; }
  for (let i = N; i < len; i++) d[i] = rho * 0.5 * (d[i - N] + (i - N - 1 >= 0 ? d[i - N - 1] : 0));
  let peak = 0; for (let i = 0; i < len; i++) peak = Math.max(peak, Math.abs(d[i]));
  const fade = Math.floor(sr * 0.05);
  for (let i = 0; i < len; i++) d[i] = d[i] / (peak || 1) * 0.6 * (i > len - fade ? (len - i) / fade : 1);
  const out = { buf, rate: f / (sr / (N + 0.5)) };
  m.set(midi, out);
  return out;
}

export const INSTRUMENTS = {
  celesta(m, t, midi, dur, vel) {
    const { ctx } = m, f = mtof(midi), o = voiceOut(m, 0.22 * vel, 0.5);
    const cp = [[1, 1, 1.8], [2, 0.22, 0.5], [3, 0.06, 0.25], [4.2, 0.12, 0.1]];
    (m.perf.quality === 'low' ? cp.slice(0, 3) : cp).forEach(([r, a, d]) => {
      const s = osc(ctx, 'sine', f * r, t, t + d * 4 + 0.1), g = ctx.createGain();
      s.connect(g).connect(o); env(g, t, a, 0.002, d, null);
    });
  },
  musicbox(m, t, midi, dur, vel) {
    const { ctx } = m, f = mtof(midi), o = voiceOut(m, 0.2 * vel, 0.55);
    [[1, 1, 1.3], [3.91, 0.25, 0.3], [8.5, 0.08, 0.1]].forEach(([r, a, d]) => {
      const s = osc(ctx, 'sine', f * r, t, t + d * 4 + 0.1), g = ctx.createGain();
      s.connect(g).connect(o); env(g, t, a, 0.001, d, null);
    });
  },
  piano(m, t, midi, dur, vel) {
    const { ctx } = m, f = mtof(midi), o = voiceOut(m, 0.2 * vel, 0.35);
    const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.Q.value = 0.4;
    lp.frequency.setValueAtTime(700 + vel * 3200, t); lp.frequency.setTargetAtTime(600 + f * 0.8, t, 0.4);
    const g = ctx.createGain(); lp.connect(g).connect(o);
    const tau = Math.max(0.5, 1.6 - (midi - 48) * 0.035);
    env(g, t, 1, 0.004, tau, t + dur, 0.12);
    const stop = t + dur + 0.8;
    const parts = [['triangle', 1, 1, 0], ['triangle', 1, 0.6, 4], ['sine', 2, 0.25, 0], ['sine', 3, 0.08, 0]];
    for (const [type, r, a, det] of m.perf.quality === 'low' ? parts.slice(0, 3) : parts) {   // phones: one partial fewer
      const s = osc(ctx, type, f * r, t, stop, det), sg = ctx.createGain(); sg.gain.value = a;
      if (m.perf.wow) m.perf.wow.connect(s.detune);
      s.connect(sg).connect(lp);
    }
    // the felt hammer
    const n = ctx.createBufferSource(); n.buffer = noiseBuffer(ctx, 'pink');
    const nf = ctx.createBiquadFilter(); nf.type = 'lowpass'; nf.frequency.value = 900;
    const ng = ctx.createGain(); n.connect(nf).connect(ng).connect(o); env(ng, t, 0.12 * vel, 0.002, 0.012, null);
    n.start(t, Math.random() * 4); n.stop(t + 0.08);
  },
  harp(m, t, midi, dur, vel) {
    const { ctx } = m, h = harpBuffer(ctx, midi), o = voiceOut(m, 0.3 * vel, 0.45);
    const s = ctx.createBufferSource(); s.buffer = h.buf; s.playbackRate.value = h.rate;
    const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 2500 + vel * 2500;
    s.connect(lp).connect(o); s.start(t);
  },
  strings(m, t, midi, dur, vel) {
    const { ctx } = m, f = mtof(midi), o = voiceOut(m, 0.06 * vel, 0.6);
    const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 900 + vel * 900; lp.Q.value = 0.5;
    const g = ctx.createGain(); lp.connect(g).connect(o);
    const a = Math.min(1.2, dur * 0.4);
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(1, t + a);
    g.gain.setTargetAtTime(0.75, t + a, 0.6); g.gain.setTargetAtTime(0, t + dur, 0.5);
    const dets = m.perf.quality === 'low' ? [-6, 6] : [-8, 0, 7];
    for (const det of dets) {
      const s = osc(ctx, 'sawtooth', f, t, t + dur + 2.5, det);
      if (m.perf.vibrato) m.perf.vibrato.connect(s.detune);
      s.connect(lp);
    }
  },
  flute(m, t, midi, dur, vel) {
    const { ctx } = m, f = mtof(midi), o = voiceOut(m, 0.16 * vel, 0.5);
    const g = ctx.createGain(); g.connect(o);
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(1, t + 0.07);
    g.gain.setTargetAtTime(0.8, t + 0.07, 0.2); g.gain.setTargetAtTime(0, t + dur, 0.09);
    const vib = osc(ctx, 'sine', 5.1, t, t + dur + 0.6), vg = ctx.createGain();
    vg.gain.setValueAtTime(0, t); vg.gain.linearRampToValueAtTime(0, t + 0.3); vg.gain.linearRampToValueAtTime(12, t + 0.8);
    vib.connect(vg);
    for (const [r, a] of [[1, 1], [2, 0.16], [3, 0.05]]) {
      const s = osc(ctx, 'sine', f * r, t, t + dur + 0.6), sg = ctx.createGain(); sg.gain.value = a;
      vg.connect(s.detune); s.connect(sg).connect(g);
    }
    const n = ctx.createBufferSource(); n.buffer = noiseBuffer(ctx, 'pink');
    const bp = ctx.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = f * 2; bp.Q.value = 1.5;
    const ng = ctx.createGain(); ng.gain.value = 0.12;
    n.connect(bp).connect(ng).connect(g); n.start(t, Math.random() * 4); n.stop(t + dur + 0.6);
  },
  bass(m, t, midi, dur, vel) {
    const { ctx } = m, f = mtof(midi), o = voiceOut(m, 0.3 * vel, 0.1);
    const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 500;
    const g = ctx.createGain(); lp.connect(g).connect(o);
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(1, t + 0.012);
    g.gain.setTargetAtTime(0.55, t + 0.012, 0.3); g.gain.setTargetAtTime(0, t + dur, 0.12);
    osc(ctx, 'sine', f, t, t + dur + 0.8).connect(lp);
    const tri = osc(ctx, 'triangle', f, t, t + dur + 0.8), tg = ctx.createGain(); tg.gain.value = 0.3; tri.connect(tg).connect(lp);
  },
  kick(m, t, _midi, _dur, vel) {
    const { ctx } = m, o = voiceOut(m, 0.4 * vel, 0.05);
    const s = osc(ctx, 'sine', 105, t, t + 0.4); s.frequency.exponentialRampToValueAtTime(42, t + 0.12);
    const g = ctx.createGain(); s.connect(g).connect(o); env(g, t, 1, 0.003, 0.09, null);
  },
  brush(m, t, _midi, _dur, vel) {
    const { ctx } = m, o = voiceOut(m, 0.16 * vel, 0.25);
    const n = ctx.createBufferSource(); n.buffer = noiseBuffer(ctx, 'white');
    const bp = ctx.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 2200; bp.Q.value = 0.5;
    const g = ctx.createGain(); n.connect(bp).connect(g).connect(o); env(g, t, 1, 0.006, 0.05, null);
    n.start(t, Math.random() * 4); n.stop(t + 0.4);
  },
  hat(m, t, _midi, _dur, vel) {
    const { ctx } = m, o = voiceOut(m, 0.05 * vel, 0.1);
    const n = ctx.createBufferSource(); n.buffer = noiseBuffer(ctx, 'white');
    const hp = ctx.createBiquadFilter(); hp.type = 'highpass'; hp.frequency.value = 7000;
    const g = ctx.createGain(); n.connect(hp).connect(g).connect(o); env(g, t, 1, 0.001, 0.012, null);
    n.start(t, Math.random() * 4); n.stop(t + 0.1);
  },
};

// ---------- the pieces ----------

const bar = (chords, melody = '') => ({ chords, melody });

// helpers the accompaniments share
function arpeggio(play, ch, beat, beats, { lo = 48, step = 0.5, pattern = [0, 1, 2, 3, 2, 1], inst = 'harp', vel = 0.4, rng }) {
  const notes = [bassNote(ch, lo - 12), ...voicing(ch, lo), ...voicing(ch, lo + 12)];
  const n = Math.round(beats / step);
  for (let i = 0; i < n; i++) {
    const idx = i === 0 ? 0 : 1 + pattern[(i - 1) % pattern.length];
    play(inst, beat + i * step, notes[Math.min(idx, notes.length - 1)], step * 3, vel * (i === 0 ? 1 : 0.75 + rng() * 0.25));
  }
}
function pad(play, ch, beat, beats, { lo = 55, vel = 0.5, inst = 'strings' } = {}) {
  for (const n of voicing(ch, lo)) play(inst, beat, n, beats, vel);
}

export const PIECES = {
  wrenhaven: {
    title: 'Wrenhaven, Quietly', trim: 0.6, key: 'F major', bpm: 66, meter: 4, repeats: 2,
    bars: [
      bar('F', 'C5:1.5 A4:0.5 F4:1 A4:1'), bar('C/E', 'G4:2 E4:1 G4:1'),
      bar('Dm', 'F4:1.5 E4:0.5 D4:1 A4:1'), bar('Bb', 'F4:3 r:1'),
      bar('F/A', 'A4:1 C5:1 F5:1.5 E5:0.5'), bar('Gm7', 'D5:2 Bb4:1 G4:1'),
      bar('Bbmaj7', 'A4:1.5 Bb4:0.5 C5:1 D5:1'), bar('Csus4:2 C:2', 'C5:3 r:1'),
      bar('F', 'C5:1.5 A4:0.5 F4:1 A4:1'), bar('Am', 'C5:2 E5:1 C5:1'),
      bar('Bb', 'D5:1.5 C5:0.5 Bb4:1 F4:1'), bar('F/A', 'A4:2 C5:1 A4:1'),
      bar('Gm7', 'Bb4:1.5 A4:0.5 G4:1 D5:1'), bar('Dm7', 'C5:1.5 A4:0.5 F4:1 A4:1'),
      bar('Bb:2 C:2', 'G4:2 A4:1 E4:1'), bar('F', 'F4:4'),
    ],
    melody: cycle => (cycle % 2 === 0 ? { inst: 'celesta', shift: 12, vel: 0.9 } : { inst: 'flute', shift: 0, vel: 0.8 }),
    accomp(play, ch, beat, beats, { cycle, rng }) {
      pad(play, ch, beat, beats, { lo: 53, vel: 0.45 });
      play('bass', beat, bassNote(ch, 36), beats, 0.5);
      arpeggio(play, ch, beat, beats, { lo: 53, pattern: [0, 1, 2, 3, 2, 1, 0], vel: 0.3, rng });
      if (cycle % 2 === 1 && rng() < 0.4) play('celesta', beat + 2, voicing(ch, 77)[Math.floor(rng() * 3)], 1, 0.5);
    },
  },

  golden: {
    title: 'Golden Hour', trim: 0.9, key: 'D major (Lydian colour)', bpm: 84, meter: 3, repeats: 2,
    bars: [
      bar('Dmaj7', 'F#5:2 A5:1'), bar('E/D', 'G#5:2 F#5:0.5 E5:0.5'),
      bar('Bm7', 'F#5:1.5 D5:1.5'), bar('Gmaj7', 'B4:3'),
      bar('Dmaj7/F#', 'A4:1 D5:1 F#5:1'), bar('Em7', 'G5:1.5 F#5:0.5 E5:1'),
      bar('Gmaj7', 'D5:1 B4:1 D5:1'), bar('A7sus4:2 A:1', 'E5:2 r:1'),
      bar('Gmaj7', 'B5:2 A5:1'), bar('F#m7', 'A5:1.5 F#5:1.5'),
      bar('Em7', 'G5:1 E5:1 B4:1'), bar('Dmaj7', 'C#5:2 D5:1'),
      bar('Bm7', 'D5:1 F#5:1 A5:1'), bar('E9', 'G#5:2 F#5:1'),
      bar('Gmaj7', 'F#5:1.5 E5:0.5 D5:1'), bar('Asus4:2 A7:1', 'E5:3'),
    ],
    melody: cycle => (cycle % 2 === 0 ? { inst: 'flute', shift: 0, vel: 0.85 } : { inst: 'celesta', shift: 0, vel: 0.8 }),
    accomp(play, ch, beat, beats, { cycle, rng }) {
      arpeggio(play, ch, beat, beats, { lo: 50, pattern: [0, 1, 2, 3, 4, 3], vel: 0.42, rng });
      pad(play, ch, beat, beats, { lo: 57, vel: cycle % 2 ? 0.45 : 0.3 });
      if (cycle % 2 === 1) play('flute', beat, voicing(ch, 62)[0], beats, 0.35);   // a low second voice the second time round
    },
  },

  night: {
    title: 'Lantern Light', trim: 1.1, key: 'A minor', bpm: 54, meter: 4, repeats: 2,
    bars: [
      bar('Am9', 'E5:2 B4:1 C5:1'), bar('Am9', 'A4:4'),
      bar('Fmaj7', 'C5:1 E5:1 A5:2'), bar('Fmaj7', 'G5:2 E5:2'),
      bar('Cmaj7', 'B4:2 C5:1 D5:1'), bar('Cmaj7', 'E5:4'),
      bar('G6', 'D5:1.5 B4:0.5 G4:2'), bar('G6', 'r:4'),
      bar('Dm9', 'F5:2 E5:1 D5:1'), bar('Dm9', 'C5:2 A4:2'),
      bar('Am', 'C5:1 B4:1 A4:2'), bar('Am', 'E4:4'),
      bar('Fmaj7', 'A4:1 C5:1 E5:2'), bar('Fmaj7', 'D5:2 C5:2'),
      bar('E7sus4', 'B4:4'), bar('E7', 'G#4:3 r:1'),
    ],
    melody: cycle => (cycle % 2 === 0 ? { inst: 'musicbox', shift: 12, vel: 0.8 } : { inst: 'flute', shift: 0, vel: 0.7 }),
    accomp(play, ch, beat, beats, { barIndex, rng }) {
      // the drone and pad change only every two bars, with the chord
      if (barIndex % 2 === 0) {
        play('strings', beat, bassNote(ch, 33), beats * 2, 0.5);
        pad(play, ch, beat, beats * 2, { lo: 52, vel: 0.3 });
      }
      // stars: now and then a high note from the A minor pentatonic
      const stars = [81, 84, 86, 88, 91, 93];
      for (let b = 0; b < beats; b++) if (rng() < 0.18) play('celesta', beat + b + (rng() < 0.5 ? 0.5 : 0), stars[Math.floor(rng() * stars.length)], 1, 0.35);
      if (rng() < 0.5) play('harp', beat, bassNote(ch, 45), 2, 0.3);
    },
  },

  rain: {
    title: 'Rain on Slate', trim: 0.7, key: 'C major (jazz colours)', bpm: 70, meter: 4, repeats: 4, swing: 0.08, lofi: true,
    bars: ['Fmaj9', 'Em7', 'Dm9', 'Cmaj9', 'Bbmaj7', 'Am7', 'Dm9', 'G13'].map(c => bar(c)),
    accomp(play, ch, beat, beats, { cycle, barIndex, rng, motif }) {
      // left hand: the chord on one, and again just before three
      const v = voicing(ch, 53);
      for (const n of v) { play('piano', beat, n, 1.5, 0.45); play('piano', beat + 2.5, n, 1.2, 0.32); }
      play('bass', beat, bassNote(ch, 36), 2.3, 0.6);
      play('bass', beat + 2.5, bassNote(ch, 36) + (rng() < 0.3 ? 7 : 0), 1.3, 0.45);
      // a beat comes in from the second time through
      if (cycle >= 1) {
        play('kick', beat, 0, 0, 0.9); play('kick', beat + 2.5, 0, 0, 0.6);
        if (rng() < 0.3) play('kick', beat + 1.75, 0, 0, 0.35);
        play('brush', beat + 1, 0, 0, 0.8); play('brush', beat + 3, 0, 0, 0.8);
        for (let i = 0; i < 8; i++) play('hat', beat + i * 0.5, 0, 0, i % 2 ? 0.5 : 0.8);
      }
      // right hand: a short motif, re-pitched to each chord, resting every other bar or so
      if (barIndex % 2 === 0 || rng() < 0.35) {
        const pool = voicing(ch, 72).concat(voicing(ch, 84)).filter(n => n <= 88);
        for (const [b, step, d] of motif) play('piano', beat + b, pool[Math.min(pool.length - 1, step)], d, 0.4 + rng() * 0.15);
      }
    },
    // a new two-bar rhythm each cycle: [beat, chord-tone step, beats]
    makeMotif(rng) {
      const out = []; let b = rng() < 0.5 ? 0.5 : 1;
      while (b < 3.6) { const d = [0.5, 0.5, 1, 1.5][Math.floor(rng() * 4)]; out.push([b, Math.floor(rng() * 5), d]); b += d + (rng() < 0.3 ? 0.5 : 0); }
      return out;
    },
  },
};

// ---------- the player ----------

export class Music {
  constructor(ctx, destination, { quality = 'high', volume = 0.7, timer = true } = {}) {
    this.ctx = ctx;
    this.quality = quality;
    this.out = ctx.createGain(); this.out.gain.value = volume;
    this.duckGain = ctx.createGain();
    this.duckGain.connect(this.out); this.out.connect(destination);
    this.reverb = ctx.createConvolver();
    this.reverb.buffer = reverbImpulse(ctx, quality === 'low' ? 1.8 : 2.8, 0.45, 0.15);
    const rv = ctx.createGain(); rv.gain.value = 0.55;
    this.reverb.connect(rv).connect(this.duckGain);
    this.perfs = [];
    this.lookahead = 0.6;
    if (timer) this._timer = setInterval(() => this.tick(), 100);
  }

  get current() { const p = this.perfs.find(p => !p.stopAt); return p ? p.name : null; }

  // play('golden', { fade: 4, rest: true }). rest: false loops without the silent gaps.
  play(name, { fade = 4, rest = true, restRange = [35, 80], startIn = 0.1 } = {}) {
    const piece = PIECES[name];
    if (!piece) throw new Error('unknown piece ' + name + ' (try ' + Object.keys(PIECES).join(', ') + ')');
    if (this.current === name) return;
    this.stop({ fade });
    const ctx = this.ctx, t = ctx.currentTime + startIn;
    const gain = ctx.createGain();
    gain.gain.setValueAtTime(0, ctx.currentTime);
    gain.gain.linearRampToValueAtTime(piece.trim || 1, t + fade);   // trim: each piece's own loudness
    gain.connect(this.duckGain);
    const send = ctx.createGain(); send.gain.value = 1; gain.connect(send); send.connect(this.reverb);
    const perf = { name, piece, gain, dry: gain, next: t, barIndex: 0, cycle: 0, rest, restRange,
      rng: mulberry((Math.random() * 1e9) | 0), quality: this.quality, extras: [] };
    perf.bars = piece.bars.map(b => ({ chords: parseChords(b.chords, piece.meter), melody: b.melody ? parseLine(b.melody) : [] }));
    this._decorate(perf, t);
    this.perfs.push(perf);
    this.tick();
  }

  stop({ fade = 4 } = {}) {
    const now = this.ctx.currentTime;
    for (const p of this.perfs) {
      if (p.stopAt) continue;
      p.stopAt = now + fade;
      p.gain.gain.cancelScheduledValues(now);
      p.gain.gain.setValueAtTime(p.gain.gain.value, now);
      p.gain.gain.linearRampToValueAtTime(0, now + fade);
    }
  }

  // dip under in-world music (the gramophone, the self-playing harp)
  duck(on = true, { amount = 0.2, fade = 1.5 } = {}) {
    const now = this.ctx.currentTime, g = this.duckGain.gain;
    g.cancelScheduledValues(now); g.setValueAtTime(g.value, now); g.linearRampToValueAtTime(on ? amount : 1, now + fade);
  }

  setVolume(v, fade = 0.5) {
    const now = this.ctx.currentTime, g = this.out.gain;
    g.cancelScheduledValues(now); g.setValueAtTime(g.value, now); g.linearRampToValueAtTime(v, now + fade);
  }

  dispose() { clearInterval(this._timer); this.stop({ fade: 0.5 }); }

  // Schedules every bar that starts before `until`. Runs on a timer; call it yourself to render offline.
  tick(until = this.ctx.currentTime + (typeof document !== 'undefined' && document.hidden ? 2.5 : this.lookahead)) {
    const now = this.ctx.currentTime;
    for (const p of this.perfs) {
      let guard = 0;
      while (p.next < until && guard++ < 64) {
        if (p.stopAt && p.next >= p.stopAt) { p.done = true; break; }
        if (p.restUntil) {
          if (p.next < p.restUntil) { p.next = p.restUntil; continue; }
          p.restUntil = 0; p.rng = mulberry((p.rng() * 1e9) | 0); this._decorate(p, p.next);
        }
        if (p.next < now - 0.05) p.next = now + 0.05;      // the tab slept: skip ahead rather than pile up
        this._scheduleBar(p, p.next);
        p.next += p.piece.meter * 60 / p.piece.bpm;
        if (++p.barIndex >= p.bars.length) {
          p.barIndex = 0;
          if (++p.cycle >= p.piece.repeats) {
            p.cycle = 0;
            if (p.rest) { p.restUntil = p.next + 4 + p.restRange[0] + p.rng() * (p.restRange[1] - p.restRange[0]); this._undecorate(p, p.next + 4); }
          }
          if (p.piece.makeMotif) p.motif = p.piece.makeMotif(p.rng);
        }
      }
    }
    for (const p of this.perfs) if (p.stopAt && now > p.stopAt + 0.5) { p.done = true; this._undecorate(p, now); }
    this.perfs = this.perfs.filter(p => !(p.done && now > (p.stopAt || 0) + 6 && (p.gain.disconnect(), true)));
  }

  // per-cycle extras: vibrato for the strings, tape wow and vinyl crackle for the lo-fi piece
  _decorate(p, t) {
    const ctx = this.ctx;
    const vib = ctx.createOscillator(); vib.frequency.value = 4.8; const vg = ctx.createGain(); vg.gain.value = 6;
    vib.connect(vg); vib.start(t); p.vibrato = vg; p.extras.push(vib);
    if (p.piece.makeMotif) p.motif = p.piece.makeMotif(p.rng);
    if (p.piece.lofi) {
      const w = ctx.createOscillator(); w.frequency.value = 0.45; const wg = ctx.createGain(); wg.gain.value = 7;
      w.connect(wg); w.start(t); p.wow = wg; p.extras.push(w);
      const c = ctx.createBufferSource(); c.buffer = crackleBuffer(ctx); c.loop = true;
      const cg = ctx.createGain(); cg.gain.value = 0;
      cg.gain.setValueAtTime(0, t); cg.gain.linearRampToValueAtTime(0.5, t + 2);
      c.connect(cg).connect(p.gain); c.start(t); p.extras.push(c);
    }
  }
  _undecorate(p, t) { for (const x of p.extras) { try { x.stop(t); } catch (e) {} } p.extras = []; p.wow = p.vibrato = null; }

  _scheduleBar(p, t0) {
    const { piece } = p, spb = 60 / piece.bpm, b = p.bars[p.barIndex];
    const m = { ctx: this.ctx, dry: p.dry, wet: null, perf: p };
    // sends: everything goes to the reverb through the performance gain, so fades carry the tail too
    const play = (inst, beat, midi, beats, vel) => {
      let bt = beat;
      if (piece.swing && Math.abs((beat % 1) - 0.5) < 1e-6) bt += piece.swing;
      const t = t0 + bt * spb + (p.rng() - 0.5) * 0.012;
      INSTRUMENTS[inst](m, Math.max(t, this.ctx.currentTime), midi, beats * spb, Math.min(1, vel * (0.92 + p.rng() * 0.16)));
    };
    for (const c of b.chords) piece.accomp(play, c.chord, c.beat, c.beats, { cycle: p.cycle, barIndex: p.barIndex, rng: p.rng, motif: p.motif || [] });
    if (piece.melody && b.melody.length) {
      const mv = piece.melody(p.cycle);
      for (const n of b.melody) if (n.midi != null) play(mv.inst, n.beat, n.midi + mv.shift, n.beats * 0.95, mv.vel);
    }
  }
}

const CRACKLE = new WeakMap();
function crackleBuffer(ctx) {
  if (CRACKLE.has(ctx)) return CRACKLE.get(ctx);
  const sr = ctx.sampleRate, len = sr * 7, buf = ctx.createBuffer(1, len, sr), d = buf.getChannelData(0);
  let hiss = 0;
  for (let i = 0; i < len; i++) { hiss += 0.3 * ((Math.random() * 2 - 1) - hiss); d[i] = hiss * 0.012; }
  for (let k = 0; k < 90; k++) {           // the pops and ticks of an old record
    const at = Math.floor(Math.random() * (len - 200)), a = (Math.random() < 0.15 ? 0.35 : 0.1) * (Math.random() < 0.5 ? -1 : 1);
    for (let j = 0; j < 40; j++) d[at + j] += a * Math.exp(-j / 6) * (j % 2 ? -0.6 : 1);
  }
  CRACKLE.set(ctx, buf);
  return buf;
}
