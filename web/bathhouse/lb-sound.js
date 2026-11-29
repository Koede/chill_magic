// Lantern Bath module SOUND: small synthesised voices (pops, pours, giggles, sighs, taps) on the kit's own audio context
// (E.amb.ctx, through E.amb.kit.dry / .wet), recorded one-shots through E.amb, and the room's loops: running water per source,
// surface choice, auto-scrub, foam fizz and Wynn's drift. No second AudioContext. Everything made is tracked and removed in dispose.
// Synths wait for a user gesture (E.amb only exists after one) and fall silent while the #snd button reads aria-pressed="false".
(function () { 'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
LB.modules.sound = function (LB) {
  const E = LB.E;
  const A = () => (E.amb && E.amb.started && E.amb.sfx) ? E.amb : null;
  const nop = () => {};
  const rnd = (a, b) => a + Math.random() * (b - a);
  const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
  const muted = () => { try { const b = document.getElementById('snd'); return !!b && b.getAttribute('aria-pressed') === 'false'; } catch (e) { return false; } };

  // ---- the synth graph, built lazily on the soundscape's context ----
  let G = null;                       // { ctx, mg, send, noise: { white, pink } }
  const tracked = [];                 // every long-lived node, disconnected in dispose
  const live = new Set();             // running one-shot sources, stopped in dispose
  let alive = true;
  const track = n => { tracked.push(n); return n; };
  function noiseBuf(ctx, pink) {
    const len = ctx.sampleRate * 2, buf = ctx.createBuffer(1, len, ctx.sampleRate), d = buf.getChannelData(0);
    let b0 = 0, b1 = 0, b2 = 0;
    for (let i = 0; i < len; i++) {
      const w = Math.random() * 2 - 1;
      if (pink) { b0 = 0.99765 * b0 + w * 0.099046; b1 = 0.963 * b1 + w * 0.2965164; b2 = 0.57 * b2 + w * 1.0526913; d[i] = (b0 + b1 + b2 + w * 0.1848) * 0.2; } else d[i] = w;
    }
    return buf;
  }
  function graph() {
    if (G) return G.ctx === (E.amb && E.amb.ctx) ? G : null;
    const a = A(); if (!a || !a.ctx || !a.kit || !alive) return null;
    const ctx = a.ctx, kit = a.kit;
    const mg = track(ctx.createGain()); mg.gain.value = muted() ? 0 : 1; mg.connect(kit.dry);
    const send = track(ctx.createGain()); send.gain.value = 0.35; mg.connect(send); if (kit.wet) send.connect(kit.wet);
    G = { ctx, mg, send, noise: { white: noiseBuf(ctx, false), pink: noiseBuf(ctx, true) } };
    return G;
  }
  // a one-shot chain: gain -> optional panner -> master gate; returns the input gain
  function shotOut(g, pan, level, wet) {
    const o = g.ctx.createGain(); o.gain.value = level; let n = o;
    if (g.ctx.createStereoPanner && pan) { const p = g.ctx.createStereoPanner(); p.pan.value = clamp(pan, -1, 1); o.connect(p); n = p; }
    n.connect(g.mg);
    if (wet !== undefined && wet > 0.35 && g.send) { const w = g.ctx.createGain(); w.gain.value = wet - 0.35; n.connect(w); w.connect(g.send); }
    return o;
  }
  function oneshot(src, t0, t1) { live.add(src); src.onended = () => { live.delete(src); try { src.disconnect(); } catch (e) {} }; src.start(t0); src.stop(t1); }
  function osc(g, type, f, t0, t1) { const o = g.ctx.createOscillator(); o.type = type; o.frequency.setValueAtTime(f, t0); oneshot(o, t0, t1); return o; }
  function noiseShot(g, kind, t0, t1) { const s = g.ctx.createBufferSource(); s.buffer = g.noise[kind || 'white']; s.loop = true; live.add(s); s.onended = () => { live.delete(s); try { s.disconnect(); } catch (e) {} }; s.start(t0, Math.random()); s.stop(t1); return s; }
  function env(param, t, peak, a, d) { param.setValueAtTime(0.0001, t); param.exponentialRampToValueAtTime(Math.max(0.0002, peak), t + a); param.exponentialRampToValueAtTime(0.0001, t + a + d); }

  // pan from a world position: dot(pos - camera, cameraRight) / 1.5
  function panOf(pos) {
    if (!pos || !E.camera) return 0;
    const m = E.camera.matrixWorld.elements;
    return clamp(((pos.x - m[12]) * m[0] + (pos.y - m[13]) * m[1] + (pos.z - m[14]) * m[2]) / 1.5, -1, 1);
  }
  const isGhost = who => { const e = LB.FOLK && LB.FOLK[who]; return who === 'wynn' || !!(e && e.ghost) || who === 'ghost'; };

  // ---- LB.snd ----
  const popT = new Float64Array(8); let popI = 0; let pops = 0;
  const pours = {};                   // key -> { src, bp, lfo, g, pan, target, level, vessel }
  const VESSEL_FILE = '../../web/assets/bulk-sounds/kettle/water-to-teapot';
  const sink = id => /^(lion|sink\d*)$/.test(id);

  const snd = {
    pop(pitch, level, pos) {
      const g = graph(); if (!g || muted()) return;
      const t = g.ctx.currentTime;
      if (t - popT[popI] < 1) return;                 // at most 8 a second: the oldest of the last eight is under a second old
      popT[popI] = t; popI = (popI + 1) & 7; pops++;
      pitch = pitch || 1; level = level === undefined ? 1 : level;
      const f0 = rnd(900, 1500) * pitch, o = osc(g, 'sine', f0, t, t + 0.09);
      o.frequency.exponentialRampToValueAtTime(300, t + 0.04);
      const out = shotOut(g, panOf(pos), 0.16 * level, 0.3); out.gain.setValueAtTime(0.0001, t);
      out.gain.exponentialRampToValueAtTime(0.16 * level, t + 0.004); out.gain.exponentialRampToValueAtTime(0.0001, t + 0.05);
      o.connect(out);
    },
    scrub(level, pos) { if (muted()) return; const a = A(); if (a) try { a.sfx('scrape', { level: level === undefined ? 0.12 : level, pan: panOf(pos), dur: rnd(0.35, 0.7) }); } catch (e) {} },
    pour(key, on, level, pos) {
      key = String(key && key.isObject3D ? (key.name || key.uuid) : key);
      level = clamp(level === undefined ? 0.5 : level, 0, 1);
      const p = pours[key];
      if (on) {
        const g = graph(); if (!g) return;
        const target = 0.02 + 0.04 * level, f = 900 + 1700 * level, pan = panOf(pos);
        if (p) { p.level = level; p.target = target; p.pan = pan; p.off = false;
          p.bp.frequency.setTargetAtTime(f, g.ctx.currentTime, 0.2); p.g.gain.setTargetAtTime(muted() ? 0 : target, g.ctx.currentTime, 0.15); if (p.pn) p.pn.pan.setTargetAtTime(pan, g.ctx.currentTime, 0.2); return; }
        const t = g.ctx.currentTime, src = g.ctx.createBufferSource(); src.buffer = g.noise.pink; src.loop = true; src.start(t, Math.random());
        const bp = g.ctx.createBiquadFilter(); bp.type = 'bandpass'; bp.Q.value = 0.9; bp.frequency.value = f;
        const lfo = g.ctx.createOscillator(); lfo.frequency.value = rnd(0.25, 0.5); const ld = g.ctx.createGain(); ld.gain.value = 350; lfo.connect(ld); ld.connect(bp.frequency); lfo.start(t);
        const gn = g.ctx.createGain(); gn.gain.setValueAtTime(0.0001, t); gn.gain.setTargetAtTime(target, t, 0.15);
        src.connect(bp); bp.connect(gn); let tail = gn, pn = null;
        if (g.ctx.createStereoPanner) { pn = g.ctx.createStereoPanner(); pn.pan.value = pan; gn.connect(pn); tail = pn; }
        tail.connect(g.mg);
        const e = { src, bp, lfo, ld, g: gn, pn, target, level, pan, off: false, ends: 0 };
        pours[key] = e;
        if (!sink(key)) {                               // a vessel: the recorded pour as well
          const a = A();
          if (a && !muted()) { const pr = a.play(VESSEL_FILE, { volume: 0.55 }); if (pr && pr.then) pr.then(s => { if (!s) a.play('tea/tea_pour', { volume: 0.55 }); }, nop); }
        }
      } else if (p && !p.off) {
        const g = graph(); p.off = true; if (!g) return;
        const t = g.ctx.currentTime; p.g.gain.cancelScheduledValues(t); p.g.gain.setTargetAtTime(0.0001, t, 0.12); p.ends = t + 0.9;
      }
    },
    splash(level, pos, big) {
      if (muted()) return; const a = A(); if (!a) return;
      level = level === undefined ? 0.3 : level;
      try { a.sfx('splash', { level: big ? Math.max(level, 0.45) : level, pan: panOf(pos) }); if (big) a.sfx('bubble', { level: 0.3, pan: panOf(pos), big: true }); } catch (e) {}
    },
    giggle(who) {
      const g = graph(); if (!g || muted()) return;
      const t = g.ctx.currentTime;
      if (isGhost(who)) {
        const o = osc(g, 'sine', 760, t, t + 0.75); o.frequency.exponentialRampToValueAtTime(620, t + 0.6);
        const trem = g.ctx.createOscillator(); trem.frequency.value = 9; const td = g.ctx.createGain(); td.gain.value = 0.4; const tg = g.ctx.createGain(); tg.gain.value = 0.6;
        trem.connect(td); td.connect(tg.gain); oneshot(trem, t, t + 0.75);
        const out = shotOut(g, 0, 0.1, 0.8); env(out.gain, t, 0.1, 0.12, 0.5); o.connect(tg); tg.connect(out);
        const nz = noiseShot(g, 'white', t, t + 0.7), bp = g.ctx.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 3200; bp.Q.value = 1.4;
        const ng = shotOut(g, 0, 0.03, 0.8); env(ng.gain, t, 0.03, 0.1, 0.5); nz.connect(bp); bp.connect(ng);
        const a = A(); if (a) try { a.sfx('chime', { level: 0.25, count: 2 }); } catch (e) {}
      } else {
        const lp = g.ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 1800;
        const out = shotOut(g, 0, 0.14, 0.4); lp.connect(out);
        for (let i = 0; i < 3; i++) {
          const s = t + i * 0.13, f = 470 * (1 + (i === 1 ? 0.06 : i === 2 ? -0.03 : 0)) * rnd(0.97, 1.03);
          const o = osc(g, 'triangle', f, s, s + 0.14); o.frequency.exponentialRampToValueAtTime(f * 0.88, s + 0.1);
          const bg = g.ctx.createGain(); env(bg.gain, s, 0.9 - i * 0.12, 0.012, 0.09); o.connect(bg); bg.connect(lp);
        }
      }
    },
    sigh(who) {
      const g = graph(); if (!g || muted()) return;
      const t = g.ctx.currentTime, gh = isGhost(who), nz = noiseShot(g, 'pink', t, t + 1.5);
      const bp = g.ctx.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = gh ? 520 : 600; bp.Q.value = gh ? 2.2 : 1.6;
      const out = shotOut(g, 0, gh ? 0.12 : 0.1, gh ? 0.8 : 0.35);
      out.gain.setValueAtTime(0.0001, t); out.gain.exponentialRampToValueAtTime(gh ? 0.12 : 0.1, t + 0.5); out.gain.exponentialRampToValueAtTime(0.0001, t + 1.1);
      nz.connect(bp); bp.connect(out);
    },
    chime(level) { if (muted()) return; const a = A(); if (a) try { a.sfx('chime', { level: level === undefined ? 0.05 : level }); } catch (e) {} },
    tap(kind) {
      if (muted()) return; const a = A(); if (!a) return;
      try {
        if (kind === 'creak') a.sfx('creak', { level: 0.2 });
        else if (kind === 'clank') a.sfx('clank', { level: 0.3 });
        else {                                           // 'open' / 'close': a clink and a short rush of noise
          a.sfx('clink', { level: kind === 'close' ? 0.22 : 0.28, pitch: kind === 'close' ? rnd(1500, 2100) : rnd(2200, 3000) });
          const g = graph(); if (g) { const t = g.ctx.currentTime, nz = noiseShot(g, 'white', t, t + 0.3), bp = g.ctx.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 1800; bp.Q.value = 0.8;
            const out = shotOut(g, 0, 0.05, 0.3); env(out.gain, t, 0.05, 0.02, kind === 'close' ? 0.08 : 0.2); nz.connect(bp); bp.connect(out); }
        }
      } catch (e) {}
    },
    cloth(level) { if (muted()) return; E.sfx('foley/cloth_blanket_', { variants: 2, volume: level === undefined ? 0.5 : level }); },
    voice(name, opts) { if (muted()) return; const a = A(); if (a) try { a.sfx(name, opts); } catch (e) {} },
    file(path, opts) { if (!muted()) E.sfx(path, opts); },
    ready: () => !!A(),
    // for tests: gate and loop gains, pop count
    debug() { const o = { muted: muted(), gate: G ? G.mg.gain.value : null, pops, pours: {}, voices: live.size }; for (const k in pours) o.pours[k] = { gain: pours[k].g.gain.value, off: pours[k].off }; return o; },
  };
  LB.snd = snd;

  // ---- per-frame: surface, auto-scrub, foam fizz, drift, mute gate, retiring pours ----
  let scrubT = 0, fizz = null, wasMuted = false, surf = '';
  const drift = {};                                       // id -> { x, z, d, fired }
  function ensureFizz(g) {
    if (fizz) return fizz;
    const s = g.ctx.createBufferSource(); s.buffer = g.noise.white; s.loop = true; s.start(g.ctx.currentTime, Math.random());
    const hp = g.ctx.createBiquadFilter(); hp.type = 'highpass'; hp.frequency.value = 3000;
    const gn = g.ctx.createGain(); gn.gain.value = 0; s.connect(hp); hp.connect(gn); gn.connect(g.mg);
    fizz = { s, hp, g: gn }; track(gn); return fizz;
  }
  function update(dt) {
    const a = A(); if (!a) return;
    const sc = LB.sc, P = E.player;
    // surface
    if (P && LB.ground) { const s = LB.ground(P.x, P.z) < -0.05 ? 'puddle' : 'marble'; if (s !== surf) { try { a.setSurface(s); surf = s; } catch (e) {} } }
    const g = graph(); if (!g) return;
    const t = g.ctx.currentTime, m = muted();
    // the #snd gate
    if (m !== wasMuted) { wasMuted = m; g.mg.gain.cancelScheduledValues(t); g.mg.gain.setTargetAtTime(m ? 0 : 1, t, 0.03); }
    // retire finished pours
    for (const k in pours) { const p = pours[k]; if (p.off && t >= p.ends) { try { p.src.stop(); p.lfo.stop(); } catch (e) {} [p.src, p.bp, p.lfo, p.ld, p.g, p.pn].forEach(n => { if (n) try { n.disconnect(); } catch (e) {} }); delete pours[k]; } }
    // auto-scrub, panned by the figure
    scrubT -= dt;
    if (scrubT <= 0) {
      scrubT = 0.35;
      for (const id in LB.FOLK) { const e = LB.FOLK[id]; if (e && e.scrub > 0.3 && e.f && e.f.scene) snd.scrub(0.10, e.f.scene.position); }
    }
    // foam fizz while seated
    const fz = ensureFizz(g), fl = LB.water ? LB.water.foamLevel || 0 : 0;
    fz.g.gain.setTargetAtTime(m || !(sc && sc.on) ? 0 : 0.015 * fl, t, 0.25);
    // Wynn (any ghost) drifting more than a metre in one glide
    for (const id in LB.FOLK) {
      const e = LB.FOLK[id]; if (!e || !e.ghost || !e.f || !e.f.scene) continue;
      const pos = e.f.scene.position, d = drift[id] || (drift[id] = { x: pos.x, z: pos.z, d: 0, fired: false });
      if (e.moving) { d.d += Math.hypot(pos.x - d.x, pos.z - d.z); if (d.d > 1 && !d.fired) { d.fired = true; if (!m) try { a.sfx('ghost', { level: 0.08, pan: panOf(pos) }); } catch (er) {} } }
      else { d.d = 0; d.fired = false; }
      d.x = pos.x; d.z = pos.z;
    }
  }

  function dispose() {
    alive = false;
    for (const k in pours) { const p = pours[k]; try { p.src.stop(); p.lfo.stop(); } catch (e) {} [p.src, p.bp, p.lfo, p.ld, p.g, p.pn].forEach(n => { if (n) try { n.disconnect(); } catch (e) {} }); delete pours[k]; }
    if (fizz) { try { fizz.s.stop(); } catch (e) {} try { fizz.s.disconnect(); fizz.hp.disconnect(); } catch (e) {} fizz = null; }
    live.forEach(s => { try { s.stop(); s.disconnect(); } catch (e) {} }); live.clear();
    tracked.forEach(n => { try { n.disconnect(); } catch (e) {} }); tracked.length = 0;
    G = null;
    const a = A(); if (a) try { a.setSurface(null); } catch (e) {}
  }

  return { update, onMood() {}, dispose };
};
})();
