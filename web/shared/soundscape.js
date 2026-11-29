// Wrenhaven soundscape: one object that gives every room its sound, weather and music.
//
//   import { Soundscape } from '../shared/soundscape.js';
//   const ss = new Soundscape({ base: '../../assets/audio/' });
//   button.onclick = async () => { await ss.start(); ss.goTo('library'); };   // a click is needed first
//   ss.goTo('kitchen');                // crossfades beds, room echo, fire, rain and music
//   ss.setWeather('storm');            // 'off' | 'drizzle' | 'steady' | 'storm'
//   ss.setTime('golden');              // 'dawn' | 'day' | 'golden' | 'dusk' | 'night'
//   ss.walk(0.8);                      // call every frame with metres moved: footsteps follow
//   ss.ui('open');  ss.sfx('pageTurn');
//
// It builds on ambience.js (the recorded rain, wind, thunder, fire and sea) and adds, all made in code:
//   room beds (air, hush, simmer, water, fountain, wind, leaves, murmur, hum), recurring one-shot sounds,
//   an echo that matches the room, footsteps, interface sounds and four original music pieces.
// See SOUNDSCAPE.md for the full list.

import { Ambience } from './ambience.js';
import { ROOMS, REVERBS, TIMES, normaliseTime, roomPiece } from './rooms.js';
import { VOICES, SURFACES, UI, footstep, noiseSource, reverbImpulse } from './sfx-synth.js';
import { Music, PIECES } from './music.js';

export { ROOMS, REVERBS, TIMES, VOICES, SURFACES, UI, PIECES };

const rand = (a, b) => a + Math.random() * (b - a);
const OUT_TRIM = 0.85;   // headroom under the limiter
const RAIN = ['off', 'drizzle', 'steady', 'storm'];

// Trim per bed type so that `level: 0.05` in rooms.js sounds about equally loud for every type.
const TRIM = { air: 1, hush: 1, simmer: 1, water: 1, fountain: 1, wind: 1, leaves: 1, murmur: 1, hum: 1 };

function isPhone() {
  if (typeof navigator === 'undefined') return false;
  const touch = navigator.maxTouchPoints > 0 && /Mobi|Android|iPhone|iPad/i.test(navigator.userAgent || '');
  return touch || (typeof screen !== 'undefined' && Math.min(screen.width, screen.height) < 520);
}

// ---------- continuous beds ----------
// Each builder gets (ctx, out, opts, quality) and returns { stop: [sources], update?(now) }.

const LFO = (ctx, f, depth, target, t = 0) => {
  const o = ctx.createOscillator(); o.frequency.value = f;
  const g = ctx.createGain(); g.gain.value = depth;
  o.connect(g).connect(target); o.start(t);
  return o;
};
const filter = (ctx, type, f, Q = 0.7) => { const b = ctx.createBiquadFilter(); b.type = type; b.frequency.value = f; b.Q.value = Q; return b; };

