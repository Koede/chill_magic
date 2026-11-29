// Wrenhaven ambience: one sound-and-weather module that every room shares.
//
// It plays the recorded layers in assets/audio (rain on the roof, at the window and the ambient bed,
// fire, wind, thunder, sea, room tone) and mixes them the way design bible section 10 describes:
//   - roof rain only in top-floor rooms (bedroom, Attic Loft, observatory, tower rooms)
//   - window patter that gets louder as you walk toward a window
//   - an ambient rain bed that thick walls muffle, nearly silent underground
//   - thunder 3 to 10 seconds after each lightning flash in a storm
//
// Usage (an ES module, no dependencies):
//
//   import { Ambience } from '../shared/ambience.js';
//   const amb = new Ambience({ base: '../../assets/audio/' });
//   startButton.onclick = () => amb.start();          // browsers need a click before sound
//   amb.setRoom({ roof: 'slate', windows: 1, fire: 'hearth', walls: 'thin' });
//   amb.setRain('steady');                            // 'off' | 'drizzle' | 'steady' | 'storm'
//   amb.setFire(0.8);                                 // 0 (out) .. 1 (roaring)
//   amb.setWindowDistance(2.5);                       // metres to the nearest window, each frame
//   amb.onLightning = (strength) => flashTheRoom(strength);
//
// Every change crossfades, so it's safe to call these every frame.

const RAIN_LEVELS = ['off', 'drizzle', 'steady', 'storm'];

export const ROOM_PRESETS = {
  // top floor, right under the slate: the signature rain room
  bedroom:   { roof: 'slate', windows: 1, fire: 'hearth', walls: 'thin',  sea: 0.35 },
  attic:     { roof: 'slate', windows: 0.6, fire: 'none', walls: 'thin',  sea: 0.2 },
  tower:     { roof: 'slate', windows: 1, fire: 'hearth', walls: 'thin',  sea: 0.45 },
  study:     { roof: 'none',  windows: 1, fire: 'hearth', walls: 'thick', sea: 0.15 },
  library:   { roof: 'none',  windows: 0.7, fire: 'hearth', walls: 'thick', sea: 0.1 },
  greenhouse:{ roof: 'glass', windows: 1, fire: 'none', walls: 'glass', sea: 0.3 },
  corridor:  { roof: 'none',  windows: 0.3, fire: 'none', walls: 'thick', sea: 0.05 },
  cellar:    { roof: 'none',  windows: 0, fire: 'none', walls: 'underground', sea: 0 },
};

// how much of the outside rain wash gets through the walls
const WALL_MUFFLE = { thin: 1, glass: 1, thick: 0.45, underground: 0.06 };
const WALL_LOWPASS = { thin: 9000, glass: 12000, thick: 2200, underground: 500 };

export class Ambience {
  constructor({ base = 'assets/audio/', volume = 0.8 } = {}) {
    this.base = base.endsWith('/') ? base : base + '/';
    this.volume = volume;
    this.rain = 'steady';
    this.fire = 0;
    this.windowDistance = 3;
    this.roofOpen = 0;                // 0 closed .. 1 wide open: the slates stop drumming and the rain is heard in the open
    this.room = { ...ROOM_PRESETS.bedroom };
    this.onLightning = null;
    this.started = false;
    this._buffers = new Map();
    this._layers = {};
    this._thunderTimer = null;
  }

  // ---------- public ----------

  async start() {
    if (this.started) return;
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    this.ctx = new AC();
    if (this.ctx.state === 'suspended') await this.ctx.resume();
    this.started = true;
    this.master = this._gain(this.volume);
    this.master.connect(this.ctx.destination);
    // the outside: everything heard through the walls goes through one low-pass
    this.outside = this.ctx.createBiquadFilter();
    this.outside.type = 'lowpass';
    this.outside.connect(this.master);
    this.roomTone = this._roomTone();
    this.roomTone.connect(this.master);
    await this._buildLayers();
    this._apply(0.01);
    this._scheduleThunder();
  }

  setRain(level) {
    if (!RAIN_LEVELS.includes(level)) throw new Error('rain must be one of ' + RAIN_LEVELS.join(', '));
    if (level === this.rain) return;
    this.rain = level;
    if (this.started) { this._swapRainBuffers(); this._apply(2.5); this._scheduleThunder(); }
  }

