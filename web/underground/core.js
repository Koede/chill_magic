/* Wrenhaven underground rooms: the shared engine.
 *
 * One small three.js toolkit for the Wine Cellar, the Dungeon Archive, the Lantern Nook, the Catacomb
 * Reading Chamber and the Rain Room, so they walk, look, light and sound the same. It is a plain script
 * (no ES modules) so the pages also work when opened straight from disk. Needs three.js r128.
 *
 * Conventions match web/bedroom and web/library: W A S D (Shift to hurry), drag to look, E to use things,
 * J for the journal, M for sound. On a phone, drag the left side to walk and the right side to look.
 * x runs east, z runs south (plan north is up on the blueprints), y is up, metres.
 */
(function () {
'use strict';
const KITMODE = new URLSearchParams(location.search).get('kit');
const T = (KITMODE && window.THREE170) ? window.THREE170 : THREE;
const MODERN = parseInt(T.REVISION, 10) >= 155, LI = MODERN ? Math.PI : 1;
if (MODERN) T.Color.prototype.convertSRGBToLinear = function () { return this; };
const setSRGB = t => { if (MODERN) t.colorSpace = T.SRGBColorSpace; else t.encoding = T.sRGBEncoding; };
let kit = null;
const UG = window.UG = {};
UG.T = T;
const $ = id => document.getElementById(id);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const rnd = (a, b) => a + Math.random() * (b - a);
const pick = a => a[Math.floor(Math.random() * a.length)];
UG.clamp = clamp; UG.lerp = lerp; UG.rnd = rnd; UG.pick = pick;
const q = new URLSearchParams(location.search);
UG.q = q; UG.shake = 0;

/* ------------------------------------------------------------------ state */
const S = UG.S = { started: false, busy: false, leaving: false, pageOpen: false, found: [], time: 0, frame: 0 };
const P = UG.P = { x: 0, z: 0, yaw: 0, pitch: 0, vx: 0, vz: 0, bob: 0, eye: 1.62, r: 0.22, y: 0 };
let renderer, scene, camera, clock;
const tickers = [];
const anims = [];
UG.tick = fn => { tickers.push(fn); return fn; };

/* ------------------------------------------------------------------ DOM and style */
const CSS = `
:root{color-scheme:dark;--night:#0a0b0f;--ink:#2a1d14;--paper:#e9dcc0;--paper-edge:#c9b48a;--candle:#f2b765;--mist:#c9d3d6;
--serif:"Iowan Old Style","Palatino Linotype",Palatino,"Book Antiqua",Georgia,serif;--hand:"Segoe Script","Bradley Hand","Snell Roundhand","Apple Chancery",cursive}
[hidden]{display:none!important}
html,body{height:100%}
body{margin:0;background:var(--night);color:var(--mist);font-family:var(--serif);overflow:hidden;-webkit-user-select:none;user-select:none;touch-action:none}
#view{position:fixed;inset:0;width:100%;height:100%;display:block}
#shade{position:fixed;inset:0;pointer-events:none;background:radial-gradient(ellipse at 50% 55%,transparent 42%,rgba(3,4,6,.66) 100%)}
#fade{position:fixed;inset:0;background:var(--night);opacity:0;pointer-events:none;transition:opacity .7s ease}
#fade.on{opacity:1}
#veil{position:fixed;inset:0;display:flex;flex-direction:column;align-items:flex-start;justify-content:flex-end;gap:14px;padding-block:8vh;padding-left:max(7vw,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));background:linear-gradient(180deg,rgba(10,11,15,.3),rgba(10,11,15,.92));transition:opacity 1.2s ease;overflow:auto}
#veil.gone{opacity:0;pointer-events:none}
#veil h1{margin:0;font-weight:400;font-size:clamp(34px,6vw,68px);letter-spacing:.01em;color:#efe6d2;text-wrap:balance;font-family:"Fell",var(--serif)}
#veil p{margin:0;max-width:46ch;font-size:16px;line-height:1.55;color:var(--mist)}
#veil .keys{font-size:14px;opacity:.8}
#enter{font:inherit;font-size:18px;color:var(--night);background:var(--candle);border:0;padding:12px 22px;border-radius:2px;cursor:pointer;margin-top:6px}
#enter:focus-visible,.ctl button:focus-visible,#hint:focus-visible,#pageBody button:focus-visible{outline:2px solid var(--candle);outline-offset:3px}
#hint{position:fixed;left:50%;bottom:calc(9vh + env(safe-area-inset-bottom,0px));transform:translateX(-50%);font:italic 18px/1.3 var(--serif);color:#f3ead6;text-shadow:0 1px 8px #000,0 0 2px #000;background:none;border:0;padding:10px 16px;opacity:0;transition:opacity .35s ease;cursor:pointer;white-space:nowrap;max-width:94vw;overflow:hidden;text-overflow:ellipsis;pointer-events:none}
#hint.on{opacity:1;pointer-events:auto}
#hint b{font-style:normal;font-weight:400;color:var(--candle);margin-right:.5em}
#note{position:fixed;right:max(16px,env(safe-area-inset-right,0px));top:calc(16px + env(safe-area-inset-top,0px));max-width:min(22em,calc(100vw - 32px));font:17px/1.4 "Hand",var(--hand);color:#f3ead6;text-shadow:0 1px 6px #000;opacity:0;transform:translateY(-6px);transition:opacity .8s ease,transform .8s ease;pointer-events:none;text-align:right}
#note.on{opacity:1;transform:none}
#note small{display:block;font:italic 13px var(--serif);opacity:.7;margin-top:2px}
.ctl{position:fixed;left:max(16px,env(safe-area-inset-left,0px));bottom:calc(14px + env(safe-area-inset-bottom,0px));display:flex;flex-wrap:wrap;gap:4px 14px;font-size:13px;opacity:.55;transition:opacity .3s;max-width:calc(100vw - 32px)}
.ctl:hover,.ctl:focus-within{opacity:1}
.ctl button{font:inherit;color:var(--mist);background:none;border:0;padding:6px 2px;cursor:pointer}
.ctl button[aria-pressed="true"]{color:var(--candle)}
.ctl span{align-self:center;opacity:.5}
#page{position:fixed;inset:0;display:flex;align-items:center;justify-content:center;padding-inline:max(16px,env(safe-area-inset-left,0px));background:rgba(6,7,10,.62)}
#pageBody{max-width:30em;max-height:82vh;overflow:auto;padding:34px 38px;color:var(--ink);background:linear-gradient(170deg,var(--paper),var(--paper-edge));box-shadow:0 18px 60px rgba(0,0,0,.6);font:19px/1.6 "Hand",var(--hand);transform:rotate(-.6deg);-webkit-user-select:text;user-select:text}
#pageBody p{margin:0 0 .9em}
#pageBody .date{font:italic 14px var(--serif);opacity:.7}
#pageBody ul{margin:0 0 .9em;padding-left:1.1em}
#pageBody small{display:block;margin-top:1.2em;font:italic 13px var(--serif);opacity:.6}
#pageBody .row{display:flex;flex-wrap:wrap;gap:8px;margin-top:1em}
#pageBody button{font:inherit;font-size:16px;color:var(--ink);background:rgba(42,29,20,.1);border:1px solid rgba(42,29,20,.45);padding:6px 14px;border-radius:2px;cursor:pointer}
#pageBody button:hover{background:rgba(42,29,20,.2)}
#pageBody input{font:inherit;font-size:18px;padding:6px 10px;border:1px solid rgba(42,29,20,.5);background:rgba(255,255,255,.4);color:var(--ink);width:min(12em,60vw);-webkit-user-select:text;user-select:text}
#where{position:fixed;left:max(16px,env(safe-area-inset-left,0px));top:calc(14px + env(safe-area-inset-top,0px));font:italic 14px var(--serif);color:var(--mist);opacity:.55;pointer-events:none}
#err{position:fixed;inset:auto 16px 16px;color:#ffb4a8;font:14px var(--serif);background:rgba(0,0,0,.6);padding:6px 10px}
#stick{position:fixed;width:96px;height:96px;margin:-48px 0 0 -48px;border:1px solid rgba(243,234,214,.25);border-radius:50%;pointer-events:none;opacity:0;transition:opacity .2s}
#stick i{position:absolute;left:50%;top:50%;width:36px;height:36px;margin:-18px;border-radius:50%;background:rgba(243,234,214,.22)}
@media (max-width:520px){#pageBody{padding:24px 22px;font-size:17px}}
@media (prefers-reduced-motion:reduce){#fade,#veil,#hint,#note{transition:none}}
@font-face{font-family:"Fell";src:local("IM FELL English"),local("IM Fell English")}
`;

function buildDOM(cfg) {
  const st = document.createElement('style'); st.textContent = CSS; document.head.appendChild(st);
  document.body.insertAdjacentHTML('beforeend', `
<canvas id="view" aria-label="${cfg.aria || cfg.title}"></canvas><div id="shade"></div><div id="fade"></div>
<div id="where" hidden></div>
<button id="hint" type="button" tabindex="-1"></button>
<div id="note" aria-live="polite"></div>
<div id="stick" hidden><i></i></div>
<div class="ctl" id="ctl" hidden>${(cfg.buttons || []).map(b => `<button type="button" id="${b.id}" aria-pressed="${b.on ? 'true' : 'false'}">${b.label}</button><span>·</span>`).join('')}
<button type="button" id="jr">journal</button><span>·</span><button type="button" id="snd" aria-pressed="true">sound</button></div>
<div id="page" hidden><article id="pageBody"></article></div>
<div id="veil"><h1>${cfg.title}</h1><p>${cfg.intro}</p>
<p class="keys">Walk with W A S D (Shift to hurry). Drag to look. E does whatever your hands would do. J opens your journal. On a phone, drag the left side to walk and the right side to look, and tap the words at the bottom to use things.</p>
<button id="enter" type="button">${cfg.enter || 'Come in'}</button></div><div id="err" hidden></div>`);
}

/* ------------------------------------------------------------------ notes, pages, journal */
let noteTimer = 0;
UG.note = function (html, ms) { const n = $('note'); n.innerHTML = html; n.classList.add('on'); clearTimeout(noteTimer); noteTimer = setTimeout(() => n.classList.remove('on'), ms || 4600); };
let pageClose = null;
UG.page = function (html, opts) {
  opts = opts || {};
  const body = $('pageBody');
  body.innerHTML = html;
  const row = document.createElement('div'); row.className = 'row';
  (opts.buttons || []).forEach(b => { const e = document.createElement('button'); e.type = 'button'; e.textContent = b.label; e.onclick = ev => { ev.stopPropagation(); if (b.keep !== true) UG.closePage(); b.fn && b.fn(); }; row.appendChild(e); });
  if (opts.input) {
    const inp = document.createElement('input'); inp.type = 'text'; inp.id = 'pageInput'; inp.placeholder = opts.input.placeholder || ''; inp.autocomplete = 'off'; inp.autocapitalize = 'off'; inp.spellcheck = false;
    const go = document.createElement('button'); go.type = 'button'; go.textContent = opts.input.label || 'Say it';
    const submit = () => { const v = inp.value.trim(); if (!v) return; if (opts.input.fn(v) !== false) UG.closePage(); };
    go.onclick = ev => { ev.stopPropagation(); submit(); };
    inp.addEventListener('keydown', ev => { ev.stopPropagation(); if (ev.key === 'Enter') submit(); if (ev.key === 'Escape') UG.closePage(); });
    row.prepend(go); row.prepend(inp);
    setTimeout(() => inp.focus(), 50);
  }
  if (row.childNodes.length) body.appendChild(row);
  if (!opts.input) { const s = document.createElement('small'); s.textContent = 'E or click to close'; body.appendChild(s); }
  pageClose = opts.onClose || null;
  $('page').hidden = false; S.pageOpen = true;
  UG.sfx('paper/paper_handle', { volume: 0.7 });
};
UG.closePage = function () { if (!S.pageOpen) return; $('page').hidden = true; S.pageOpen = false; const f = pageClose; pageClose = null; f && f(); };
UG.journalDefs = {};
UG.found = function (id, line) {
  if (S.found.includes(id)) return false;
  S.found.push(id);
  try { localStorage.setItem('wrenhaven.found.' + UG.cfg.id, JSON.stringify(S.found)); } catch (e) {}
  UG.note(line + '<small>noted in your journal</small>', 6200);
  return true;
};
UG.openJournal = function () {
  const rows = S.found.map(id => '<li>' + (UG.journalDefs[id] || id) + '</li>').join('');
  UG.page('<p class="date">Your journal, ' + UG.cfg.title.toLowerCase() + '</p>' + (rows ? '<ul>' + rows + '</ul>' : '<p>Nothing written here yet. Look at everything twice, and touch the things that look like they want touching.</p>') +
    '<p class="date">' + S.found.length + ' found here</p>');
};

/* ------------------------------------------------------------------ going to other rooms */
UG.leaveTo = function (url, stuckText, onStuck) {
  if (S.leaving) return; S.leaving = true; S.busy = true; $('fade').classList.add('on');
  const go = () => { location.href = url; };
  const back = () => { $('fade').classList.remove('on'); S.busy = false; S.leaving = false; UG.note(stuckText, 5200); onStuck && onStuck(); };
  if (!/^https?:$/.test(location.protocol)) { // from disk: only the pages we know are built
    const known = (UG.cfg.built || []).some(b => url.split('?')[0].indexOf(b) >= 0);
    return known ? setTimeout(go, 650) : setTimeout(back, 650);
  }
  setTimeout(() => fetch(url.split('?')[0], { method: 'GET', cache: 'no-store' }).then(r => r.ok ? go() : back()).catch(back), 450);
};

/* ------------------------------------------------------------------ audio (shares web/shared/ambience.js) */
let amb = null, ctx = null;
UG.amb = () => amb;
UG.sfx = function (name, o) { if (amb && amb.started) return amb.play(name, o || {}); };
UG.sfxRand = function (names, o) { return UG.sfx(pick(names), o); };
function synthBus() { return amb && amb.started ? { ctx: amb.ctx, out: amb.master } : null; }
UG.synth = {
  // a drop of water landing: a short falling sine blip with a little echo
  drip(vol) { const b = synthBus(); if (!b) return; const c = b.ctx, t = c.currentTime, o = c.createOscillator(), g = c.createGain(); o.type = 'sine'; o.frequency.setValueAtTime(rnd(1500, 2300), t); o.frequency.exponentialRampToValueAtTime(rnd(500, 800), t + 0.12);
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime((vol || .1), t + 0.004); g.gain.exponentialRampToValueAtTime(0.0001, t + 0.35); o.connect(g);
    const d = c.createDelay(); d.delayTime.value = 0.17; const fb = c.createGain(); fb.gain.value = 0.35; g.connect(d); d.connect(fb); fb.connect(d); const wet = c.createGain(); wet.gain.value = 0.5; d.connect(wet); wet.connect(b.out); g.connect(b.out); o.start(t); o.stop(t + 1.2); },
  // knuckles on wood: pitch tells a hollow cask from a full one
  knock(pitch, vol) { const b = synthBus(); if (!b) return; const c = b.ctx; for (let i = 0; i < 2; i++) { const t = c.currentTime + i * 0.16, o = c.createOscillator(), g = c.createGain(); o.type = 'triangle'; o.frequency.setValueAtTime(pitch, t); o.frequency.exponentialRampToValueAtTime(pitch * 0.6, t + 0.12);
      g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol || .5, t + 0.003); g.gain.exponentialRampToValueAtTime(0.0001, t + 0.22); o.connect(g).connect(b.out); o.start(t); o.stop(t + 0.3); } },
  pop(vol) { const b = synthBus(); if (!b) return; const c = b.ctx, t = c.currentTime, o = c.createOscillator(), g = c.createGain(); o.type = 'sine'; o.frequency.setValueAtTime(420, t); o.frequency.exponentialRampToValueAtTime(110, t + 0.09); g.gain.setValueAtTime(vol || .5, t); g.gain.exponentialRampToValueAtTime(0.0001, t + 0.14); o.connect(g).connect(b.out); o.start(t); o.stop(t + 0.2); },
  // a soft bell-ish chord, for things that wake up
  chime(freqs, vol, len) { const b = synthBus(); if (!b) return; const c = b.ctx; (freqs || [523, 659, 784]).forEach((f, i) => { const t = c.currentTime + i * 0.09, o = c.createOscillator(), g = c.createGain(); o.type = 'sine'; o.frequency.value = f; g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime((vol || .12), t + 0.02); g.gain.exponentialRampToValueAtTime(0.0001, t + (len || 2.2)); o.connect(g).connect(b.out); o.start(t); o.stop(t + (len || 2.2) + .1); }); },
  // stone or iron dragging: filtered noise with a sweep
  scrape(dur, lo, hi, vol) { const b = synthBus(); if (!b) return; const c = b.ctx, n = Math.floor(c.sampleRate * dur), buf = c.createBuffer(1, n, c.sampleRate), d = buf.getChannelData(0); for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * (0.5 + 0.5 * Math.sin(i / 900));
    const s = c.createBufferSource(); s.buffer = buf; const f = c.createBiquadFilter(); f.type = 'bandpass'; f.Q.value = 2.5; const t = c.currentTime; f.frequency.setValueAtTime(lo || 140, t); f.frequency.linearRampToValueAtTime(hi || 260, t + dur);
    const g = c.createGain(); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol || .35, t + 0.15); g.gain.linearRampToValueAtTime(0, t + dur); s.connect(f).connect(g).connect(b.out); s.start(t); },
  thud(vol) { const b = synthBus(); if (!b) return; const c = b.ctx, t = c.currentTime, o = c.createOscillator(), g = c.createGain(); o.type = 'sine'; o.frequency.setValueAtTime(90, t); o.frequency.exponentialRampToValueAtTime(38, t + 0.25); g.gain.setValueAtTime(vol || .6, t); g.gain.exponentialRampToValueAtTime(0.0001, t + 0.4); o.connect(g).connect(b.out); o.start(t); o.stop(t + 0.5); },
  // a faint breathy whisper for the ghost: band-passed noise swelling and fading
  whisper(dur, vol) { const b = synthBus(); if (!b) return; const c = b.ctx, n = Math.floor(c.sampleRate * dur), buf = c.createBuffer(1, n, c.sampleRate), d = buf.getChannelData(0); for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
    const s = c.createBufferSource(); s.buffer = buf; const f = c.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 1800; f.Q.value = 3; const g = c.createGain(), t = c.currentTime; g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol || .08, t + dur * .4); g.gain.linearRampToValueAtTime(0, t + dur); s.connect(f).connect(g).connect(b.out); s.start(t); }
};