const BEDS = {
  air(ctx, out, o) {
    const s = noiseSource(ctx, o.color || 'brown');
    s.connect(filter(ctx, 'lowpass', o.lp || 300)).connect(out);
    return { stop: [s] };
  },
  hush(ctx, out) {
    const s = noiseSource(ctx, 'pink');
    const g = ctx.createGain(); g.gain.value = 0.7;
    s.connect(filter(ctx, 'bandpass', 700, 0.4)).connect(g).connect(out);
    return { stop: [s, LFO(ctx, 0.12, 0.3, g.gain)] };
  },
  simmer(ctx, out) {
    const s = noiseSource(ctx, 'pink');
    const g = ctx.createGain(); g.gain.value = 0.75;
    const bp = filter(ctx, 'bandpass', 1000, 0.8);
    s.connect(bp).connect(g).connect(out);
    return { stop: [s, LFO(ctx, 2.7, 0.2, g.gain), LFO(ctx, 5.3, 0.12, g.gain), LFO(ctx, 0.3, 250, bp.frequency)] };
  },
  water(ctx, out) {
    const s = noiseSource(ctx, 'pink');
    const bp = filter(ctx, 'bandpass', 1500, 1.1);
    const g = ctx.createGain(); g.gain.value = 0.7;
    s.connect(bp).connect(g).connect(out);
    return { stop: [s, LFO(ctx, 0.37, 500, bp.frequency), LFO(ctx, 1.9, 300, bp.frequency), LFO(ctx, 3.1, 0.25, g.gain)] };
  },
  fountain(ctx, out) {
    const hi = noiseSource(ctx, 'white'), lo = noiseSource(ctx, 'pink');
    const hg = ctx.createGain(); hg.gain.value = 0.6;
    const lg = ctx.createGain(); lg.gain.value = 0.7;
    hi.connect(filter(ctx, 'bandpass', 3000, 0.5)).connect(hg).connect(out);
    lo.connect(filter(ctx, 'bandpass', 900, 0.6)).connect(lg).connect(out);
    return { stop: [hi, lo, LFO(ctx, 0.8, 0.15, hg.gain), LFO(ctx, 2.3, 0.1, hg.gain), LFO(ctx, 1.1, 0.2, lg.gain)] };
  },
  wind(ctx, out, o) {
    const s = noiseSource(ctx, 'pink');
    const bp = filter(ctx, 'bandpass', o.base || 350, 0.7);
    const g = ctx.createGain(); g.gain.value = 0.7;
    s.connect(bp).connect(g).connect(out);
    const stop = [s, LFO(ctx, 0.07, 0.35, g.gain), LFO(ctx, 0.19, 0.12, g.gain), LFO(ctx, 0.05, (o.base || 350) * 0.4, bp.frequency)];
    if (o.whistle) {
      const w = noiseSource(ctx, 'white'), wg = ctx.createGain(); wg.gain.value = 0.15 * o.whistle;
      w.connect(filter(ctx, 'bandpass', 950, 14)).connect(wg).connect(out);
      stop.push(w, LFO(ctx, 0.11, 0.1 * o.whistle, wg.gain));
    }
    return { stop };
  },
  // leaves: soft hiss that swells and falls as little gusts pass
  leaves(ctx, out) {
    const s = noiseSource(ctx, 'white');
    const g = ctx.createGain(); g.gain.value = 0.4;
    s.connect(filter(ctx, 'highpass', 3200)).connect(filter(ctx, 'bandpass', 5500, 0.35)).connect(g).connect(out);
    let next = 0;
    return {
      stop: [s],
      update(now) {
        if (now < next) return;
        next = now + rand(0.6, 3);
        g.gain.setTargetAtTime(rand(0.08, 1), now, 0.6);
      },
    };
  },
  hum(ctx, out, o) {
    const f = o.freq || 110;
    const a = ctx.createOscillator(); a.frequency.value = f;
    const b = ctx.createOscillator(); b.type = 'triangle'; b.frequency.value = f * 2.003;
    const c = ctx.createOscillator(); c.frequency.value = f * 1.5;
    const gb = ctx.createGain(); gb.gain.value = 0.3;
    const gc = ctx.createGain(); gc.gain.value = 0.12;
    const m = ctx.createGain(); m.gain.value = 0.8;
    a.connect(m); b.connect(gb).connect(m); c.connect(gc).connect(m); m.connect(out);
    [a, b, c].forEach(x => x.start());
    return { stop: [a, b, c, LFO(ctx, 0.2, 0.15, m.gain)] };
  },
  // murmur: far-off conversation. Each voice is a buzzing source through two vowel filters, with the vowel,
  // pitch and loudness changing every syllable and a pause between sentences.
  murmur(ctx, out, o, quality) {
    const n = Math.min(o.voices || 3, quality === 'low' ? 2 : 8);
    const dist = Math.max(0.3, o.distance || 1);
    const lp = filter(ctx, 'lowpass', Math.min(3200, 2000 / dist));
    lp.connect(out);
    const VOWELS = [[730, 1090], [530, 1840], [270, 2290], [570, 840], [300, 870], [660, 1720]];
    const voices = [], stop = [];
    for (let i = 0; i < n; i++) {
      const osc = ctx.createOscillator(); osc.type = 'sawtooth'; osc.frequency.value = rand(95, 230);
      const f1 = filter(ctx, 'bandpass', 600, 5), f2 = filter(ctx, 'bandpass', 1500, 7);
      const env = ctx.createGain(); env.gain.value = 0;
      const mix = ctx.createGain(); mix.gain.value = 1 / Math.sqrt(n);
      osc.connect(f1).connect(env); osc.connect(f2).connect(env); env.connect(mix);
      if (ctx.createStereoPanner) { const p = ctx.createStereoPanner(); p.pan.value = n === 1 ? 0 : -0.8 + 1.6 * i / (n - 1); mix.connect(p).connect(lp); } else mix.connect(lp);
      osc.start(); stop.push(osc);
      voices.push({ osc, f1, f2, env, next: rand(0, 2), pauseUntil: 0, base: osc.frequency.value, syl: 0 });
    }
    return {
      stop,
      update(now) {
        for (const v of voices) {
          if (now < v.next - 0.05) continue;
          const t = Math.max(now, v.next);
          if (v.syl <= 0) { v.syl = 3 + Math.floor(Math.random() * 8); v.next = t + rand(0.5, 3); v.env.gain.setTargetAtTime(0, t, 0.05); continue; }
          v.syl--;
          const [a, b] = VOWELS[Math.floor(Math.random() * VOWELS.length)];
          const k = rand(0.9, 1.1);
          v.f1.frequency.setTargetAtTime(a * k, t, 0.03);
          v.f2.frequency.setTargetAtTime(b * k, t, 0.03);
          v.osc.frequency.setTargetAtTime(v.base * rand(0.85, 1.2), t, 0.04);
          v.env.gain.setTargetAtTime(rand(0.25, 1), t, 0.02);
          v.env.gain.setTargetAtTime(0.05, t + 0.07, 0.03);
          v.next = t + rand(0.11, 0.26);
        }
      },
    };
  },
};