  setRoom(roomOrPreset) {
    const r = typeof roomOrPreset === 'string' ? ROOM_PRESETS[roomOrPreset] : roomOrPreset;
    if (!r) throw new Error('unknown room preset: ' + roomOrPreset);
    this.room = { ...this.room, ...r };
    if (this.started) { this._swapRainBuffers(); this._apply(1.5); }
  }

  // roofOpen 0..1 (a roof that winds open, like the bedroom's): safe to call every frame while it moves
  setRoofOpen(o) {
    o = Math.max(0, Math.min(1, +o || 0));
    if (Math.abs(o - this.roofOpen) < 0.01 && o !== 0 && o !== 1) return;
    this.roofOpen = o;
    if (this.started) { this._apply(0.4, ['roof', 'ambient', 'wind']); this._ramp(this.outside.frequency, this._lowpass(), 0.4); }
  }

  setFire(level) { this.fire = Math.max(0, Math.min(1, level)); if (this.started) this._apply(1.2); }

  setWindowDistance(metres) {
    this.windowDistance = Math.max(0, metres);
    if (this.started) this._apply(0.15, ['window']);
  }

  setVolume(v) { this.volume = v; if (this.started) this._ramp(this.master.gain, v, 0.3); }

  // one-shots: amb.play('candle/match_strike') or amb.play('foley/footstep_fir_', { variants: 4 })
  async play(name, { volume = 1, variants = 0, rate = 1 } = {}) {
    if (!this.started) return;
    const file = variants ? name + (1 + Math.floor(Math.random() * variants)) : name;
    const buf = await this._load(file);
    if (!buf) return;
    const src = this.ctx.createBufferSource();
    src.buffer = buf; src.playbackRate.value = rate * (0.97 + Math.random() * 0.06);
    const g = this._gain(volume);
    src.connect(g).connect(this.master);
    src.start();
    return src;
  }

  lightning(strength = 1) {
    if (this.onLightning) this.onLightning(strength);
    const delay = 3 + Math.random() * 7;   // bible: thunder 3-10 s after the flash
    const kind = delay < 5 ? 'near' : delay < 8 ? 'mid' : 'far';
    setTimeout(() => this.play('weather/thunder_' + kind, { volume: 0.9 * WALL_MUFFLE[this.room.walls] ** 0.5 }), delay * 1000);
  }

  stop() {
    clearTimeout(this._thunderTimer);
    if (this.ctx) this.ctx.close();
    this.started = false;
  }

  // ---------- internals ----------

  _gain(v) { const g = this.ctx.createGain(); g.gain.value = v; return g; }

  _ramp(param, v, secs) {
    const t = this.ctx.currentTime;
    param.cancelScheduledValues(t);
    param.setValueAtTime(param.value, t);
    param.linearRampToValueAtTime(v, t + secs);
  }

  async _load(name) {
    if (this._buffers.has(name)) return this._buffers.get(name);
    const p = fetch(this.base + name + '.ogg')
      .then(r => { if (!r.ok) throw new Error(r.status + ' ' + name); return r.arrayBuffer(); })
      .then(b => this.ctx.decodeAudioData(b))
      .catch(e => { console.warn('[ambience] could not load', name, e.message); return null; });
    this._buffers.set(name, p);
    return p;
  }

  _rainFile(kind) {
    const lv = this.rain === 'off' ? 'drizzle' : this.rain;
    if (kind === 'roof') return this.room.roof === 'glass' ? 'rain/rain_greenhouse_glass' : 'rain/rain_roof_slate_' + lv;
    if (kind === 'window') return 'rain/rain_window_' + lv;
    return 'rain/rain_ambient_' + lv;
  }

  async _buildLayers() {
    const defs = {
      roof:    { file: this._rainFile('roof'), out: this.master },
      window:  { file: this._rainFile('window'), out: this.master },
      ambient: { file: this._rainFile('ambient'), out: this.outside },
      wind:    { file: 'weather/wind_storm', out: this.outside },
      sea:     { file: 'castle/sea_surf_distant', out: this.outside },
      fire:    { file: 'fire/fire_hearth', out: this.master },
    };
    await Promise.all(Object.entries(defs).map(async ([k, d]) => {
      const g = this._gain(0);
      g.connect(d.out);
      this._layers[k] = { gain: g, file: null, src: null };
      await this._setLayerFile(k, d.file);
    }));
  }