async function startAudio() {
  if (q.get('mute') === '1' || typeof UGAmbienceBase === 'undefined') return;
  try {
    const A = window.UGAmbienceBase;
    class UGAmb extends A {
      async _load(name) {
        if (this._buffers.has(name)) return this._buffers.get(name);
        const bundled = window.UG_ASSETS && UG_ASSETS.audio && UG_ASSETS.audio[name];
        const p = fetch(bundled || (this.base + name + '.ogg'))
          .then(r => { if (!r.ok) throw new Error(r.status); return r.arrayBuffer(); })
          .then(b => this.ctx.decodeAudioData(b))
          .catch(e => { return null; });
        this._buffers.set(name, p); return p;
      }
    }
    const SSKEY = { 'wine-cellar': 'cellar', 'dungeon-archive': 'archive', 'catacomb': 'catacomb', 'lantern-nook': 'lanternnook', 'rain-room': 'rainroom' }[UG.cfg.id];
    if (window.UGSoundscape && SSKEY && q.get('ss') !== '0') {
      class UGSS extends window.UGSoundscape { async _load(name) { return UGAmb.prototype._load.call(this, name); } }
      amb = new UGSS({ base: UG.assetBase + 'audio/', volume: 0.8 });
      await amb.start(); ctx = amb.ctx; amb.goTo(SSKEY, { fade: 0.5 }); UG.soundscape = true;
      return;
    }
    amb = new UGAmb({ base: UG.assetBase + 'audio/', volume: 0.8 });
    await amb.start();
    ctx = amb.ctx;
    const r = UG.cfg.room;
    if (r) amb.setRoom(r);
    amb.rain = UG.cfg.rain || 'off';
    amb.setRain && amb.setRain(UG.cfg.rain || 'off');
    amb.setFire(UG.cfg.fire == null ? 0 : UG.cfg.fire);
    if (UG.cfg.onAudio) UG.cfg.onAudio(amb);
  } catch (e) { console.warn('audio unavailable', e); }
}