// ---------- the class ----------

export class Soundscape extends Ambience {
  // options: base (audio folder), volume, quality ('high' | 'low', default by device), ctx (an existing or Offline
  // context, for tests), timer (false: drive it yourself with tick()), recorded (false: skip the recorded layers),
  // music (false: no soundtrack), time, weather
  constructor(opts = {}) {
    super({ base: opts.base, volume: opts.volume ?? 0.8 });
    this.opts = opts;
    this.quality = opts.quality || (isPhone() ? 'low' : 'high');
    this.time = normaliseTime(opts.time || 'day');
    this.weather = opts.weather || 'steady';
    this.roomName = null;
    this.roomCfg = null;
    this.vols = { master: 1, ambience: 1, music: 0.8, sfx: 1, ui: 1 };
    this.musicMode = opts.music === false ? 'off' : 'auto';
    this.surfaceOverride = null;
    this.beds = [];
    this.events = [];
    this._stride = 0;
    this._foot = 0;
    this._pendingFade = 2.5;
    this.onRoom = null;
  }

  // ---- start / stop ----

  async start() {
    if (this.started) return;
    if (this.opts.ctx) this.ctx = this.opts.ctx;
    else {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return;
      this.ctx = new AC({ latencyHint: 'playback' });
    }
    const ctx = this.ctx;
    this._offline = typeof OfflineAudioContext !== 'undefined' && ctx instanceof OfflineAudioContext;
    if (!this._offline && ctx.state === 'suspended') await ctx.resume();
    this.started = true;

    // final stage: a gentle limiter so a storm plus music plus a hug never clips
    this.out = ctx.createGain(); this.out.gain.value = this.vols.master * OUT_TRIM;
    const lim = ctx.createDynamicsCompressor();
    lim.threshold.value = -12; lim.knee.value = 18; lim.ratio.value = 3; lim.attack.value = 0.01; lim.release.value = 0.25;
    this.analyser = ctx.createAnalyser(); this.analyser.fftSize = 1024;
    this.out.connect(lim); lim.connect(ctx.destination); lim.connect(this.analyser);

    // ambience.js writes to `master` (the ambience bus) and `outside` (heard through the walls)
    this.master = this._gain(this.volume * this.vols.ambience);
    this.master.connect(this.out);
    this.outside = ctx.createBiquadFilter(); this.outside.type = 'lowpass'; this.outside.connect(this.master);
    this.roomTone = this._gain(0);                       // the shared kit makes its own room air
    this.bedBus = this._gain(1); this.bedBus.connect(this.master);
    this.musicBus = this._gain(this.vols.music); this.musicBus.connect(this.out);
    this.sfxBus = this._gain(this.vols.sfx); this.sfxBus.connect(this.out);
    this.uiBus = this._gain(this.vols.ui); this.uiBus.connect(this.out);

    // room echo: a send that feeds the current room's convolver; goTo() crossfades to a new one
    const low = this.quality === 'low';
    this.send = this._gain(1);
    this.reverbOut = this._gain(1); this.reverbOut.connect(this.sfxBus);
    this._reverb = null;
    this.kit = { ctx, dry: this.sfxBus, wet: this.send };
    this.uiKit = { ctx, dry: this.uiBus, wet: null };   // interface sounds get a short echo of their own, made on first use

    this.music = new Music(ctx, this.musicBus, { quality: this.quality, timer: this.opts.timer !== false });

    if (this.opts.recorded !== false) {
      try { await this._buildLayers(); } catch (e) { console.warn('[soundscape] recorded layers failed', e); }
    }
    this._apply(0.01);
    this._scheduleThunder();
    if (!this.roomName) this.roomName = 'bedroom';
    this._enter(ROOMS[this.roomName], 0.05);
    if (this.opts.timer !== false) this._timer = setInterval(() => this.tick(), low ? 150 : 100);
  }