  async _setLayerFile(key, file) {
    const L = this._layers[key];
    if (!L || L.file === file) return;
    L.file = file;
    const buf = await this._load(file);
    if (!buf || L.file !== file) return;
    // crossfade: the old source fades with a private gain while the new one comes up
    const src = this.ctx.createBufferSource();
    src.buffer = buf; src.loop = true;
    const fade = this._gain(0);
    src.connect(fade).connect(L.gain);
    src.start(0, Math.random() * buf.duration);
    this._ramp(fade.gain, 1, 2);
    if (L.src) {
      const old = L.src, oldFade = L.fade;
      this._ramp(oldFade.gain, 0, 2);
      setTimeout(() => { try { old.stop(); } catch (e) {} }, 2200);
    }
    L.src = src; L.fade = fade;
  }

  _swapRainBuffers() {
    for (const k of ['roof', 'window', 'ambient']) this._setLayerFile(k, this._rainFile(k));
  }

  _lowpass() {
    const base = WALL_LOWPASS[this.room.walls] ?? 9000;
    return base + (12000 - base) * this.roofOpen * (this.room.roof === 'none' ? 0 : 1);
  }

  _apply(secs, only) {
    const r = this.room, open = r.roof === 'none' ? 0 : this.roofOpen, on = this.rain !== 'off';
    const k = { off: 0, drizzle: 0.45, steady: 0.75, storm: 1 }[this.rain];
    const muffle = WALL_MUFFLE[r.walls] ?? 1;
    // the window layer falls off with distance: full within a metre, about a quarter at 4 m
    const near = (r.windows || 0) / (1 + Math.max(0, this.windowDistance - 1) * 0.9);
    const want = {
      roof: on && r.roof !== 'none' ? 0.9 * k * (1 - open) : 0,
      window: on ? 0.85 * near * (0.5 + 0.5 * k) : 0,
      ambient: on ? 0.6 * k * muffle * (1 + open) : 0,
      wind: this.rain === 'storm' ? 0.55 * muffle * (1 + 0.6 * open) : 0,
      sea: (r.sea || 0) * muffle,
      fire: r.fire === 'none' ? 0 : 0.75 * this.fire,
    };
    for (const [key, v] of Object.entries(want)) {
      if (only && !only.includes(key)) continue;
      const L = this._layers[key];
      if (L) this._ramp(L.gain.gain, v, secs);
    }
    if (!only) {
      this._ramp(this.outside.frequency, this._lowpass(), secs);
      // the room's own air is a touch louder when the rain is quiet
      this._ramp(this.roomTone.gain, on ? 0.05 : 0.09, secs);
    }
  }

  _scheduleThunder() {
    clearTimeout(this._thunderTimer);
    if (this.rain !== 'storm') return;
    const next = 14000 + Math.random() * 22000;
    this._thunderTimer = setTimeout(() => { this.lightning(0.6 + Math.random() * 0.4); this._scheduleThunder(); }, next);
  }

  // A quiet, warm room tone made on the spot: soft brown noise under 300 Hz.
  _roomTone() {
    const len = this.ctx.sampleRate * 6;
    const buf = this.ctx.createBuffer(1, len, this.ctx.sampleRate);
    const d = buf.getChannelData(0);
    let last = 0;
    for (let i = 0; i < len; i++) { last = (last + 0.02 * (Math.random() * 2 - 1)) / 1.02; d[i] = last * 3; }
    // fade the ends together so the loop doesn't click
    const x = this.ctx.sampleRate * 0.5;
    for (let i = 0; i < x; i++) { const f = i / x; d[i] = d[i] * f + d[len - x + i] * (1 - f); }
    const src = this.ctx.createBufferSource(); src.buffer = buf; src.loop = true;
    const lpf = this.ctx.createBiquadFilter(); lpf.type = 'lowpass'; lpf.frequency.value = 300;
    const g = this._gain(0);
    src.connect(lpf).connect(g); src.start();
    return g;
  }
}