/* ------------------------------------------------------------------ canvas helpers and procedural textures */
UG.canvas = function (w, h) { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; };
UG.canvasTex = function (c, srgb) { const t = new T.CanvasTexture(c); if (srgb !== false) setSRGB(t); t.anisotropy = 4; return t; };

function heightToNormal(h, w, hh, strength) { // Sobel
  const c = UG.canvas(w, hh), x = c.getContext('2d'), img = x.createImageData(w, hh);
  const H = (i, j) => h[((j + hh) % hh) * w + ((i + w) % w)];
  for (let j = 0; j < hh; j++) for (let i = 0; i < w; i++) {
    const dx = (H(i + 1, j - 1) + 2 * H(i + 1, j) + H(i + 1, j + 1)) - (H(i - 1, j - 1) + 2 * H(i - 1, j) + H(i - 1, j + 1));
    const dy = (H(i - 1, j + 1) + 2 * H(i, j + 1) + H(i + 1, j + 1)) - (H(i - 1, j - 1) + 2 * H(i, j - 1) + H(i + 1, j - 1));
    let nx = -dx * strength, ny = dy * strength, nz = 1; const l = Math.hypot(nx, ny, nz); nx /= l; ny /= l; nz /= l;
    const o = (j * w + i) * 4; img.data[o] = (nx * .5 + .5) * 255; img.data[o + 1] = (ny * .5 + .5) * 255; img.data[o + 2] = (nz * .5 + .5) * 255; img.data[o + 3] = 255;
  }
  x.putImageData(img, 0, 0); return c;
}
let _seed = 7; const srand = () => (_seed = (_seed * 16807) % 2147483647) / 2147483647;
// hand-laid brick: albedo, normal and roughness, tiling. rows of bricks with mortar, each a slightly different red.
UG.brickSet = function (opts) {
  opts = opts || {}; const W = 512, H = 512, rows = opts.rows || 8, cols = opts.cols || 4, mort = 7; _seed = opts.seed || 11;
  const a = UG.canvas(W, H), ax = a.getContext('2d'), r = UG.canvas(W, H), rx = r.getContext('2d'), hm = new Float32Array(W * H).fill(0);
  ax.fillStyle = opts.mortar || '#6f675c'; ax.fillRect(0, 0, W, H); rx.fillStyle = '#e8e8e8'; rx.fillRect(0, 0, W, H);
  const bh = H / rows, bw = W / cols, base = opts.tone || [128, 62, 46];
  for (let j = 0; j < rows; j++) for (let i = -1; i < cols; i++) {
    const x0 = i * bw + (j % 2 ? bw / 2 : 0) + mort / 2, y0 = j * bh + mort / 2, w = bw - mort, h = bh - mort, v = (srand() - .5) * 46, dark = srand() < .12 ? -30 : 0;
    const col = `rgb(${clamp(base[0] + v + dark, 0, 255) | 0},${clamp(base[1] + v * .6 + dark, 0, 255) | 0},${clamp(base[2] + v * .5 + dark, 0, 255) | 0})`;
    ax.fillStyle = col; ax.fillRect(x0, y0, w, h); ax.fillStyle = 'rgba(0,0,0,.10)'; ax.fillRect(x0, y0 + h - 4, w, 4);
    rx.fillStyle = `rgb(${190 + srand() * 50 | 0},${190 + srand() * 50 | 0},${190 + srand() * 50 | 0})`; rx.fillRect(x0, y0, w, h);
    for (let n = 0; n < 40; n++) { ax.fillStyle = `rgba(${srand() < .5 ? '20,10,5' : '200,170,130'},${srand() * .12})`; ax.fillRect(x0 + srand() * w, y0 + srand() * h, 2 + srand() * 8, 1 + srand() * 3); }
    for (let yy = Math.max(0, y0 | 0); yy < Math.min(H, (y0 + h) | 0); yy++) for (let xx = Math.max(0, x0 | 0); xx < Math.min(W, (x0 + w) | 0); xx++) {
      const e = Math.min(xx - x0, x0 + w - xx, yy - y0, y0 + h - yy); hm[yy * W + xx] = Math.min(1, e / 3) * 4 + srand() * 0.9;
    }
  }
  const al = ax.getImageData(0, 0, W, H); for (let i = 0; i < W * H; i++) { const k = (srand() - .5) * 14; al.data[i * 4] += k; al.data[i * 4 + 1] += k; al.data[i * 4 + 2] += k; } ax.putImageData(al, 0, 0);
  const rep = t => { t.wrapS = t.wrapT = T.RepeatWrapping; return t; };
  return { a: rep(UG.canvasTex(a)), n: rep(UG.canvasTex(heightToNormal(hm, W, H, 1.1), false)), r: rep(UG.canvasTex(r, false)) };
};
// a sheet of carved rune glyphs: drawn lines on stone, with a matching emissive map
UG.runeSheet = function (w, h, cols, rows, seed) {
  _seed = seed || 5; const a = UG.canvas(w, h), x = a.getContext('2d'); x.clearRect(0, 0, w, h); x.strokeStyle = '#fff'; x.lineWidth = Math.max(2, w / 220); x.lineCap = 'round'; x.lineJoin = 'round';
  const cw = w / cols, ch = h / rows;
  for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) {
    if (srand() < .25) continue; const cx = i * cw + cw / 2, cy = j * ch + ch / 2, s = Math.min(cw, ch) * .32; x.beginPath();
    const n = 3 + (srand() * 3 | 0); let px = cx + (srand() - .5) * s, py = cy - s; x.moveTo(px, py);
    for (let k = 0; k < n; k++) { px = cx + (srand() - .5) * s * 1.6; py = cy + (srand() * 2 - 1) * s; x.lineTo(px, py); if (srand() < .3) x.moveTo(cx, cy + (srand() - .5) * s); }
    x.stroke();
  }
  return a;
};
UG.textTex = function (lines, w, h, o) {
  o = o || {}; const c = UG.canvas(w, h), x = c.getContext('2d');
  if (o.bg) { x.fillStyle = o.bg; x.fillRect(0, 0, w, h); }
  x.fillStyle = o.color || '#2a1d14'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.font = o.font || `${Math.round(h / (lines.length + 1.2))}px "Hand","Segoe Script","Bradley Hand",cursive`;
  (Array.isArray(lines) ? lines : [lines]).forEach((l, i, a) => x.fillText(l, w / 2, h * (i + 1) / (a.length + 1)));
  return UG.canvasTex(c);
};
let _glowTex, _flameTex, _dotTex;
UG.glowTex = function () { if (_glowTex) return _glowTex; const c = UG.canvas(128, 128), x = c.getContext('2d'), g = x.createRadialGradient(64, 64, 0, 64, 64, 64); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(.25, 'rgba(255,255,255,.35)'); g.addColorStop(.6, 'rgba(255,255,255,.08)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 128, 128); return _glowTex = UG.canvasTex(c); };
UG.flameTex = function () { if (_flameTex) return _flameTex; const c = UG.canvas(64, 128), x = c.getContext('2d'); x.translate(32, 120); const g = x.createRadialGradient(0, -34, 2, 0, -36, 40); g.addColorStop(0, 'rgba(255,250,225,1)'); g.addColorStop(.35, 'rgba(255,200,110,.95)'); g.addColorStop(.75, 'rgba(255,120,30,.45)'); g.addColorStop(1, 'rgba(255,90,10,0)'); x.fillStyle = g;
  x.beginPath(); x.moveTo(0, 0); x.bezierCurveTo(-24, -26, -16, -62, 0, -112); x.bezierCurveTo(16, -62, 24, -26, 0, 0); x.fill(); return _flameTex = UG.canvasTex(c); };
UG.dotTex = function () { if (_dotTex) return _dotTex; const c = UG.canvas(32, 32), x = c.getContext('2d'), g = x.createRadialGradient(16, 16, 0, 16, 16, 16); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 32, 32); return _dotTex = UG.canvasTex(c); };

/* ------------------------------------------------------------------ photo PBR textures and materials */
const texLoader = new T.TextureLoader();
const texCache = {};
UG.assetBase = '../../assets/';
function loadTex(name, kind, cb) {
  const key = name + ':' + kind; if (texCache[key]) { cb && cb(texCache[key]); return texCache[key]; }
  const bundled = window.UG_ASSETS && UG_ASSETS.tex && UG_ASSETS.tex[name] && UG_ASSETS.tex[name][kind];
  const url = bundled || UG.assetBase + 'textures/' + name + '/' + { a: 'albedo', n: 'normal', r: 'rough' }[kind] + '.jpg';
  const t = texLoader.load(url, tex => { cb && cb(tex); }, undefined, () => { /* leave the flat colour */ });
  t.wrapS = t.wrapT = T.RepeatWrapping; if (renderer) t.anisotropy = Math.min(8, renderer.capabilities.getMaxAnisotropy());
  if (kind === 'a') setSRGB(t);
  return texCache[key] = t;
}
// name -> a photo set and how big one tile is in metres
const SETS = {
  stone:   { set: 'rustic_stone_wall', tile: 1.8, color: 0xb8b0a4, metal: 0 },
  slate:   { set: 'castle_wall_slates', tile: 1.8, color: 0xa8a8a8, metal: 0 },
  basalt:  { set: 'basalt_wall', tile: 1.6, color: 0xa09c98, metal: 0 },
  flag:    { set: 'monastery_stone_floor', tile: 1.6, color: 0xb0aaa0, metal: 0 },
  flag2:   { set: 'flagstone_floor', tile: 1.4, color: 0xa8a49c, metal: 0 },
  slatefl: { set: 'slate_floor', tile: 1.4, color: 0x8c8c90, metal: 0 },
  floor:   { set: 'old_wood_floor', tile: 1.6, color: 0xc8b8a4, metal: 0 },
  dark:    { set: 'dark_wood', tile: 1.2, color: 0xb8a898, metal: 0 },
  oak:     { set: 'oak', tile: 1.0, color: 0xd8c4a4, metal: 0 },
  plank:   { set: 'rough_pine_door', tile: 1.2, color: 0xc0aa90, metal: 0 },
  panel:   { set: 'wooden_panels', tile: 1.2, color: 0xd0b894, metal: 0 },
  cedar:   { set: 'japanese_cedar_planks', tile: 1.2, color: 0xd0a888, metal: 0 },
  brass:   { set: 'brass_aged', tile: 0.6, color: 0xffe0a8, metal: 0.9 },
  iron:    { set: 'cast_iron', tile: 0.8, color: 0xa0a0a4, metal: 0.85 },
  parch:   { set: 'parchment', tile: 0.6, color: 0xe8dcc4, metal: 0 },
  paper:   { set: 'paper005', tile: 0.6, color: 0xe0d4b8, metal: 0 },
  moss:    { set: 'moss_velvet', tile: 0.5, color: 0xa8b890, metal: 0 },
  fleece:  { set: 'knitted_fleece', tile: 0.5, color: 0xe0d0b8, metal: 0 },
  boucle:  { set: 'wool_boucle', tile: 0.5, color: 0xd8c8b0, metal: 0 },
  linen:   { set: 'rough_linen', tile: 0.5, color: 0xe8dcc4, metal: 0 },
  quilt:   { set: 'patchwork_quilt', tile: 0.7, color: 0xe0d0b8, metal: 0 },
  plaster: { set: 'clay_plaster', tile: 1.6, color: 0xd8c4a0, metal: 0 },
  leather: { set: 'leather_tan', tile: 0.5, color: 0xc89870, metal: 0 },
  cloth:   { set: 'book_pattern', tile: 0.3, color: 0xffffff, metal: 0 }
};
UG.sets = SETS;
const matCache = {};
// UG.mat('stone', { color: 0x..., rough: 1, tint, emissive })
UG.mat = function (key, o) {
  o = o || {}; const ck = key + JSON.stringify(o); if (matCache[ck]) return matCache[ck];
  const d = SETS[key]; let m;
  if (!d) { m = new T.MeshStandardMaterial({ color: o.color != null ? o.color : 0x888888, roughness: o.rough != null ? o.rough : .9, metalness: o.metal || 0 }); }
  else {
    m = new T.MeshStandardMaterial({ color: o.color != null ? o.color : d.color, roughness: o.rough != null ? o.rough : 1, metalness: o.metal != null ? o.metal : d.metal });
    loadTex(d.set, 'a', t => { m.map = t; m.needsUpdate = true; });
    loadTex(d.set, 'n', t => { m.normalMap = t; m.normalScale = new T.Vector2(o.nscale || 1, o.nscale || 1); m.needsUpdate = true; });
    loadTex(d.set, 'r', t => { m.roughnessMap = t; m.needsUpdate = true; });
    m.userData.tile = d.tile * (o.tile || 1);
  }
  if (o.emissive != null) { m.emissive = new T.Color(o.emissive); m.emissiveIntensity = o.ei != null ? o.ei : 1; }
  if (o.transparent) { m.transparent = true; m.opacity = o.opacity != null ? o.opacity : .5; m.depthWrite = false; }
  if (o.side) m.side = o.side;
  m.envMapIntensity = o.env != null ? o.env : 0.5;
  m.userData.key = key; return matCache[ck] = m;
};
UG.proc = function (set, o) { // a procedural PBR set (brick) as a material; its tile size is 2 m by default
  o = o || {}; const m = new T.MeshStandardMaterial({ map: set.a, normalMap: set.n, roughnessMap: set.r, roughness: 1, metalness: 0, color: o.color != null ? o.color : 0xffffff });
  m.userData.tile = o.tile || 2; m.userData.proc = true; m.envMapIntensity = .4; return m;
};
UG.flat = function (color, rough, metal, o) { o = o || {}; const m = new T.MeshStandardMaterial({ color, roughness: rough != null ? rough : .8, metalness: metal || 0 }); m.color.convertSRGBToLinear(); if (o.emissive) { m.emissive = new T.Color(o.emissive); m.emissive.convertSRGBToLinear(); m.emissiveIntensity = o.ei || 1; } if (o.opacity != null) { m.transparent = true; m.opacity = o.opacity; m.depthWrite = o.depthWrite != null ? o.depthWrite : false; } m.envMapIntensity = o.env != null ? o.env : .5; return m; };
UG.glass = function (color, op) { const m = new T.MeshStandardMaterial({ color: color || 0x203830, roughness: .08, metalness: .1, transparent: true, opacity: op || .72 }); m.envMapIntensity = 1.4; return m; };

/* ------------------------------------------------------------------ geometry helpers: world-scaled UVs */
function worldUV(geo, tile, ox, oz) { // box-projected UVs in metres / tile, so a texture keeps its real size on every wall
  const p = geo.attributes.position, n = geo.attributes.normal, uv = geo.attributes.uv; ox = ox || 0; oz = oz || 0;
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), z = p.getZ(i), ax = Math.abs(n.getX(i)), ay = Math.abs(n.getY(i)), az = Math.abs(n.getZ(i));
    let u, v; if (ay >= ax && ay >= az) { u = x; v = z; } else if (ax >= az) { u = z; v = y; } else { u = x; v = y; }
    uv.setXY(i, (u + ox) / tile, (v + oz) / tile);
  }
  uv.needsUpdate = true; return geo;
}
UG.worldUV = worldUV;
function scene_add(o, parent) { (parent || scene).add(o); return o; }
// UG.box(w,h,d, material, x,y,z, {parent, cast, receive, tile})   (x,y,z is the centre)
UG.box = function (w, h, d, mat, x, y, z, o) {
  o = o || {}; const g = new T.BoxGeometry(w, h, d); const tile = (mat.userData && mat.userData.tile) || 1.5;
  worldUV(g, o.tile || tile, o.ox != null ? o.ox : rnd(0, 3), o.oz != null ? o.oz : rnd(0, 3));
  const m = new T.Mesh(g, mat); m.position.set(x || 0, y || 0, z || 0); m.castShadow = o.cast !== false; m.receiveShadow = o.receive !== false;
  if (o.rx) m.rotation.x = o.rx; if (o.ry) m.rotation.y = o.ry; if (o.rz) m.rotation.z = o.rz;
  return scene_add(m, o.parent);
};
// a box from corner to corner
UG.boxAt = function (x0, y0, z0, x1, y1, z1, mat, o) { return UG.box(Math.abs(x1 - x0), Math.abs(y1 - y0), Math.abs(z1 - z0), mat, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, o); };
UG.cyl = function (rt, rb, h, seg, mat, x, y, z, o) {
  o = o || {}; const g = new T.CylinderGeometry(rt, rb, h, seg || 16, 1, !!o.open); const tile = (mat.userData && mat.userData.tile) || 1.5; const p = g.attributes.position, uv = g.attributes.uv, n = g.attributes.normal;
  for (let i = 0; i < p.count; i++) { if (Math.abs(n.getY(i)) > .9) uv.setXY(i, p.getX(i) / tile + .5, p.getZ(i) / tile + .5); else uv.setXY(i, Math.atan2(p.getX(i), p.getZ(i)) * Math.max(rt, rb) / tile, p.getY(i) / tile); }
  const m = new T.Mesh(g, mat); m.position.set(x || 0, y || 0, z || 0); m.castShadow = o.cast !== false; m.receiveShadow = o.receive !== false;
  if (o.rx) m.rotation.x = o.rx; if (o.rz) m.rotation.z = o.rz; if (o.ry) m.rotation.y = o.ry;
  return scene_add(m, o.parent);
};
UG.sphere = function (r, mat, x, y, z, o) { o = o || {}; const m = new T.Mesh(new T.SphereGeometry(r, o.seg || 16, o.seg ? o.seg : 12), mat); m.position.set(x || 0, y || 0, z || 0); m.castShadow = o.cast !== false; m.receiveShadow = true; if (o.sy) m.scale.y = o.sy; return scene_add(m, o.parent); };
UG.lathe = function (pts, mat, x, y, z, o) { o = o || {}; const g = new T.LatheGeometry(pts.map(p => new T.Vector2(p[0], p[1])), o.seg || 20); const m = new T.Mesh(g, mat); m.position.set(x || 0, y || 0, z || 0); m.castShadow = o.cast !== false; m.receiveShadow = true; if (o.parent) o.parent.add(m); else scene.add(m); return m; };
UG.group = function (x, y, z, parent) { const g = new T.Group(); g.position.set(x || 0, y || 0, z || 0); (parent || scene).add(g); return g; };
// a plane lying on the floor, facing up
UG.floorPlane = function (w, d, mat, x, y, z, o) { o = o || {}; const g = new T.PlaneGeometry(w, d); g.rotateX(-Math.PI / 2); const tile = (mat.userData && mat.userData.tile) || 1.5; const uv = g.attributes.uv, p = g.attributes.position; for (let i = 0; i < p.count; i++) uv.setXY(i, (p.getX(i) + (x || 0)) / tile, (p.getZ(i) + (z || 0)) / tile);
  const m = new T.Mesh(g, mat); m.position.set(x || 0, y || 0, z || 0); m.receiveShadow = true; return scene_add(m, o.parent); };