  stop() {
    clearInterval(this._timer);
    if (this.music) this.music.dispose();
    super.stop();
  }

  pause() { if (this.ctx && !this._offline) return this.ctx.suspend(); }
  resume() { if (this.ctx && !this._offline) return this.ctx.resume(); }

  // ---- rooms, weather, time ----

  get rooms() { return Object.keys(ROOMS); }
  get roomInfo() { return this.roomCfg; }

  goTo(room, { fade = 2.5 } = {}) {
    if (!ROOMS[room]) throw new Error('unknown room ' + room + ' (try ' + Object.keys(ROOMS).join(', ') + ')');
    this.roomName = room; this.roomCfg = ROOMS[room];
    if (this.started) this._enter(ROOMS[room], fade);
  }

  setWeather(level) {
    if (!RAIN.includes(level)) throw new Error('weather must be one of ' + RAIN.join(', '));
    if (level === this.weather) return;      // rooms call this every frame
    this.weather = level;
    if (this.started) { this._applyRain(); this._pickMusic(); }
  }
  setRain(level) { this.setWeather(level); }

  setTime(t) {
    t = normaliseTime(t);
    if (!TIMES.includes(t)) throw new Error('time must be one of ' + TIMES.join(', '));
    this.time = t;
    if (this.started) { this._updateBedLevels(1.5); this._pickMusic(); }
  }

  // ---- music ----

  // 'auto' picks by weather and time; a piece name plays that piece; 'off' is silence
  setMusic(mode) {
    if (mode !== 'auto' && mode !== 'off' && !PIECES[mode]) throw new Error('music must be auto, off or one of ' + Object.keys(PIECES).join(', '));
    this.musicMode = mode;
    if (this.started) this._pickMusic();
  }

  _autoPiece() {
    const w = roomPiece(this.roomCfg, this.weather !== 'off' || this._roomRain(), this.time);
    return PIECES[w] ? w : 'wrenhaven';
  }

  _pickMusic() {
    if (!this.music) return;
    const scale = this.roomCfg ? (this.roomCfg.music ?? 1) : 1;
    const want = scale === 0 || this.musicMode === 'off' ? null : this.musicMode === 'auto' ? this._autoPiece() : this.musicMode;
    this._ramp(this.musicBus.gain, this.vols.music * scale, 1.5);
    if (!want) this.music.stop({ fade: 3 });
    else this.music.play(want, { fade: 5 });
  }

  // ---- one-shots ----

