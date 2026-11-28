// Wrenhaven sound kit: sounds made in code.
//
// Every sound here is synthesised on the spot with the Web Audio API from noise, sine waves and
// filters. There are no samples and nothing to download, so it costs nothing on a phone.
//
// Three families:
//   VOICES     one-shot ambience sounds (drips, page turns, pot lids, birds, creaks ...)
//   footstep() footsteps on eleven surfaces
//   UI         interface and interaction sounds (click, open, pick up, spell, secret ...)
//
// Every voice has the same shape:  VOICES.drip(kit, time, options)
//   kit  = { ctx, dry, wet }  where dry is the bus to play into and wet (optional) a reverb send
//   time = AudioContext time to start at (use ctx.currentTime for "now")
// Options always include pan (-1..1), level (0..1+) and wet (reverb send, 0..1).

// ---------- shared buffers ----------

const NOISE = new WeakMap();

// Stereo noise buffers, made once per AudioContext and shared by every sound.
// kind: 'white' | 'pink' | 'brown'
export function noiseBuffer(ctx, kind = 'white') {
  let m = NOISE.get(ctx);
  if (!m) { m = {}; NOISE.set(ctx, m); }
  if (m[kind]) return m[kind];
  const secs = 5, len = Math.floor(ctx.sampleRate * secs);
  const buf = ctx.createBuffer(2, len, ctx.sampleRate);
  for (let ch = 0; ch < 2; ch++) {
    const d = buf.getChannelData(ch);
    let b0 = 0, b1 = 0, b2 = 0, b3 = 0, b4 = 0, b5 = 0, b6 = 0, last = 0;
    for (let i = 0; i < len; i++) {
      const w = Math.random() * 2 - 1;
      if (kind === 'white') d[i] = w * 0.5;
      else if (kind === 'pink') {          // Paul Kellet's pink filter
        b0 = 0.99886 * b0 + w * 0.0555179; b1 = 0.99332 * b1 + w * 0.0750759;
        b2 = 0.969 * b2 + w * 0.153852;    b3 = 0.8665 * b3 + w * 0.3104856;
        b4 = 0.55 * b4 + w * 0.5329522;    b5 = -0.7616 * b5 - w * 0.016898;
        d[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.11; b6 = w * 0.115926;
      } else { last = (last + 0.02 * w) / 1.02; d[i] = last * 3.5; }
    }
    // blend the ends so the loop never clicks
    const x = Math.floor(ctx.sampleRate * 0.25);
    for (let i = 0; i < x; i++) { const f = i / x; d[i] = d[i] * f + d[len - x + i] * (1 - f); }
  }
  m[kind] = buf;
  return buf;
}

// A looping noise source, started at a random point so two layers never line up.
export function noiseSource(ctx, kind = 'white', t = ctx.currentTime) {
  const s = ctx.createBufferSource();
  s.buffer = noiseBuffer(ctx, kind); s.loop = true;
  s.start(t, Math.random() * 4);
  return s;
}

// A room reverb impulse: decorrelated stereo noise, decaying, and darker as it decays.
// secs: decay time; tone: 0 dark .. 1 bright; early: strength of early reflections (0..1)
const IRS = new WeakMap();
export function reverbImpulse(ctx, secs = 1.5, tone = 0.5, early = 0.4) {
  let m = IRS.get(ctx);
  if (!m) { m = new Map(); IRS.set(ctx, m); }
  const key = secs + '|' + tone + '|' + early;
  if (m.has(key)) return m.get(key);
  const sr = ctx.sampleRate, len = Math.max(1, Math.floor(sr * secs * 1.1));
  const buf = ctx.createBuffer(2, len, sr);
  for (let ch = 0; ch < 2; ch++) {
    const d = buf.getChannelData(ch);
    let lp = 0;
    for (let i = 0; i < len; i++) {
      const t = i / sr, k = t / secs;
      const env = Math.pow(0.001, k);             // -60 dB at secs
      // the tail loses its top end over time, like real rooms
      const a = 0.12 + 0.85 * tone * (1 - Math.min(1, k * 0.9));
      lp += a * ((Math.random() * 2 - 1) - lp);
      d[i] = lp * env * (t < 0.004 ? t / 0.004 : 1);
    }
    // a handful of early reflections off nearby walls
    for (let r = 0; r < 8; r++) {
      const at = Math.floor(sr * (0.007 + Math.random() * 0.045 * Math.min(2, secs)));
      if (at < len) d[at] += (Math.random() < 0.5 ? -1 : 1) * early * (0.6 - r * 0.06);
    }
  }
  m.set(key, buf);
  return buf;
}

// ---------- tiny helpers ----------

const rand = (a, b) => a + Math.random() * (b - a);
const pick = a => a[Math.floor(Math.random() * a.length)];

// A per-sound output: level -> pan -> dry bus, plus a reverb send.
function out(kit, { pan = 0, level = 1, wet = 0.3 } = {}) {
  const { ctx } = kit;
  const g = ctx.createGain(); g.gain.value = level;
  let n = g;
  if (ctx.createStereoPanner && pan) { const p = ctx.createStereoPanner(); p.pan.value = Math.max(-1, Math.min(1, pan)); g.connect(p); n = p; }
  n.connect(kit.dry);
  if (kit.wet && wet > 0) { const s = ctx.createGain(); s.gain.value = wet; n.connect(s); s.connect(kit.wet); }
  return g;
}

// attack-decay envelope on a gain param
function ad(param, t, peak, a, d) {
  param.setValueAtTime(0, t);
  param.linearRampToValueAtTime(peak, t + a);
  param.setTargetAtTime(0, t + a, d / 4);
}

function osc(ctx, type, f, t, stop) {
  const o = ctx.createOscillator(); o.type = type; o.frequency.setValueAtTime(f, t);
  o.start(t); o.stop(stop); return o;
}

function filt(ctx, type, f, Q = 0.7) {
  const b = ctx.createBiquadFilter(); b.type = type; b.frequency.value = f; b.Q.value = Q; return b;
}

// a short burst of filtered noise; returns the gain so callers can shape it
function burst(kit, dest, t, { kind = 'white', type = 'bandpass', f = 2000, Q = 0.8, peak = 1, a = 0.002, d = 0.05, dur } = {}) {
  const { ctx } = kit;
  const s = ctx.createBufferSource(); s.buffer = noiseBuffer(ctx, kind);
  const b = filt(ctx, type, f, Q);
  const g = ctx.createGain();
  s.connect(b).connect(g).connect(dest);
  ad(g.gain, t, peak, a, d);
  s.start(t, Math.random() * 4); s.stop(t + (dur || a + d * 1.6 + 0.02));
  return { g, b, s };
}

// a decaying sine partial (bells, metal, glass)
function partial(kit, dest, t, f, peak, decay, { type = 'sine', a = 0.001 } = {}) {
  const { ctx } = kit;
  if (f > ctx.sampleRate * 0.45) return;      // above the audible range anyway, and would alias
  const o = osc(ctx, type, f, t, t + a + decay * 1.8 + 0.05);
  const g = ctx.createGain(); o.connect(g).connect(dest);
  ad(g.gain, t, peak, a, decay);
  return o;
}

// ---------- ambience voices ----------

export const VOICES = {
  // a water drop into a pool: the little rising "plink"
  drip(kit, t, { pan = rand(-0.7, 0.7), level = 0.5, wet = 0.6, pitch = rand(900, 2100) } = {}) {
    const { ctx } = kit, o = out(kit, { pan, level, wet });
    const s = osc(ctx, 'sine', pitch * 0.7, t, t + 0.12);
    s.frequency.exponentialRampToValueAtTime(pitch * 1.5, t + 0.045);
    const g = ctx.createGain(); s.connect(g).connect(o);
    ad(g.gain, t, 0.5, 0.002, 0.05);
    burst(kit, o, t, { f: 5000, Q: 1, peak: 0.08, d: 0.006 });
  },

  // a bubble breaking the surface: simmering pot, cauldron, bath bubbles
  bubble(kit, t, { pan = rand(-0.4, 0.4), level = 0.35, wet = 0.3, pitch = rand(180, 520), big = false } = {}) {
    const { ctx } = kit, o = out(kit, { pan, level, wet });
    const dur = big ? 0.16 : 0.07;
    const s = osc(ctx, 'sine', pitch, t, t + dur + 0.1);
    s.frequency.exponentialRampToValueAtTime(pitch * (big ? 2.4 : 1.8), t + dur);
    const g = ctx.createGain(); s.connect(g).connect(o);
    ad(g.gain, t, 0.6, 0.004, dur);
    if (big) burst(kit, o, t + dur * 0.8, { kind: 'pink', f: 700, Q: 1.2, peak: 0.25, d: 0.06 });
  },

  // turning one page: a swish whose colour falls, a few paper crinkles, a soft flap at the end
  pageTurn(kit, t, { pan = rand(-0.5, 0.5), level = 0.45, wet = 0.25, dur = rand(0.28, 0.5) } = {}) {
    const { ctx } = kit, o = out(kit, { pan, level, wet });
    const sw = burst(kit, o, t, { f: 3200, Q: 0.6, peak: 0.55, a: dur * 0.45, d: dur * 0.5, dur: dur + 0.15 });
    sw.b.frequency.setValueAtTime(3200, t);
    sw.b.frequency.exponentialRampToValueAtTime(900, t + dur);
    for (let i = 0; i < 5; i++) burst(kit, o, t + rand(0.02, dur), { f: rand(3500, 6500), Q: 2, peak: rand(0.15, 0.4), d: 0.008 });
    burst(kit, o, t + dur, { kind: 'pink', type: 'lowpass', f: 600, peak: 0.6, a: 0.004, d: 0.04 });
  },

  // riffling through a book: lots of quick small pages
  pageRiffle(kit, t, opts = {}) {
    const n = 7 + Math.floor(Math.random() * 6);
    for (let i = 0; i < n; i++) VOICES.pageTurn(kit, t + i * rand(0.05, 0.08), { ...opts, level: (opts.level ?? 0.4) * rand(0.5, 0.9), dur: rand(0.06, 0.12) });
  },

  // a book being closed or set down on a table
  bookClose(kit, t, { pan = rand(-0.5, 0.5), level = 0.6, wet = 0.35 } = {}) {
    const { ctx } = kit, o = out(kit, { pan, level, wet });
    const s = osc(ctx, 'sine', 130, t, t + 0.25);
    s.frequency.exponentialRampToValueAtTime(55, t + 0.12);
    const g = ctx.createGain(); s.connect(g).connect(o); ad(g.gain, t, 0.7, 0.002, 0.08);
    burst(kit, o, t, { kind: 'pink', type: 'lowpass', f: 900, peak: 0.8, d: 0.06 });
    burst(kit, o, t - 0.03, { f: 2500, Q: 0.5, peak: 0.12, a: 0.025, d: 0.02 });   // the air pushed out
  },

  // a quill scratching across paper, in strokes
  quill(kit, t, { pan = rand(-0.4, 0.4), level = 0.25, wet = 0.15, strokes = 3 + Math.floor(Math.random() * 5) } = {}) {
    let at = t;
    for (let i = 0; i < strokes; i++) {
      const d = rand(0.08, 0.25);
      const o = out(kit, { pan, level: level * rand(0.6, 1), wet });
      const b = burst(kit, o, at, { f: rand(3500, 6000), Q: 3, peak: 0.6, a: 0.02, d, dur: d + 0.05 });
      b.b.frequency.linearRampToValueAtTime(rand(3000, 6500), at + d);
      at += d + rand(0.03, 0.18);
    }
  },

  // metal: a pot lid, a ladle against a pan (inharmonic partials)
  clank(kit, t, { pan = rand(-0.7, 0.7), level = 0.35, wet = 0.35, pitch = rand(280, 620), ring = rand(0.4, 1.2) } = {}) {
    const o = out(kit, { pan, level, wet });
    [[1, 1], [2.32, 0.6], [4.25, 0.4], [6.63, 0.25], [9.38, 0.15]].forEach(([r, a], i) =>
      partial(kit, o, t, pitch * r * rand(0.99, 1.01), a * 0.35, ring / (1 + i * 0.6)));
    burst(kit, o, t, { f: 3000, Q: 0.6, peak: 0.5, d: 0.015 });
  },

  // china or glass: a cup on a saucer, cutlery on a plate, glassware in the potion lab
  clink(kit, t, { pan = rand(-0.6, 0.6), level = 0.3, wet = 0.3, pitch = rand(1800, 3200), glass = false } = {}) {
    const o = out(kit, { pan, level, wet });
    const ring = glass ? 0.6 : 0.18;
    [[1, 1], [2.71, 0.5], [5.13, 0.3]].forEach(([r, a], i) => partial(kit, o, t, pitch * r, a * 0.3, ring / (1 + i)));
    burst(kit, o, t, { f: 6000, Q: 1, peak: 0.3, d: 0.004 });
    if (!glass && Math.random() < 0.5) VOICES.clink(kit, t + rand(0.05, 0.12), { pan, level: level * 0.5, wet, pitch: pitch * rand(0.97, 1.03), glass });
  },

  // a knife on a chopping board, a few chops at a time
  chop(kit, t, { pan = rand(-0.5, 0.5), level = 0.4, wet = 0.25, count = 3 + Math.floor(Math.random() * 5) } = {}) {
    const { ctx } = kit;
    const gap = rand(0.16, 0.24);
    for (let i = 0; i < count; i++) {
      const at = t + i * gap * rand(0.9, 1.1);
      const o = out(kit, { pan, level: level * rand(0.7, 1), wet });
      const s = osc(ctx, 'sine', 190, at, at + 0.12);
      s.frequency.exponentialRampToValueAtTime(85, at + 0.05);
      const g = ctx.createGain(); s.connect(g).connect(o); ad(g.gain, at, 0.6, 0.001, 0.04);
      burst(kit, o, at, { f: 4000, Q: 0.8, peak: 0.4, d: 0.006 });
    }
  },

  // frying: a sizzle that rises and settles
  sizzle(kit, t, { pan = rand(-0.4, 0.4), level = 0.18, wet = 0.15, dur = rand(1.5, 3.5) } = {}) {
    const { ctx } = kit, o = out(kit, { pan, level, wet });
    const b = burst(kit, o, t, { type: 'highpass', f: 2800, Q: 0.5, peak: 0.7, a: 0.08, d: dur, dur: dur + 0.5 });
    // crackle: modulate the level with fast random noise
    const m = ctx.createBufferSource(); m.buffer = noiseBuffer(ctx, 'white');
    const mf = filt(ctx, 'lowpass', 60), mg = ctx.createGain(); mg.gain.value = 1.5;
    m.connect(mf).connect(mg).connect(b.g.gain);
    m.start(t, Math.random() * 4); m.stop(t + dur + 0.5);
  },

  // a candle or lantern wick spitting
  candlePop(kit, t, { pan = rand(-0.8, 0.8), level = 0.25, wet = 0.2 } = {}) {
    const o = out(kit, { pan, level, wet });
    burst(kit, o, t, { f: rand(1800, 4500), Q: 1.5, peak: 0.8, d: rand(0.003, 0.012) });
    if (Math.random() < 0.4) burst(kit, o, t + rand(0.02, 0.07), { f: rand(2000, 5000), Q: 1.5, peak: 0.4, d: 0.004 });
  },

  // old wood under strain: beams, floorboards, a barrel, the observatory dome
  creak(kit, t, { pan = rand(-0.8, 0.8), level = 0.22, wet = 0.4, dur = rand(0.4, 1.3), pitch = rand(35, 90), tone = rand(500, 1300) } = {}) {
    const { ctx } = kit, o = out(kit, { pan, level, wet });
    // stick-slip: a buzzy low pulse whose rate wanders, through a woody resonance
    const s = osc(ctx, 'sawtooth', pitch, t, t + dur + 0.2);
    const steps = 6;
    for (let i = 1; i <= steps; i++) s.frequency.linearRampToValueAtTime(pitch * rand(0.6, 1.6), t + dur * i / steps);
    const b1 = filt(ctx, 'bandpass', tone, 5), b2 = filt(ctx, 'bandpass', tone * 2.3, 6);
    const g = ctx.createGain();
    s.connect(b1).connect(g); s.connect(b2).connect(g); g.connect(o);
    g.gain.setValueAtTime(0, t);
    g.gain.linearRampToValueAtTime(0.9, t + dur * 0.3);
    g.gain.linearRampToValueAtTime(0.6, t + dur * 0.7);
    g.gain.linearRampToValueAtTime(0, t + dur);
  },

  // a clock: count ticks, alternating tick and tock, one per second unless told otherwise
  clock(kit, t, { pan = 0.3, level = 0.2, wet = 0.25, count = 8, period = 1, pitch = 2600 } = {}) {
    for (let i = 0; i < count; i++) {
      const at = t + i * period, o = out(kit, { pan, level, wet });
      burst(kit, o, at, { f: i % 2 ? pitch * 0.82 : pitch, Q: 9, peak: 1, d: 0.02 });
      burst(kit, o, at, { type: 'highpass', f: 6000, peak: 0.3, d: 0.003 });
    }
  },

  // small water movement: a hand in the bath, a fish in the fountain
  splash(kit, t, { pan = rand(-0.6, 0.6), level = 0.3, wet = 0.5 } = {}) {
    const o = out(kit, { pan, level, wet });
    burst(kit, o, t, { kind: 'pink', f: rand(700, 1400), Q: 0.7, peak: 0.7, a: 0.01, d: rand(0.15, 0.35), dur: 0.6 });
    for (let i = 0; i < 4; i++) VOICES.bubble(kit, t + rand(0.03, 0.4), { pan, level: level * 0.6, wet, pitch: rand(500, 1300) });
  },

  // stone grinding on stone: a heavy chair, a crate in the cellar
  scrape(kit, t, { pan = rand(-0.6, 0.6), level = 0.2, wet = 0.45, dur = rand(0.5, 1.2) } = {}) {
    const { ctx } = kit, o = out(kit, { pan, level, wet });
    const b = burst(kit, o, t, { kind: 'pink', f: 700, Q: 1.2, peak: 0.8, a: 0.1, d: dur, dur: dur + 0.4 });
    const m = ctx.createBufferSource(); m.buffer = noiseBuffer(ctx, 'white');
    const mf = filt(ctx, 'lowpass', 25), mg = ctx.createGain(); mg.gain.value = 2;
    m.connect(mf).connect(mg).connect(b.g.gain); m.start(t, Math.random() * 4); m.stop(t + dur + 0.4);
  },

  // a ring of keys or a short chain
  keys(kit, t, { pan = rand(-0.5, 0.5), level = 0.2, wet = 0.3 } = {}) {
    for (let i = 0; i < 6; i++) VOICES.clink(kit, t + rand(0, 0.3), { pan, level: level * rand(0.4, 1), wet, pitch: rand(2200, 3800), glass: false });
  },

  // someone walking somewhere else in the castle: a few muffled steps
  distantSteps(kit, t, { pan = rand(-0.9, 0.9), level = 0.12, wet = 0.8, surface = 'flagstone', count = 4 + Math.floor(Math.random() * 6) } = {}) {
    const gap = rand(0.48, 0.6);
    for (let i = 0; i < count; i++) footstep(kit, t + i * gap, { surface, pan: pan + i * 0.03, level: level * (0.7 + 0.3 * Math.sin(i / count * Math.PI)), wet, far: true });
  },

  // a gust of wind: a whoosh that rises and falls
  gust(kit, t, { pan = rand(-0.8, 0.8), level = 0.2, wet = 0.2, dur = rand(2, 4.5) } = {}) {
    const b = burst(kit, out(kit, { pan, level, wet }), t, { kind: 'pink', f: 400, Q: 1.5, peak: 0.9, a: dur * 0.45, d: dur * 0.5, dur: dur + 1 });
    b.b.frequency.setValueAtTime(350, t);
    b.b.frequency.linearRampToValueAtTime(rand(800, 1400), t + dur * 0.45);
    b.b.frequency.linearRampToValueAtTime(300, t + dur);
  },

  // birdsong. species: 'robin' (warbling phrase), 'tit' (tee-cher tee-cher), 'wren' (a fast trill), 'dove' (low coo)
  bird(kit, t, { pan = rand(-0.9, 0.9), level = 0.14, wet = 0.25, species } = {}) {
    const { ctx } = kit, o = out(kit, { pan, level, wet });
    species = species || pick(['robin', 'robin', 'tit', 'wren', 'dove']);
    const note = (at, f0, f1, d, peak = 0.5, type = 'sine') => {
      const s = osc(ctx, type, f0, at, at + d + 0.05);
      s.frequency.exponentialRampToValueAtTime(f1, at + d);
      const g = ctx.createGain(); s.connect(g).connect(o);
      g.gain.setValueAtTime(0, at); g.gain.linearRampToValueAtTime(peak, at + d * 0.2); g.gain.linearRampToValueAtTime(0, at + d);
    };
    let at = t;
    if (species === 'robin') {
      const n = 5 + Math.floor(Math.random() * 7);
      for (let i = 0; i < n; i++) { const d = rand(0.05, 0.16), f = rand(2200, 4800); note(at, f, f * rand(0.7, 1.4), d); at += d + rand(0.01, 0.07); }
    } else if (species === 'tit') {
      const n = 2 + Math.floor(Math.random() * 3), hi = rand(5000, 6200);
      for (let i = 0; i < n; i++) { note(at, hi, hi * 0.96, 0.12, 0.4); note(at + 0.16, hi * 0.68, hi * 0.6, 0.12, 0.4); at += 0.38; }
    } else if (species === 'wren') {
      const n = 14 + Math.floor(Math.random() * 14), f = rand(3800, 5200);
      for (let i = 0; i < n; i++) { note(at, f * rand(0.9, 1.1), f * rand(0.8, 1.2), 0.035, 0.35); at += 0.045; }
    } else {   // dove
      const f = rand(380, 480);
      [[0.35, 1], [0.6, 1.08], [0.35, 0.94], [0.35, 0.94]].forEach(([d, r]) => { note(at, f * r, f * r * 0.92, d, 0.6, 'triangle'); at += d + 0.12; });
    }
  },

  // an owl in the dark: hoo ... hoo-hoo
  owl(kit, t, { pan = rand(-0.9, 0.9), level = 0.14, wet = 0.6 } = {}) {
    const { ctx } = kit, o = out(kit, { pan, level, wet });
    const f = rand(360, 420);
    [[0, 0.5], [0.95, 0.22], [1.25, 0.6]].forEach(([at, d]) => {
      const s = osc(ctx, 'sine', f, t + at, t + at + d + 0.1);
      s.frequency.linearRampToValueAtTime(f * 1.04, t + at + d * 0.3);
      s.frequency.linearRampToValueAtTime(f * 0.94, t + at + d);
      const g = ctx.createGain(); s.connect(g).connect(o);
      g.gain.setValueAtTime(0, t + at); g.gain.linearRampToValueAtTime(0.6, t + at + 0.06); g.gain.linearRampToValueAtTime(0, t + at + d);
    });
  },

  // a frog at dusk: a short purring croak
  frog(kit, t, { pan = rand(-0.9, 0.9), level = 0.12, wet = 0.25 } = {}) {
    const { ctx } = kit;
    const n = 1 + Math.floor(Math.random() * 3), f = rand(220, 420);
    for (let i = 0; i < n; i++) {
      const at = t + i * rand(0.35, 0.5), d = rand(0.15, 0.3), o = out(kit, { pan, level, wet });
      const s = osc(ctx, 'sawtooth', f, at, at + d + 0.05);
      const am = osc(ctx, 'square', rand(22, 34), at, at + d + 0.05), amg = ctx.createGain(); amg.gain.value = 0.5;
      const g = ctx.createGain(), b = filt(ctx, 'bandpass', f * 3, 3);
      s.connect(b).connect(g).connect(o); am.connect(amg).connect(g.gain);
      g.gain.setValueAtTime(0.5, at); g.gain.linearRampToValueAtTime(0, at + d);
    }
  },

  // moonbells and wind chimes: a few soft pentatonic bells
  chime(kit, t, { pan = rand(-0.7, 0.7), level = 0.12, wet = 0.6, count = 2 + Math.floor(Math.random() * 4) } = {}) {
    const scale = [0, 2, 4, 7, 9, 12, 14, 16];
    const root = pick([72, 74, 76, 79]);
    for (let i = 0; i < count; i++) {
      const f = 440 * Math.pow(2, (root + pick(scale) - 69) / 12), at = t + i * rand(0.2, 0.7);
      const o = out(kit, { pan: pan + rand(-0.15, 0.15), level: level * rand(0.6, 1), wet });
      partial(kit, o, at, f, 0.4, 2.2); partial(kit, o, at, f * 2.76, 0.12, 0.7); partial(kit, o, at, f * 5.4, 0.05, 0.25);
    }
  },

  // a ghostly sigh of a hum (Wynn, the archive ghost): faint, breathy, wandering
  ghost(kit, t, { pan = rand(-0.7, 0.7), level = 0.07, wet = 0.9, dur = rand(3, 5) } = {}) {
    const { ctx } = kit, o = out(kit, { pan, level, wet });
    const f = rand(260, 340);
    const s = osc(ctx, 'sine', f, t, t + dur + 0.2);
    for (let i = 1; i <= 4; i++) s.frequency.linearRampToValueAtTime(f * rand(0.85, 1.2), t + dur * i / 4);
    const v = osc(ctx, 'sine', 5.2, t, t + dur + 0.2), vg = ctx.createGain(); vg.gain.value = f * 0.012; v.connect(vg).connect(s.frequency);
    const g = ctx.createGain(); s.connect(g).connect(o);
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(0.5, t + dur * 0.4); g.gain.linearRampToValueAtTime(0, t + dur);
    const br = burst(kit, o, t, { kind: 'pink', f: 1200, Q: 0.7, peak: 0.25, a: dur * 0.4, d: dur * 0.5, dur: dur + 0.5 });
    br.b.frequency.linearRampToValueAtTime(800, t + dur);
  },

  // a soft knock or bump far off: a door closing somewhere, a log in another hearth
  thud(kit, t, { pan = rand(-0.9, 0.9), level = 0.15, wet = 0.7 } = {}) {
    const { ctx } = kit, o = out(kit, { pan, level, wet });
    const s = osc(ctx, 'sine', 80, t, t + 0.4);
    s.frequency.exponentialRampToValueAtTime(40, t + 0.2);
    const g = ctx.createGain(); s.connect(g).connect(o); ad(g.gain, t, 0.9, 0.003, 0.15);
    burst(kit, o, t, { kind: 'pink', type: 'lowpass', f: 400, peak: 0.6, d: 0.1 });
  },

  // stirring: a spoon going round a cup, tapped twice on the rim
  stir(kit, t, { pan = rand(-0.4, 0.4), level = 0.25, wet = 0.2 } = {}) {
    for (let i = 0; i < 4; i++) VOICES.clink(kit, t + i * 0.28 + rand(0, 0.03), { pan, level: level * 0.4, wet, pitch: rand(2300, 2700), glass: false });
    VOICES.clink(kit, t + 1.35, { pan, level, wet, pitch: 2900 });
    VOICES.clink(kit, t + 1.5, { pan, level: level * 0.8, wet, pitch: 2900 });
  },
};

// ---------- footsteps ----------

// Surfaces from design bible section 14 plus a few the new rooms need.
export const SURFACES = {
  //            thump Hz, body filter type / Hz / Q, body decay, grit, extras
  fir:       { thump: 120, body: ['lowpass', 1500, 0.7], decay: 0.07, grit: 0.15, creak: 0.12 },
  flagstone: { thump: 95,  body: ['bandpass', 2200, 0.7], decay: 0.04, grit: 0.35 },
  basalt:    { thump: 80,  body: ['bandpass', 1500, 0.9], decay: 0.035, grit: 0.25 },
  marble:    { thump: 100, body: ['bandpass', 3600, 1.2], decay: 0.03, grit: 0.15, click: 0.5 },
  rug:       { thump: 70,  body: ['lowpass', 500, 0.7], decay: 0.1, grit: 0, soft: true },
  moss:      { thump: 65,  body: ['lowpass', 700, 0.7], decay: 0.12, grit: 0, squish: 0.6, soft: true },
  grass:     { thump: 70,  body: ['lowpass', 600, 0.7], decay: 0.08, grit: 0, rustle: 0.8, soft: true },
  gravel:    { thump: 85,  body: ['bandpass', 1800, 0.6], decay: 0.08, grit: 0, crunch: 1 },
  wetstone:  { thump: 95,  body: ['bandpass', 2000, 0.7], decay: 0.04, grit: 0.2, wet: 0.7 },
  metal:     { thump: 110, body: ['bandpass', 2500, 0.8], decay: 0.03, grit: 0.1, ring: 0.6 },
  puddle:    { thump: 70,  body: ['lowpass', 900, 0.7], decay: 0.06, grit: 0, wet: 1.4, soft: true },
};

// One footstep: heel then toe, with the surface's texture on top.
// far: muffle it (for steps heard from other rooms); weight: 0.5 tiptoe .. 1.5 a run
export function footstep(kit, t, { surface = 'flagstone', pan = 0, level = 0.5, wet = 0.3, far = false, weight = 1 } = {}) {
  const S = SURFACES[surface] || SURFACES.flagstone;
  const { ctx } = kit;
  const o = out(kit, { pan, level: level * (0.85 + Math.random() * 0.3) * weight, wet });
  let dest = o;
  if (far) { const lp = filt(ctx, 'lowpass', 700); lp.connect(o); dest = lp; }
  const hit = (at, amt) => {
    const s = osc(ctx, 'sine', S.thump * rand(0.9, 1.1), at, at + 0.15);
    s.frequency.exponentialRampToValueAtTime(S.thump * 0.5, at + 0.06);
    const g = ctx.createGain(); s.connect(g).connect(dest); ad(g.gain, at, 0.8 * amt, 0.002, 0.05);
    burst(kit, dest, at, { kind: S.soft ? 'pink' : 'white', type: S.body[0], f: S.body[1] * rand(0.85, 1.15), Q: S.body[2], peak: (S.soft ? 0.5 : 0.7) * amt, a: S.soft ? 0.01 : 0.001, d: S.decay });
  };
  const toe = rand(0.035, 0.07) * (weight > 1.2 ? 0.6 : 1);
  hit(t, 1); hit(t + toe, 0.55);
  if (S.grit) for (let i = 0; i < 3; i++) burst(kit, dest, t + rand(0, toe + 0.03), { f: rand(4000, 8000), Q: 2, peak: S.grit * rand(0.2, 0.5), d: 0.003 });
  if (S.click) burst(kit, dest, t, { type: 'highpass', f: 5000, peak: S.click, d: 0.004 });
  if (S.crunch) for (let i = 0; i < 18; i++) burst(kit, dest, t + rand(0, 0.14), { f: rand(1500, 5000), Q: 1.5, peak: rand(0.15, 0.45) * S.crunch, d: rand(0.002, 0.008) });
  if (S.rustle) burst(kit, dest, t, { type: 'highpass', f: 2500, peak: 0.25 * S.rustle, a: 0.03, d: 0.15 });
  if (S.squish) burst(kit, dest, t + 0.02, { kind: 'pink', f: 450, Q: 2, peak: 0.3 * S.squish, a: 0.02, d: 0.08 });
  if (S.wet) {
    burst(kit, dest, t + 0.01, { kind: 'pink', f: 1100, Q: 0.8, peak: 0.25 * S.wet, a: 0.008, d: 0.1 });
    for (let i = 0; i < Math.round(2 * S.wet); i++) VOICES.drip({ ...kit, dry: dest }, t + rand(0.02, 0.15), { pan, level: 0.25 * S.wet, wet, pitch: rand(600, 1400) });
  }
  if (S.ring) [[1, 1], [2.4, 0.5], [3.9, 0.3]].forEach(([r, a]) => partial(kit, dest, t, 310 * r * rand(0.98, 1.02), 0.12 * a * S.ring, 0.25));
  if (S.creak && Math.random() < S.creak) VOICES.creak({ ...kit, dry: dest }, t + 0.03, { pan, level: 0.25, wet, dur: rand(0.2, 0.45), pitch: rand(50, 110) });
}

// ---------- UI and interaction sounds ----------

const mtof = m => 440 * Math.pow(2, (m - 69) / 12);

// soft bell note used by several UI sounds
function bell(kit, dest, t, midi, peak = 0.3, decay = 1.2) {
  const f = mtof(midi);
  partial(kit, dest, t, f, peak, decay);
  partial(kit, dest, t, f * 2, peak * 0.25, decay * 0.4);
  partial(kit, dest, t, f * 4.07, peak * 0.08, decay * 0.15);
}

export const UI = {
  hover(kit, t)   { partial(kit, out(kit, { wet: 0 }), t, 2600, 0.06, 0.02); },
  click(kit, t)   { const o = out(kit, { wet: 0.05 }); burst(kit, o, t, { f: 1900, Q: 2, peak: 0.5, d: 0.02 }); partial(kit, o, t, 880, 0.15, 0.04); },
  open(kit, t)    { const o = out(kit, { wet: 0.2 }); bell(kit, o, t, 76, 0.25, 0.8); bell(kit, o, t + 0.09, 83, 0.25, 1.1); },
  close(kit, t)   { const o = out(kit, { wet: 0.2 }); bell(kit, o, t, 83, 0.18, 0.6); bell(kit, o, t + 0.09, 76, 0.18, 0.8); },
  confirm(kit, t) { const o = out(kit, { wet: 0.25 }); [84, 88, 91].forEach((m, i) => bell(kit, o, t + i * 0.06, m, 0.18, 0.9)); },
  cancel(kit, t)  { const o = out(kit, { wet: 0.1 }); [0, 0.11].forEach((d, i) => { partial(kit, o, t + d, i ? 330 : 392, 0.25, 0.08, { type: 'triangle' }); burst(kit, o, t + d, { kind: 'pink', type: 'lowpass', f: 900, peak: 0.25, d: 0.03 }); }); },
  error(kit, t)   { const o = out(kit, { wet: 0.1 }); [0, 0.14].forEach(d => { burst(kit, o, t + d, { kind: 'pink', type: 'bandpass', f: 600, Q: 2, peak: 0.6, d: 0.05 }); partial(kit, o, t + d, 180, 0.3, 0.06); }); },
  notify(kit, t)  { const o = out(kit, { wet: 0.35 }); bell(kit, o, t, 81, 0.25, 1.8); bell(kit, o, t + 0.18, 88, 0.15, 1.6); },
  page(kit, t)    { VOICES.pageTurn({ ...kit, dry: out(kit, { wet: 0.05 }) }, t, { pan: 0, level: 0.6, wet: 0, dur: 0.18 }); },
  write(kit, t)   { VOICES.quill(kit, t, { pan: 0, level: 0.35, wet: 0.05, strokes: 3 }); },
  pickup(kit, t)  {
    const o = out(kit, { wet: 0.15 });
    burst(kit, o, t, { kind: 'pink', f: 1200, Q: 0.6, peak: 0.3, a: 0.05, d: 0.08 });
    const s = osc(kit.ctx, 'sine', 520, t, t + 0.25); s.frequency.exponentialRampToValueAtTime(880, t + 0.12);
    const g = kit.ctx.createGain(); s.connect(g).connect(o); ad(g.gain, t, 0.15, 0.01, 0.1);
  },
  putdown(kit, t) {
    const o = out(kit, { wet: 0.15 });
    VOICES.thud({ ...kit, dry: o }, t, { pan: 0, level: 0.8, wet: 0 });
    const s = osc(kit.ctx, 'sine', 700, t, t + 0.2); s.frequency.exponentialRampToValueAtTime(420, t + 0.1);
    const g = kit.ctx.createGain(); s.connect(g).connect(o); ad(g.gain, t, 0.1, 0.005, 0.08);
  },
  // a little magic: glittering notes that rise, over a soft whoosh
  spell(kit, t) {
    const o = out(kit, { wet: 0.5 });
    const b = burst(kit, o, t, { kind: 'pink', f: 800, Q: 1, peak: 0.2, a: 0.3, d: 0.4, dur: 1 });
    b.b.frequency.exponentialRampToValueAtTime(4000, t + 0.6);
    for (let i = 0; i < 12; i++) bell(kit, o, t + i * 0.045 + rand(0, 0.02), 84 + [0, 2, 4, 7, 9][i % 5] + 12 * Math.floor(i / 5) - 12, 0.08, 0.5);
  },
  // the discovery sting when a secret opens: a rising arpeggio that blooms into a chord
  secret(kit, t) {
    const o = out(kit, { wet: 0.6 });
    [62, 66, 69, 73, 74, 78, 81].forEach((m, i) => bell(kit, o, t + i * 0.11, m, 0.16, 1.6 + i * 0.2));
    [74, 78, 81, 85].forEach(m => bell(kit, o, t + 0.9, m, 0.1, 3));
    const b = burst(kit, o, t, { kind: 'pink', f: 2000, Q: 0.5, peak: 0.08, a: 0.9, d: 1.5, dur: 3 });
    b.b.frequency.exponentialRampToValueAtTime(7000, t + 1.2);
  },
  // a warm moment (a hug, a kind word): two soft low bells and a breath of air
  warm(kit, t) {
    const o = out(kit, { wet: 0.5 });
    bell(kit, o, t, 62, 0.18, 2.4); bell(kit, o, t + 0.16, 69, 0.14, 2.2); bell(kit, o, t + 0.3, 74, 0.1, 2.6);
    burst(kit, o, t, { kind: 'pink', type: 'lowpass', f: 900, peak: 0.08, a: 0.6, d: 1.2, dur: 2.5 });
  },
  journal(kit, t) { UI.page(kit, t); UI.write(kit, t + 0.25); bell(kit, out(kit, { wet: 0.3 }), t + 0.9, 86, 0.08, 1.2); },
};