// walls with openings: a run of wall along x (at z = fixed) or along z (at x = fixed). `out` says which way the wall body goes (+1 or -1).
UG.wallRun = function (ax, fixed, from, to, thick, h, openings, mat, out, y0) {
  y0 = y0 || 0; out = out || 1; const ops = (openings || []).slice().sort((a, b) => a.a - b.a); let cur = from; const mk = (a, b, ya, yb) => {
    if (b - a < 0.01 || yb - ya < 0.01) return; const c = fixed + out * thick / 2;
    if (ax === 'x') UG.boxAt(a, ya, c - thick / 2, b, yb, c + thick / 2, mat); else UG.boxAt(c - thick / 2, ya, a, c + thick / 2, yb, b, mat); };
  ops.forEach(o => { mk(cur, o.a, y0, y0 + h); mk(o.a, o.b, y0 + o.top, y0 + h); if (o.sill) mk(o.a, o.b, y0, y0 + o.sill); cur = o.b; }); mk(cur, to, y0, y0 + h);
};
// a barrel vault over a rectangle: axis 'x' means the arch runs along x (cross-section across z). springY is where the arch starts, rise its height above that.
UG.vault = function (axis, a0, a1, c0, c1, springY, rise, mat, segs) {
  segs = segs || 28; const half = (c1 - c0) / 2, mid = (c0 + c1) / 2, pos = [], uvs = [], idx = [], tile = (mat.userData && mat.userData.tile) || 2; let arc = 0, prev = null;
  for (let i = 0; i <= segs; i++) { const t = i / segs, ang = Math.PI * t, cc = mid - Math.cos(ang) * half, yy = springY + Math.sin(ang) * rise; if (prev) arc += Math.hypot(cc - prev[0], yy - prev[1]); prev = [cc, yy];
    for (let k = 0; k < 2; k++) { const aa = k ? a1 : a0; if (axis === 'x') pos.push(aa, yy, cc); else pos.push(cc, yy, aa); uvs.push(aa / tile, arc / tile); } }
  for (let i = 0; i < segs; i++) { const a = i * 2, b = a + 1, c = a + 2, d = a + 3; idx.push(a, c, b, b, c, d); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new T.Float32BufferAttribute(uvs, 2)); g.setIndex(idx); g.computeVertexNormals();
  const m = new T.Mesh(g, mat.clone ? mat : mat); m.material = mat; m.material.side = T.DoubleSide; m.receiveShadow = true; scene.add(m); return m;
};
// the gable wall's filled arch above a vault's springing line
UG.tympanum = function (axis, fixed, c0, c1, springY, rise, thick, mat, out, segs) {
  segs = segs || 28; const half = (c1 - c0) / 2, mid = (c0 + c1) / 2, sh = new T.Shape(); sh.moveTo(c0, springY - 0.01); for (let i = 0; i <= segs; i++) { const a = Math.PI * i / segs; sh.lineTo(mid - Math.cos(a) * half, springY + Math.sin(a) * rise); } sh.lineTo(c1, springY - 0.01); sh.lineTo(c0, springY - 0.01);
  const g = new T.ExtrudeGeometry(sh, { depth: thick, bevelEnabled: false }); const tile = (mat.userData && mat.userData.tile) || 2, p = g.attributes.position, uv = g.attributes.uv; for (let i = 0; i < p.count; i++) uv.setXY(i, p.getX(i) / tile, p.getY(i) / tile);
  const m = new T.Mesh(g, mat); if (axis === 'x') { // gable wall at x = fixed, spans z
    m.rotation.y = -Math.PI / 2; m.position.set(fixed + (out > 0 ? thick : 0), 0, 0); } else { m.position.set(0, 0, fixed + (out > 0 ? 0 : -thick)); }
  m.receiveShadow = true; scene.add(m); return m;
};