  // footstep on the current (or given) surface
  footstep(opts = {}) {
    if (!this.started) return;
    const surface = opts.surface || this.surfaceOverride || (this.roomCfg && this.roomCfg.surface) || 'flagstone';
    this._foot ^= 1;
    footstep(this.kit, this.ctx.currentTime + 0.005, { surface, pan: (this._foot ? 1 : -1) * 0.08, level: 0.5, wet: this.roomCfg ? 0.3 : 0.2, ...opts });
  }
  setSurface(name) {
    if (name && !SURFACES[name]) throw new Error('unknown surface ' + name);
    this.surfaceOverride = name || null;
  }

  // call every frame with the metres moved since last time; plays a step every stride
  walk(metres, { running = false } = {}) {
    if (!this.started || metres <= 0) return;
    this._stride += metres;
    const stride = running ? 1.1 : 0.72;
    let guard = 0;
    while (this._stride >= stride && guard++ < 3) { this._stride -= stride; this.footstep({ weight: running ? 1.25 : 1 }); }
    if (this._stride > stride * 3) this._stride = 0;
  }

  ui(name, opts) {
    if (!this.started) return;
    const fn = UI[name];
    if (!fn) { console.warn('[soundscape] unknown ui sound', name); return; }
    if (!this.uiKit.wet) {
      const ctx = this.ctx, send = this._gain(1), conv = ctx.createConvolver(), ret = this._gain(0.6);
      conv.buffer = reverbImpulse(ctx, 0.7, 0.5, 0.3);
      send.connect(conv); conv.connect(ret); ret.connect(this.uiBus);
      this.uiKit.wet = send;
    }
    fn(this.uiKit, this.ctx.currentTime + 0.005, opts);
    if ((name === 'warm' || name === 'secret') && this.music) {      // the music dips under the moment
      this.music.duck(true, { amount: 0.5, fade: 0.3 });
      clearTimeout(this._unduck);
      this._unduck = setTimeout(() => this.music && this.music.duck(false, { fade: 2.5 }), 2200);
    }
  }

  sfx(name, opts = {}) {
    if (!this.started) return;
    const v = VOICES[name];
    if (!v) { console.warn('[soundscape] unknown sfx', name); return; }
    v(this.kit, this.ctx.currentTime + 0.005, opts);
  }

  get uiNames() { return Object.keys(UI); }
  get sfxNames() { return Object.keys(VOICES); }
  get surfaceNames() { return Object.keys(SURFACES); }
  get pieceNames() { return Object.keys(PIECES); }

  // ---- mixing ----

  // setVolumes({ master, ambience, music, sfx, ui }), each 0..1.5. Anything left out stays as it is.
  setVolumes(v) {
    Object.assign(this.vols, v);
    if (!this.started) return;
    this._ramp(this.out.gain, this.vols.master * OUT_TRIM, 0.2);
    this._ramp(this.master.gain, this.volume * this.vols.ambience, 0.2);
    this._ramp(this.musicBus.gain, this.vols.music * (this.roomCfg ? (this.roomCfg.music ?? 1) : 1), 0.2);
    this._ramp(this.sfxBus.gain, this.vols.sfx, 0.2);
    this._ramp(this.uiBus.gain, this.vols.ui, 0.2);
  }

  // RMS of what is playing right now, 0..1, for a meter
  level() {
    if (!this.analyser) return 0;
    const d = this._meterBuf || (this._meterBuf = new Float32Array(this.analyser.fftSize));
    this.analyser.getFloatTimeDomainData(d);
    let s = 0; for (let i = 0; i < d.length; i++) s += d[i] * d[i];
    return Math.sqrt(s / d.length);
  }

  // ---- scheduler (runs on a timer; call tick(now) yourself when rendering offline) ----

  tick(now = this.ctx.currentTime) {
    if (!this.started || !this.roomCfg) return;
    this._now = now;
    for (const b of this.beds) if (b.update && b.on) b.update(now);
    const hidden = typeof document !== 'undefined' && document.hidden;
    const ahead = now + (hidden ? 2 : 0.35);
    const rain = this._rainNow();
    for (const e of this.events) {
      if (e.next > ahead) continue;
      if (e.next < now - 1) { e.next = now + rand(...e.every); continue; }   // the tab slept: don't fire a backlog
      const okTime = !e.when || e.when.includes(this.time);
      const okRain = !e.rain || e.rain.includes(rain);
      if (okTime && okRain) {
        const fn = VOICES[e.v];
        if (fn) {
          const o = { level: e.level, ...(e.opts || {}) };
          if (e.v === 'distantSteps' && !o.surface) o.surface = this.roomCfg.surface;
          fn(this.kit, Math.max(e.next, now + 0.005), o);
        }
      }
      let gap = rand(e.every[0], e.every[1]);
      if (e.rainBoost && rain !== 'off') gap /= e.rainBoost;
      e.next = Math.max(e.next, now) + Math.max(0.2, gap);
    }
  }