/* ------------------------------------------------------------------ walkable area and colliders */
const walk = { rects: [], circles: [] }, colliders = [];
UG.walkRect = (x0, z0, x1, z1) => { walk.rects.push([Math.min(x0, x1), Math.min(z0, z1), Math.max(x0, x1), Math.max(z0, z1)]); };
UG.walkCircle = (cx, cz, r) => { walk.circles.push([cx, cz, r]); };
UG.collider = function (x0, z0, x1, z1) { const c = { x0: Math.min(x0, x1), z0: Math.min(z0, z1), x1: Math.max(x0, x1), z1: Math.max(z0, z1), on: true }; colliders.push(c); return c; };
UG.colliderRound = function (cx, cz, r) { const c = { cx, cz, r, on: true, round: true }; colliders.push(c); return c; };
function walkable(x, z) {
  const r = P.r; let ok = false;
  for (const w of walk.rects) if (x > w[0] + r && x < w[2] - r && z > w[1] + r && z < w[3] - r) { ok = true; break; }
  if (!ok) for (const c of walk.circles) if (Math.hypot(x - c[0], z - c[1]) < c[2] - r) { ok = true; break; }
  if (!ok) return false;
  for (const c of colliders) {
    if (!c.on) continue;
    if (c.round) { if (Math.hypot(x - c.cx, z - c.cz) < c.r + r) return false; }
    else if (x > c.x0 - r && x < c.x1 + r && z > c.z0 - r && z < c.z1 + r) return false;
  }
  return true;
}
UG.walkable = walkable;

/* ------------------------------------------------------------------ animation */
const EASE = { lin: t => t, out: t => 1 - Math.pow(1 - t, 3), inout: t => t < .5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2, io2: t => t * t * (3 - 2 * t), back: t => { const c = 1.7; return 1 + (c + 1) * Math.pow(t - 1, 3) + c * Math.pow(t - 1, 2); } };
UG.ease = EASE;
UG.anim = function (dur, ease, fn, done) { const a = { t: 0, dur: Math.max(dur, 0.001), ease: EASE[ease] || EASE.io2, fn, done }; anims.push(a); return a; };
// tween a number held in an object: UG.to(obj, 'x', 3, 1.2)
UG.to = function (o, k, v, dur, ease, done) { const a = o[k]; return UG.anim(dur, ease, t => { o[k] = lerp(a, v, t); }, done); };
UG.toVec = function (vec, v, dur, ease, done) { const a = vec.clone(); return UG.anim(dur, ease, t => { vec.set(lerp(a.x, v.x, t), lerp(a.y, v.y, t), lerp(a.z, v.z, t)); }, done); };

/* ------------------------------------------------------------------ interactions */
const acts = [];
UG.acts = acts;
// UG.act({id, obj | pos, label, fn, reach, enabled, once})  label may be a function
UG.act = function (o) {
  o.reach = o.reach || 1.9; o.enabled = o.enabled !== false; if (o.pos && !o.obj) o.p = new T.Vector3(o.pos.x != null ? o.pos.x : o.pos[0], o.pos.y != null ? o.pos.y : o.pos[1], o.pos.z != null ? o.pos.z : o.pos[2]); acts.push(o); return o;
};
UG.trigger = function (id) { const a = acts.find(a => a.id === id); if (!a) throw new Error('no act ' + id); a.fn(a); return a; };
const _v = new T.Vector3(), _look = new T.Vector3();
let target = null;
function updateTarget() {
  target = null; if (S.busy || S.pageOpen || !S.started) { $('hint').classList.remove('on'); return; }
  camera.getWorldDirection(_look); let best = 9, ba = null;
  for (const a of acts) {
    if (!a.enabled || (a.show && !a.show())) continue;
    if (a.obj) a.obj.getWorldPosition(_v); else _v.copy(a.p);
    if (a.dy) _v.y += a.dy;
    const dx = _v.x - camera.position.x, dy = _v.y - camera.position.y, dz = _v.z - camera.position.z, d = Math.hypot(dx, dy, dz);
    if (d > a.reach) continue;
    const cos = (dx * _look.x + dy * _look.y + dz * _look.z) / Math.max(d, 0.001);
    const need = a.cone != null ? a.cone : (d < 0.7 ? -1 : 0.86);
    if (cos < need) continue;
    const score = d * (2.2 - cos) / (a.weight || 1); if (score < best) { best = score; ba = a; }
  }
  target = ba; const h = $('hint');
  if (ba) { const l = typeof ba.label === 'function' ? ba.label() : ba.label; h.innerHTML = '<b>E</b>' + l; h.classList.add('on'); } else h.classList.remove('on');
}
function useTarget() { if (target && !S.busy && !S.pageOpen) { const a = target; a.fn(a); if (a.once) a.enabled = false; return true; } return false; }
UG.use = useTarget;

/* ------------------------------------------------------------------ lights: a small pool of real lights follows the nearest flames */
const sources = [];
const pool = [];
UG.sources = sources;
// UG.flame({pos, color, intensity, dist, on, size})  returns the source; keeps its sprites if parent given
UG.source = function (o) { o.on = o.on !== false; o.intensity = o.intensity != null ? o.intensity : 1.4; o.dist = o.dist || 7; o.color = o.color != null ? o.color : 0xffb35c; o.p = o.p || new T.Vector3(); o.seed = Math.random() * 100; o.k = o.on ? 1 : 0; o.kt = o.k; sources.push(o); return o; };
function lightPool(n, shadowCount) {
  for (let i = 0; i < n; i++) {
    const l = new T.PointLight(0xffb35c, 0, 7, 2); l.castShadow = i < shadowCount && !UG.noShadows; if (l.castShadow) { l.shadow.mapSize.set(512, 512); l.shadow.bias = -0.002; l.shadow.radius = 3; l.shadow.camera.near = 0.08; }
    scene.add(l); pool.push({ light: l, src: null, k: 0 });
  }
}
let poolTimer = 0;
const _lp = new T.Vector3();
function updateLights(dt) {
  poolTimer -= dt;
  if (poolTimer <= 0) { poolTimer = 0.25;
    const scored = [];
    for (const s of sources) { if (s.obj) s.obj.getWorldPosition(s.p); if (s.kt < 0.01 && s.k < 0.02) continue; const d2 = s.p.distanceToSquared(camera.position); scored.push([s.intensity * (s.kt > 0 ? 1 : 0.2) / (d2 + 1.5), s]); }
    scored.sort((a, b) => b[0] - a[0]); const want = scored.slice(0, pool.length).map(x => x[1]);
    for (const sl of pool) if (sl.src && !want.includes(sl.src)) sl.want = null; else if (sl.src) sl.want = sl.src;
    for (const s of want) { if (pool.some(sl => sl.src === s)) continue; const free = pool.find(sl => !sl.src) || null; if (free) { free.src = s; free.want = s; free.k = 0; } }
  }
  for (const sl of pool) {
    const l = sl.light; if (!sl.src) { l.intensity = 0; continue; }
    const s = sl.src; if (s.obj) s.obj.getWorldPosition(s.p);
    const target = sl.want === s ? 1 : 0; sl.k += (target - sl.k) * Math.min(1, dt * 5);
    if (sl.want !== s && sl.k < 0.03) { sl.src = null; l.intensity = 0; continue; }
    s.k += (s.kt - s.k) * Math.min(1, dt * 4);
    const fl = 1 + 0.07 * Math.sin(S.time * 9 + s.seed) + 0.05 * Math.sin(S.time * 23 + s.seed * 3) + (s.flicker || 0) * Math.sin(S.time * 31 + s.seed);
    l.position.copy(s.p); l.color.setHex(s.color); l.intensity = s.intensity * s.k * sl.k * fl * LI; l.distance = s.dist;
  }
  for (const s of sources) if (!pool.some(sl => sl.src === s)) s.k += (s.kt - s.k) * Math.min(1, dt * 4);
}
const flameMat = () => new T.SpriteMaterial({ map: UG.flameTex(), color: 0xffffff, blending: T.AdditiveBlending, depthWrite: false, transparent: true });
const glowMat = c => new T.SpriteMaterial({ map: UG.glowTex(), color: c, blending: T.AdditiveBlending, depthWrite: false, transparent: true, opacity: .55 });
const flames = [];
// A candle: wax stub, wick, flame and glow. Returns { group, src, set(on) }.
UG.candle = function (x, y, z, o) {
  o = o || {}; const g = UG.group(x, y, z, o.parent), h = o.h != null ? o.h : rnd(0.05, 0.14), r = o.r || 0.014;
  const wax = UG.cyl(r, r * 1.1, h, 10, UG.flat(o.wax || 0xe9dcc0, .6, 0, { env: .2 }), 0, h / 2, 0, { parent: g, cast: false });
  if (o.drip !== false) { const dr = UG.sphere(r * 1.15, wax.material, r * .5, h - r * .8, 0, { parent: g, cast: false, sy: 1.8, seg: 8 }); }
  UG.cyl(.0014, .0014, .014, 4, UG.flat(0x1a1410), 0, h + .006, 0, { parent: g, cast: false });
  const f = new T.Sprite(flameMat()); f.scale.set(0.034 * (o.size || 1), 0.07 * (o.size || 1), 1); f.position.set(0, h + 0.04 * (o.size || 1), 0); g.add(f);
  const gl = new T.Sprite(glowMat(o.glow || 0xffa24a)); gl.scale.setScalar(0.5 * (o.size || 1)); gl.position.copy(f.position); g.add(gl);
  const src = UG.source({ obj: f, color: 0xffb060, intensity: o.intensity != null ? o.intensity : 1.0, dist: o.dist || 6, on: o.on !== false, fl: f, gl });
  const c = { group: g, src, flame: f, glow: gl, h, on: o.on !== false, set(on, quiet) { this.on = on; src.kt = on ? 1 : 0; if (!quiet && on) UG.sfx('candle/wick_catch', { volume: .5 }); if (!quiet && !on) UG.sfx('candle/candle_blow_out', { volume: .5 }); } };
  c.set(c.on, true); flames.push(c); return c;
};
// A hanging brass-and-glass lantern with a flame inside.
UG.lantern = function (x, y, z, o) {
  o = o || {}; const g = UG.group(x, y, z, o.parent), s = o.s || 1, br = UG.mat('brass', { tile: 1 });
  UG.cyl(.05 * s, .06 * s, .018 * s, 10, br, 0, .01 * s, 0, { parent: g, cast: false });
  UG.cyl(.058 * s, .058 * s, .17 * s, 10, UG.flat(0xffd9a0, .1, 0, { opacity: o.lit ? .25 : .3, emissive: o.lit ? 0xffa040 : 0x000000, ei: .4 }), 0, .1 * s, 0, { parent: g, cast: false });
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + Math.PI / 4; UG.cyl(.004 * s, .004 * s, .18 * s, 4, br, Math.cos(a) * .055 * s, .1 * s, Math.sin(a) * .055 * s, { parent: g, cast: false }); }
  const cap = UG.cyl(.012 * s, .062 * s, .06 * s, 10, br, 0, .21 * s, 0, { parent: g, cast: false });
  const ring = new T.Mesh(new T.TorusGeometry(.016 * s, .003 * s, 6, 12), br); ring.position.y = .255 * s; g.add(ring);
  if (o.cord) { const c = UG.cyl(.0025, .0025, o.cord, 4, UG.flat(0x2a2018, .9), 0, .26 * s + o.cord / 2, 0, { parent: g, cast: false }); g.userData.cord = c; }
  const f = new T.Sprite(flameMat()); f.scale.set(.05 * s, .1 * s, 1); f.position.set(0, .075 * s, 0); g.add(f);
  const gl = new T.Sprite(glowMat(o.glow || 0xffa24a)); gl.scale.setScalar(.55 * s); gl.position.set(0, .1 * s, 0); g.add(gl);
  const src = UG.source({ obj: f, color: o.color || 0xffb060, intensity: o.intensity != null ? o.intensity : 1.2, dist: o.dist || 6.5, on: !!o.lit });
  const L = { group: g, src, flame: f, glow: gl, on: !!o.lit, set(on, quiet) { this.on = on; src.kt = on ? 1 : 0; if (!quiet) UG.sfx(on ? 'candle/wick_catch' : 'candle/candle_blow_out', { volume: .55 }); } };
  L.set(L.on, true); flames.push(L); return L;
};
function updateFlames(dt) {
  for (const c of flames) {
    const s = c.src, k = s.k, fl = 1 + 0.12 * Math.sin(S.time * 11 + s.seed) + 0.08 * Math.sin(S.time * 27 + s.seed * 2);
    c.flame.visible = k > 0.02; c.glow.visible = k > 0.02; if (!c.flame.visible) continue;
    const sz = c.flame.userData.base || (c.flame.userData.base = c.flame.scale.clone()); c.flame.scale.set(sz.x * (0.9 + 0.1 * fl) * k, sz.y * fl * k, 1);
    const gb = c.glow.userData.base || (c.glow.userData.base = c.glow.scale.x); c.glow.scale.setScalar(gb * (0.92 + 0.14 * fl) * (0.4 + 0.6 * k)); c.glow.material.opacity = 0.5 * k * (0.9 + 0.1 * fl);
  }
}

// the candle you carry: toggled with C (or the button), lights what's near you and reveals things only candlelight shows
const held = UG.held = { on: false, has: false, src: null, grp: null };
UG.buildHeld = function (o) {
  o = o || {}; const g = new T.Group(); g.position.set(0.21, -0.19, -0.42); g.rotation.set(0.12, -0.15, 0); g.scale.setScalar(0.62);
  const holder = UG.mat('brass', { tile: 1 }); const dish = new T.Mesh(new T.CylinderGeometry(0.07, 0.05, 0.016, 14), holder); g.add(dish);
  const hd = new T.Mesh(new T.TorusGeometry(0.045, 0.006, 6, 14, Math.PI * 1.3), holder); hd.position.set(0.075, 0, 0); hd.rotation.set(0, 0, Math.PI / 2 + .3); g.add(hd);
  const wax = new T.Mesh(new T.CylinderGeometry(0.016, 0.018, 0.1, 10), UG.flat(0xe9dcc0, .6, 0, { env: .1 })); wax.position.y = 0.058; g.add(wax);
  const f = new T.Sprite(flameMat()); f.scale.set(0.045, 0.09, 1); f.position.set(0, 0.15, 0); g.add(f);
  const gl = new T.Sprite(glowMat(0xffa24a)); gl.scale.setScalar(0.5); gl.position.copy(f.position); gl.material.depthTest = false; g.add(gl);
  g.visible = false; camera.add(g); held.grp = g; held.flame = f; held.glow = gl;
  held.src = UG.source({ p: new T.Vector3(), color: 0xffb060, intensity: o.intensity || 1.5, dist: o.dist || 6, on: false, flicker: .06 });
  held.src.obj = null;
};
UG.setHeld = function (on, quiet) {
  if (!held.grp) return; if (on && !held.has) return; held.on = on; held.grp.visible = on; held.src.kt = on ? 1 : 0;
  if (!quiet) UG.sfx(on ? 'candle/match_strike' : 'candle/candle_blow_out', { volume: .55 });
  const b = $('cdl'); if (b) b.setAttribute('aria-pressed', on ? 'true' : 'false');
};
UG.heldPos = function (out) { return camera.getWorldPosition(out || new T.Vector3()); };
function updateHeld(dt) {
  if (!held.grp) return; if (held.on) { camera.updateMatrixWorld(); const wp = new T.Vector3(0.18, -0.04, -0.5); camera.localToWorld(wp); held.src.p.copy(wp); const fl = 1 + 0.1 * Math.sin(S.time * 12) + 0.06 * Math.sin(S.time * 29); held.flame.scale.set(0.045 * (0.9 + .1 * fl), 0.09 * fl, 1); held.glow.material.opacity = .35 * fl; }
}
// things that show only in candlelight: opacity follows the carried flame (or `forced`)
const reveals = [];
UG.reveal = function (mesh, o) { o = o || {}; const r = { mesh, radius: o.radius || 1.5, max: o.max != null ? o.max : 1, forced: false, k: 0, minimum: o.min || 0, glowMat: o.glowMat }; reveals.push(r); return r; };
function updateReveals(dt) {
  const hp = new T.Vector3(); for (const r of reveals) {
    let want = r.forced ? 1 : 0;
    if (!want && held.on) { r.mesh.getWorldPosition(hp); const d = Math.hypot(hp.x - held.src.p.x, hp.y - held.src.p.y, hp.z - held.src.p.z); want = clamp(1 - (d - r.radius * .35) / (r.radius * .65), 0, 1); }
    r.k += (want - r.k) * Math.min(1, dt * 3); const v = Math.max(r.minimum, r.k) * r.max;
    const m = r.mesh.material; if (m.isMeshBasicMaterial || m.isSpriteMaterial) m.opacity = v; else { m.opacity = v; if (m.emissive) m.emissiveIntensity = v * (r.glowMat || 1); } r.mesh.visible = v > 0.01;
  }
}