  // ---- internals ----

  _roomRain() { return this.roomCfg && this.roomCfg.rain && this.roomCfg.rain !== 'off'; }
  _rainNow() { return (this.roomCfg && this.roomCfg.rain) || this.weather; }
  _applyRain() { super.setRain(this._rainNow()); }

  _apply(secs, only) {
    super._apply(this._fadeOverride ?? secs, only);
    if (!only && this.roomTone) this._ramp(this.roomTone.gain, 0, 0.1);
  }

  _enter(cfg, fade) {
    const ctx = this.ctx, now = this.ctx.currentTime;
    this.roomCfg = cfg;
    this._fadeOverride = fade;
    this.setRoom(cfg.weather);                              // recorded rain, walls, sea (ambience.js)
    this._applyRain();
    this.setFire(cfg.weather.fire === 'none' ? 0 : (cfg.fire ?? 0.6));
    this._fadeOverride = null;
    this._swapReverb(cfg.reverb, fade);
    // beds: fade the old room's out, bring this room's in
    for (const b of this.beds) this._retireBed(b, fade);
    this.beds = (cfg.beds || []).map(def => this._makeBed(def, fade)).filter(Boolean);
    // events start at random points so a new room doesn't fire everything at once
    const t = this._manualNow ?? now;
    this.events = (cfg.events || []).map(e => ({ ...e, next: t + rand(0.2, 1) * (e.every[0] === e.every[1] ? e.every[0] * 0.5 : e.every[1] * 0.7) + 0.5 }));
    this._pickMusic();
    if (this.onRoom) this.onRoom(this.roomName, cfg);
  }

  _makeBed(def, fade) {
    const build = BEDS[def.type];
    if (!build) { console.warn('[soundscape] unknown bed', def.type); return null; }
    const ctx = this.ctx, g = this._gain(0);
    g.connect(this.bedBus);
    const made = build(ctx, g, def, this.quality);
    const bed = { def, gain: g, stop: made.stop, update: made.update, on: false };
    this._setBed(bed, fade);
    return bed;
  }

  _bedWanted(b) { return !b.def.when || b.def.when.includes(this.time); }
  _setBed(b, secs) {
    const on = this._bedWanted(b);
    b.on = on;
    this._ramp(b.gain.gain, on ? (b.def.level ?? 0.05) * (TRIM[b.def.type] ?? 1) : 0, secs);
  }
  _updateBedLevels(secs) { for (const b of this.beds) this._setBed(b, secs); }

  _retireBed(b, fade) {
    b.on = false;
    this._ramp(b.gain.gain, 0, fade);
    const stop = () => { for (const s of b.stop) { try { s.stop(); } catch (e) {} } try { b.gain.disconnect(); } catch (e) {} };
    if (this._offline) return;
    setTimeout(stop, fade * 1000 + 300);
  }

  _swapReverb(key, fade) {
    const ctx = this.ctx, spec = REVERBS[key] || REVERBS.room;
    const [decay, tone, early, level] = spec;
    const conv = ctx.createConvolver();
    conv.buffer = reverbImpulse(ctx, this.quality === 'low' ? Math.min(decay, 1.5) : decay, tone, early);
    const g = this._gain(0);
    this.send.connect(conv); conv.connect(g); g.connect(this.reverbOut);
    this._ramp(g.gain, Math.min(1.4, level * 3.2), fade);
    const old = this._reverb;
    if (old) {
      this._ramp(old.g.gain, 0, fade);
      if (!this._offline) setTimeout(() => { try { this.send.disconnect(old.conv); old.conv.disconnect(); old.g.disconnect(); } catch (e) {} }, fade * 1000 + 500);
    }
    this._reverb = { conv, g };
  }
}