/* ------------------------------------------------------------------ small atmosphere: dust, drips, moths, shafts */
UG.dust = function (x0, y0, z0, x1, y1, z1, n, o) {
  o = o || {}; const pos = new Float32Array(n * 3), vel = [];
  for (let i = 0; i < n; i++) { pos[i * 3] = rnd(x0, x1); pos[i * 3 + 1] = rnd(y0, y1); pos[i * 3 + 2] = rnd(z0, z1); vel.push([rnd(-.02, .02), rnd(-.012, .008), rnd(-.02, .02)]); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3));
  const m = new T.PointsMaterial({ map: UG.dotTex(), color: o.color || 0xffe0b0, size: o.size || 0.035, transparent: true, opacity: o.opacity || .45, depthWrite: false, blending: T.AdditiveBlending, sizeAttenuation: true });
  const pts = new T.Points(g, m); pts.frustumCulled = false; scene.add(pts);
  UG.tick(dt => { const p = g.attributes.position.array; for (let i = 0; i < n; i++) { p[i * 3] += (vel[i][0] + Math.sin(S.time * .3 + i) * .006) * dt * 2; p[i * 3 + 1] += vel[i][1] * dt * 2; p[i * 3 + 2] += (vel[i][2] + Math.cos(S.time * .27 + i) * .006) * dt * 2;
    if (p[i * 3] < x0) p[i * 3] = x1; if (p[i * 3] > x1) p[i * 3] = x0; if (p[i * 3 + 1] < y0) p[i * 3 + 1] = y1; if (p[i * 3 + 1] > y1) p[i * 3 + 1] = y0; if (p[i * 3 + 2] < z0) p[i * 3 + 2] = z1; if (p[i * 3 + 2] > z1) p[i * 3 + 2] = z0; } g.attributes.position.needsUpdate = true; });
  return pts;
};
// a soft cone of light: for a grate or a high window
UG.shaft = function (x, y0, z, x2, y2, z2, r0, r1, color, opacity) {
  const len = Math.hypot(x2 - x, y2 - y0, z2 - z), geo = new T.CylinderGeometry(r1, r0, len, 20, 1, true), c = UG.canvas(8, 64), cx = c.getContext('2d'), gr = cx.createLinearGradient(0, 0, 0, 64); gr.addColorStop(0, 'rgba(255,255,255,0)'); gr.addColorStop(.12, 'rgba(255,255,255,.5)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); cx.fillStyle = gr; cx.fillRect(0, 0, 8, 64);
  const m = new T.Mesh(geo, new T.MeshBasicMaterial({ color: color || 0xcfe0ff, map: UG.canvasTex(c, false), transparent: true, opacity: opacity || .16, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide }));
  m.position.set((x + x2) / 2, (y0 + y2) / 2, (z + z2) / 2); m.lookAt(x2, y2, z2); m.rotateX(Math.PI / 2); scene.add(m); return m;
};
// a spot where water drips and rings the floor. returns the emitter
UG.drip = function (x, yTop, z, o) {
  o = o || {}; const drop = new T.Sprite(new T.SpriteMaterial({ map: UG.dotTex(), color: 0xbfd8e8, transparent: true, opacity: .8, depthWrite: false })); drop.scale.set(.012, .03, 1); drop.visible = false; scene.add(drop);
  const ring = new T.Mesh(new T.RingGeometry(.04, .05, 24), new T.MeshBasicMaterial({ color: 0xaac4d4, transparent: true, opacity: 0, side: T.DoubleSide, depthWrite: false })); ring.rotation.x = -Math.PI / 2; ring.position.set(x, o.floorY || .012, z); scene.add(ring);
  const d = { x, z, t: rnd(0, o.every || 4), every: o.every || 4, state: 0, vol: o.vol != null ? o.vol : .12 };
  UG.tick(dt => {
    d.t -= dt;
    if (d.state === 0 && d.t <= 0) { d.state = 1; d.fall = 0; drop.visible = true; }
    if (d.state === 1) { d.fall += dt; const f = d.fall / .55; drop.position.set(x, lerp(yTop, o.floorY || 0, f * f), z); if (f >= 1) { d.state = 2; d.ring = 0; drop.visible = false; const dist = Math.hypot(P.x - x, P.z - z); UG.synth.drip(d.vol / (1 + dist * .25)); if (o.onLand) o.onLand(); } }
    if (d.state === 2) { d.ring += dt; const k = d.ring / 1.1; ring.scale.setScalar(1 + k * 5); ring.material.opacity = (1 - k) * .45; if (k >= 1) { d.state = 0; d.t = d.every * rnd(.7, 1.3); ring.material.opacity = 0; } }
  });
  return d;
};
// glowing moth: flutters around a point
UG.moth = function (cx, cy, cz, r, o) {
  o = o || {}; const c = UG.canvas(64, 64), x = c.getContext('2d'); x.translate(32, 32); x.fillStyle = 'rgba(190,225,255,.9)'; x.beginPath(); x.ellipse(-12, -4, 14, 9, -.5, 0, 7); x.ellipse(12, -4, 14, 9, .5, 0, 7); x.ellipse(-8, 8, 8, 6, .4, 0, 7); x.ellipse(8, 8, 8, 6, -.4, 0, 7); x.fill(); x.fillStyle = '#eef6ff'; x.fillRect(-1.5, -8, 3, 18);
  const sp = new T.Sprite(new T.SpriteMaterial({ map: UG.canvasTex(c), blending: T.AdditiveBlending, transparent: true, depthWrite: false })); sp.scale.setScalar(.07); scene.add(sp);
  const gl = new T.Sprite(glowMat(0x9cc8ff)); gl.scale.setScalar(.35); gl.material.opacity = .35; scene.add(gl);
  const m = { sp, ph: rnd(0, 6), c: new T.Vector3(cx, cy, cz), r, home: new T.Vector3(cx, cy, cz), scare: 0 };
  UG.tick(dt => { m.ph += dt * (1.4 + m.scare * 4); const a = m.ph;
    sp.position.set(m.c.x + Math.cos(a * .8) * r + Math.sin(a * 2.3) * r * .3, m.c.y + Math.sin(a * 1.3) * r * .5, m.c.z + Math.sin(a * .8) * r + Math.cos(a * 1.7) * r * .3); gl.position.copy(sp.position);
    const fl = .75 + .25 * Math.sin(a * 22); sp.scale.set(.07 * fl + .02, .07, 1); gl.material.opacity = .28 + .1 * Math.sin(a * 3); m.scare = Math.max(0, m.scare - dt); });
  return m;
};

/* ------------------------------------------------------------------ env map (cheap reflections), scene setup */
function makeEnv(cfg) {
  const pm = new T.PMREMGenerator(renderer), es = new T.Scene(); es.background = new T.Color(cfg.envColor != null ? cfg.envColor : 0x1a1410);
  const warm = new T.MeshBasicMaterial({ color: 0xffb060 });
  (cfg.envLights || [[0, 2, 3], [3, 1, -2], [-3, 1.5, -2]]).forEach(p => { const m = new T.Mesh(new T.SphereGeometry(.7, 8, 6), warm); m.position.set(p[0], p[1], p[2]); es.add(m); });
  const r = new T.Mesh(new T.BoxGeometry(14, 6, 14), new T.MeshBasicMaterial({ color: cfg.envWall != null ? cfg.envWall : 0x3a2a20, side: T.BackSide })); r.position.y = 2; es.add(r);
  const rt = pm.fromScene(es, 0.04); scene.environment = rt.texture; pm.dispose();
}

/* ------------------------------------------------------------------ input */
const keys = {}; const joy = { id: null, x0: 0, y0: 0, x: 0, y: 0 }, lookT = { id: null, x: 0, y: 0 }; let drag = null, moved = 0;
function bindInput() {
  addEventListener('keydown', e => {
    if (e.target && e.target.tagName === 'INPUT') return;
    const k = e.key.toLowerCase(); if (S.pageOpen) { if (k === 'e' || k === 'escape' || k === ' ' || k === 'enter') { if (!document.querySelector('#pageBody input')) UG.closePage(); } return; }
    keys[k] = true; if (k === 'e' || k === 'enter') useTarget(); if (k === 'j') UG.openJournal(); if (k === 'm') toggleSound(); if (k === 'c' && held.has) UG.setHeld(!held.on); if (UG.cfg.onKey) UG.cfg.onKey(k);
    if (['arrowup', 'arrowdown', ' ', 'tab'].includes(k)) e.preventDefault();
  });
  addEventListener('keyup', e => { keys[e.key.toLowerCase()] = false; });
  addEventListener('blur', () => { for (const k in keys) keys[k] = false; });
  const cv = $('view');
  cv.addEventListener('pointerdown', e => {
    if (S.pageOpen) return;
    if (e.pointerType === 'touch') {
      const half = innerWidth / 2;
      if (e.clientX < half && joy.id == null) { joy.id = e.pointerId; joy.x0 = e.clientX; joy.y0 = e.clientY; joy.x = joy.y = 0; const st = $('stick'); st.hidden = false; st.style.left = e.clientX + 'px'; st.style.top = e.clientY + 'px'; st.style.opacity = 1; }
      else if (lookT.id == null) { lookT.id = e.pointerId; lookT.x = e.clientX; lookT.y = e.clientY; }
    } else { drag = { id: e.pointerId, x: e.clientX, y: e.clientY }; }
    moved = 0; cv.setPointerCapture(e.pointerId);
  });
  cv.addEventListener('pointermove', e => {
    if (e.pointerType === 'touch') {
      if (e.pointerId === joy.id) { joy.x = clamp((e.clientX - joy.x0) / 46, -1, 1); joy.y = clamp((e.clientY - joy.y0) / 46, -1, 1); $('stick').firstElementChild.style.transform = `translate(${joy.x * 30}px,${joy.y * 30}px)`; }
      else if (e.pointerId === lookT.id) { const dx = e.clientX - lookT.x, dy = e.clientY - lookT.y; lookT.x = e.clientX; lookT.y = e.clientY; P.yaw -= dx * 0.0065; P.pitch = clamp(P.pitch - dy * 0.0055, -1.25, 1.25); moved += Math.abs(dx) + Math.abs(dy); }
    } else if (drag && e.pointerId === drag.id) { const dx = e.clientX - drag.x, dy = e.clientY - drag.y; drag.x = e.clientX; drag.y = e.clientY; P.yaw -= dx * 0.0042; P.pitch = clamp(P.pitch - dy * 0.0042, -1.25, 1.25); moved += Math.abs(dx) + Math.abs(dy); }
  });
  const up = e => {
    if (e.pointerId === joy.id) { joy.id = null; joy.x = joy.y = 0; $('stick').style.opacity = 0; }
    else if (e.pointerId === lookT.id) { lookT.id = null; if (moved < 8 && S.started) useTarget(); }
    else if (drag && e.pointerId === drag.id) { drag = null; if (moved < 6 && S.started) useTarget(); }
  };
  cv.addEventListener('pointerup', up); cv.addEventListener('pointercancel', up);
  $('hint').addEventListener('click', () => { useTarget(); });
  $('page').addEventListener('click', e => { if (!document.querySelector('#pageBody input') && !e.target.closest('button')) UG.closePage(); });
  $('jr').onclick = () => { UG.openJournal(); }; $('snd').onclick = toggleSound;
  (UG.cfg.buttons || []).forEach(b => { const e = $(b.id); if (e) e.onclick = () => { b.fn(e); }; });
  addEventListener('resize', resize);
}
function toggleSound() { if (!amb || !amb.started) return; const on = amb.volume > 0; amb.setVolume(on ? 0 : 0.8); $('snd').setAttribute('aria-pressed', on ? 'false' : 'true'); }
function resize() { const w = innerWidth, h = innerHeight; if (kit) kit.resize(w, h); else renderer.setSize(w, h, false); camera.aspect = w / h; camera.fov = w / h < 0.9 ? 82 : 70; camera.updateProjectionMatrix(); }

/* ------------------------------------------------------------------ main update */
let stepT = 0;
UG.sitting = null;
UG.sit = function (x, z, eye, yaw, pitch) { UG.sitting = { px: P.x, pz: P.z, eye0: P.eye }; P.x = x; P.z = z; if (yaw != null) P.yaw = yaw; if (pitch != null) P.pitch = pitch; UG.to(P, 'eye', eye, 0.8, 'io2'); };
UG.stand = function () { if (!UG.sitting) return; const s = UG.sitting; UG.sitting = null; P.x = s.px; P.z = s.pz; UG.to(P, 'eye', s.eye0, 0.6, 'io2'); };
function movePlayer(dt) {
  if (S.busy || S.pageOpen || !S.started) { P.vx *= 0.8; P.vz *= 0.8; return; }
  if (UG.sitting) { if (keys['w'] || keys['s'] || keys['a'] || keys['d'] || keys['arrowup'] || keys['arrowdown'] || Math.hypot(joy.x, joy.y) > 0.4) UG.stand(); if (UG.sitting) { P.vx = P.vz = 0; return; } }
  let mx = 0, mz = 0;
  if (keys['w'] || keys['arrowup']) mz += 1; if (keys['s'] || keys['arrowdown']) mz -= 1; if (keys['d']) mx += 1; if (keys['a']) mx -= 1;
  if (keys['arrowleft']) P.yaw += dt * 1.8; if (keys['arrowright']) P.yaw -= dt * 1.8;
  mx += joy.x; mz -= joy.y; const l = Math.hypot(mx, mz); if (l > 1) { mx /= l; mz /= l; }
  const sp = (keys['shift'] ? 3.1 : 1.8) * (UG.cfg.speed || 1);
  const fx = -Math.sin(P.yaw), fz = -Math.cos(P.yaw), rx = Math.cos(P.yaw), rz = -Math.sin(P.yaw);
  const tx = (fx * mz + rx * mx) * sp, tz = (fz * mz + rz * mx) * sp;
  P.vx += (tx - P.vx) * Math.min(1, dt * 9); P.vz += (tz - P.vz) * Math.min(1, dt * 9);
  const nx = P.x + P.vx * dt, nz = P.z + P.vz * dt;
  if (walkable(nx, P.z)) P.x = nx; else P.vx = 0; if (walkable(P.x, nz)) P.z = nz; else P.vz = 0;
  const spd = Math.hypot(P.vx, P.vz); P.bob += spd * dt * 2.2; stepT -= dt * spd;
  if (spd > 0.5 && stepT <= 0) { stepT = 0.85; UG.sfx('foley/footstep_fir_', { variants: 4, volume: UG.cfg.stepVol != null ? UG.cfg.stepVol : .34, rate: UG.cfg.stepRate || .7 }); }
}
function updateCamera() {
  const bob = Math.sin(P.bob) * 0.012 * Math.min(1, Math.hypot(P.vx, P.vz));
  camera.position.set(P.x, P.y + P.eye + bob, P.z); camera.rotation.set(P.pitch, P.yaw, 0, 'YXZ');
  if (UG.shake > 0.002) { camera.position.x += (Math.random() - .5) * UG.shake * .03; camera.position.y += (Math.random() - .5) * UG.shake * .03; camera.rotation.z = (Math.random() - .5) * UG.shake * .01; UG.shake *= 0.94; }
}
function frame() {
  requestAnimationFrame(frame);
  const dt = Math.min(clock.getDelta(), 0.05); S.time += dt; S.frame++;
  movePlayer(dt);
  for (let i = anims.length - 1; i >= 0; i--) { const a = anims[i]; a.t += dt; const k = Math.min(1, a.t / a.dur); a.fn(a.ease(k)); if (k >= 1) { anims.splice(i, 1); a.done && a.done(); } }
  for (const f of tickers) f(dt, S.time);
  updateCamera(); updateHeld(dt); updateLights(dt); updateFlames(dt); updateReveals(dt);
  if (S.frame % 3 === 0) updateTarget();
  if (UG.cfg.windowDist && amb && amb.started && S.frame % 10 === 0) amb.setWindowDistance(UG.cfg.windowDist(P));
  if (kit) kit.render(); else renderer.render(scene, camera);
}

/* ------------------------------------------------------------------ boot */
UG.boot = function (cfg) {
  UG.cfg = cfg; if (cfg.assetBase) UG.assetBase = cfg.assetBase;
  buildDOM(cfg);
  const cv = $('view');
  try { renderer = new T.WebGLRenderer({ canvas: cv, antialias: true, powerPreference: 'high-performance' }); }
  catch (e) { $('err').hidden = false; $('err').textContent = 'This page needs WebGL, which this browser could not start.'; throw e; }
  renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2)); if (MODERN) renderer.outputColorSpace = T.SRGBColorSpace; else renderer.outputEncoding = T.sRGBEncoding; renderer.toneMapping = T.ACESFilmicToneMapping; renderer.toneMappingExposure = cfg.exposure || 1.1;
  const coarse = matchMedia('(pointer: coarse)').matches; UG.noShadows = q.get('shadows') === '0' || (coarse && q.get('shadows') !== '1'); UG.coarse = coarse;
  renderer.shadowMap.enabled = !UG.noShadows; renderer.shadowMap.type = T.PCFSoftShadowMap;
  scene = UG.scene = new T.Scene(); scene.background = new T.Color(cfg.fog ? cfg.fog.color : 0x07080a);
  if (cfg.fog) scene.fog = new T.FogExp2(cfg.fog.color, cfg.fog.density);
  camera = UG.camera = new T.PerspectiveCamera(70, 1, 0.04, 80); scene.add(camera); clock = new T.Clock();
  UG.renderer = renderer;
  scene.add(new T.HemisphereLight(cfg.hemiSky || 0x5a4838, cfg.hemiGround || 0x14100c, (cfg.hemi != null ? cfg.hemi : 0.35) * LI));
  makeEnv(cfg);
  lightPool(cfg.lights || 6, cfg.shadows != null ? cfg.shadows : 1);
  P.x = cfg.start.x; P.z = cfg.start.z; P.yaw = cfg.start.yaw || 0; P.pitch = cfg.start.pitch || 0; P.eye = cfg.eye || 1.62; P.y = 0;
  const at = q.get('at'); if (at) { const a = at.split(',').map(Number); P.x = a[0]; P.z = a[1]; P.yaw = a[2] || 0; P.pitch = a[3] || 0; if (a[4] != null && !isNaN(a[4])) P.y = a[4]; }
  try { S.found = JSON.parse(localStorage.getItem('wrenhaven.found.' + cfg.id) || '[]'); } catch (e) { S.found = []; }
  bindInput(); resize();
  if (cfg.build) cfg.build(UG);
  if (MODERN && window.UGKit && KITMODE !== '0') {
    window.UGKit({ renderer, scene, camera, preset: KITMODE === 'photoreal' ? 'photoreal-hero' : 'painterly', quality: q.get('quality') || 'auto' }).then(k => { kit = k; resize(); }).catch(e => console.warn('render kit failed', e));
  }
  if (cfg.candleCarry) { UG.buildHeld(cfg.candleCarry); const ctl = $('ctl'); const b = document.createElement('button'); b.type = 'button'; b.id = 'cdl'; b.textContent = 'candle (C)'; b.setAttribute('aria-pressed', 'false'); b.onclick = () => { if (held.has) UG.setHeld(!held.on); }; b.hidden = true; ctl.insertBefore(b, ctl.firstChild); const sp = document.createElement('span'); sp.textContent = '·'; sp.id = 'cdlsp'; sp.hidden = true; ctl.insertBefore(sp, b.nextSibling); }
  UG.giveCandle = function (quiet) { held.has = true; const b = $('cdl'); if (b) { b.hidden = false; $('cdlsp').hidden = false; } UG.setHeld(true, quiet); };
  if (cfg.where) { const w = $('where'); w.textContent = cfg.where; }
  const veil = $('veil');
  const begin = () => {
    if (S.started) return; S.started = true; veil.classList.add('gone'); $('ctl').hidden = false; if (cfg.where) $('where').hidden = false;
    startAudio().then(() => { cfg.onStart && cfg.onStart(UG); });
    if (!amb) cfg.onStart && cfg.onStart(UG);
  };
  $('enter').onclick = begin; if (q.get('skip') === '1') begin();
  UG.begin = begin;
  requestAnimationFrame(frame);
  window.addEventListener('error', e => { const x = $('err'); x.hidden = false; x.textContent = 'Something went wrong: ' + e.message; });
};
})();
