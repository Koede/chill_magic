/* Exports a web room for Godot: godot/CircleRoom/model/wings/<id>.glb and .json (read by scripts/wing.gd).
 * Injected into the room's own page by scripts/godot/export_rooms.py. The room's code does all the work: the page is
 * stepped by hand, every thing you can use is used, and what it says, plays and moves is written down.
 * The tab's title says "export: done" when finished. */
(async () => {
  const T = window.THREE, Q = new URLSearchParams(location.search);
  const ID = location.pathname.match(/\/web\/([^/]+)\//)[1];
  const say = m => { document.title = 'export: ' + m; console.log('[export] ' + m); };
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const until = async (f, ms) => { for (let t = 0; t < (ms || 90000); t += 250) { if (f()) return true; await sleep(250); } throw new Error('timed out waiting: ' + f); };
  const r4 = v => Math.round(v * 1e4) / 1e4, arr = a => Array.from(a, r4);
  const DT = 1 / 30;
  localStorage.clear();

  // the halls run on the page's own newer three.js, and use its exporter; the others on r128
  const HALLS = ['entrance-hall', 'dining-hall'].includes(ID);
  let Exporter = null;
  if (HALLS) Exporter = (await import('three/addons/exporters/GLTFExporter.js')).GLTFExporter;
  else await new Promise((ok, no) => { const s = document.createElement('script'); s.src = 'https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/exporters/GLTFExporter.js'; s.onload = ok; s.onerror = no; document.body.appendChild(s); });

  // ---------------------------------------------------------------- what the room says and does while it is stepped
  let events = [], stepT = 0;
  const ev = o => events.push(Object.assign({ t: r4(stepT) }, o));
  // HTML (toasts, notes, pages) to Godot's BBCode
  function bb(html) {
    const d = document.createElement('div'); d.innerHTML = String(html);
    const walk = n => {
      if (n.nodeType === 3) return n.textContent.replace(/\s+/g, ' ').replace(/\[/g, '[lb]');
      if (n.nodeType !== 1) return '';
      const tag = n.tagName.toLowerCase(), inner = Array.from(n.childNodes, walk).join('');
      if (tag === 'p' || tag === 'div') return inner + '\n\n';
      if (tag === 'br') return '\n';
      if (tag === 'i' || tag === 'em') return '[i]' + inner + '[/i]';
      if (tag === 'b' || tag === 'strong') return '[b]' + inner + '[/b]';
      if (tag === 'small') return '\n[font_size=15][i]' + inner + '[/i][/font_size]';
      if (tag === 'h1' || tag === 'h2' || tag === 'h3') return '[font_size=26]' + inner + '[/font_size]\n\n';
      if (tag === 'li') return '• ' + inner + '\n';
      if (tag === 'ul' || tag === 'ol') return inner + '\n';
      if (tag === 'span') return inner + '   ';
      return inner;
    };
    return Array.from(d.childNodes, walk).join('').replace(/\n{3,}/g, '\n\n').trim();
  }

  // timers run on the same hand-stepped clock as the room
  let timers = [], vnow = 0, tid = 1e6;
  const real = { st: window.setTimeout.bind(window), ct: window.clearTimeout.bind(window) };
  const fakeTimers = () => {
    window.setTimeout = (fn, ms, ...a) => { timers.push({ id: ++tid, at: vnow + (ms || 0) / 1000, fn: () => fn(...a) }); return tid; };
    window.clearTimeout = id => { timers = timers.filter(t => t.id !== id); };
  };
  const runTimers = () => { vnow += DT; for (;;) { const t = timers.filter(t => t.at <= vnow).sort((a, b) => a.at - b.at)[0]; if (!t) break; timers.splice(timers.indexOf(t), 1); try { t.fn(); } catch (e) { console.warn(e); } } };

  // ---------------------------------------------------------------- one adapter for each of the three web engines
  const A = HALLS ? await halls() : ID === 'garden' ? await court() : ID === 'library' ? await library() : ['kitchen', 'study', 'elenwes-room'].includes(ID) ? await cozy() : await tower();

  // web/halls/common.js: the Entrance Hall. Its stair is walked on the web; here it is a thing you use, filmed like the library's spiral.
  async function halls() {
    await until(() => window.Halls && window.Halls.__frame && document.body.dataset.ready === '1');
    const H = window.Halls, S = H.S, P = H.player, cam = H.camera, SX = 12.8, SZB = 5.0, SZT = 1.5;   // the Entrance Hall's stair (14 x 11 m since 3 Dec 2026)
    // what differs from hall to hall: up (a place on its upper floor), mid (a place on its ground floor), the stair's film, the floor's edges
    const HALL = { 'entrance-hall': { title: 'The Entrance Hall', intro: 'The doors are barred, the lantern is lit, and rain is on all the windows.', GY: 3.4, up: [7, .8], mid: [7, 5.5], stair: true, bounds: { x0: 0, z0: 0, x1: 14, z1: 13.6 }, near: p => [H.clamp(p.x, 1.4, 11.4), H.clamp(p.z, 1.0, 10.4)], nearUp: p => [H.clamp(p.x + .8, .6, 11.4), .8], upper: (x, z) => z < 1.2 },
      'dining-hall': { title: 'The Grand Dining Hall', intro: 'Candles hang in the dark under the beams, and the hearth is lit. Nobody is eating.', GY: 3.3, up: [15, 4], mid: [13, 4], bounds: { x0: 0, z0: -4.2, x1: 16, z1: 8 }, near: p => p.z < -.5 ? [1.7, -1.25] : p.x > 4 && p.x < 12 && p.z > 2 && p.z < 6 ? [p.x, p.z > 4.2 ? 5.9 : 1.9] : [H.clamp(p.x, .9, 15.2), H.clamp(p.z, .8, 6.6)], nearUp: p => [15, H.clamp(p.z, .6, 7.2)], upper: (x, z) => x > 14.2 } }[ID], GY = HALL.GY;
    window.__manual = DT; H.kit = null;
    const SOUNDS = { creak: 'foley/rocking_chair_creak_1', door: 'foley/door_creak_open', cloth: 'foley/cloth_blanket_1', page: 'paper/page_turn_1', drawer: 'foley/drawer_open', match: 'candle/match_strike', wick: 'candle/wick_catch', clock: 'castle/clock_tick' };
    H.sfx = n => { if (SOUNDS[n]) ev({ type: 'sfx', name: SOUNDS[n], db: -6, rate: 1 }); };
    H.note = html => ev({ type: 'toast', text: bb(html) });
    const found = new Set();
    H.found = (id, line, entry) => { if (found.has(id)) return; found.add(id); ev({ type: 'secret', text: bb(line + '<small>noted in your journal</small>'), journal: bb(entry || line) }); };
    H.readPage = html => { const d = document.createElement('div'); d.innerHTML = html; d.querySelectorAll('u').forEach(x => x.parentNode.remove()); ev({ type: 'read', pages: [bb(d.innerHTML)] }); if (H.onClosePage) H.onClosePage(); };
    // the founders: the first asking only gets their riddle, the next one says the names
    let asked = 0; H.openSay = (hint, say) => { if (asked++) say('Ansel Ingrid Corin'); };
    H.leaveTo = url => ev({ type: 'go', to: (url.match(/\.\.\/([^/]+)\//) || [, url])[1] });
    S.started = true; document.getElementById('veil').classList.add('gone');
    const level = () => P.y > 1.7 ? 1 : 0;
    const spawn = { x: P.x, z: P.z, yaw: H.getLook().yaw, pitch: H.getLook().pitch };
    const at = (x, z, lv) => { P.x = x; P.z = z; P.y = lv ? GY : 0; };
    const ride = up => { const n = 105; for (let k = 1; k <= n; k++) window.setTimeout(() => { const t = k / n, e = t * t * (3 - 2 * t), z = up ? 5.35 + (0.9 - 5.35) * e : 0.9 + (5.5 - 0.9) * e;
      P.x = up ? SX - H.clamp((t - .85) / .15, 0, 1) * 1.4 : SX - H.clamp((.15 - t) / .15, 0, 1) * 1.4; P.z = z; P.y = GY * H.clamp((SZB - z) / (SZB - SZT), 0, 1); H.setLook(up ? 0 : Math.PI, up ? .12 : -.28); }, k * 1000 / 30); };
    const upstairs = t => { if (!t.on) return 0; at(...HALL.up, 1); const a = t.on(); at(...HALL.mid, 0); return a && !t.on() ? 1 : 0; };
    // name the materials after their texture, so the Godot corridors (scripts/castle_hall.gd) can build with the same ones
    const tex = (window.HALLS_ASSETS || {}).tex || {};
    H.scene.traverse(o => { for (const m of [].concat(o.material || [])) { const im = m.map && m.map.image; if (!im || m.name) continue; for (const k in tex) if (tex[k].albedo === im.src) m.name = 'hall_' + k + '_' + m.color.getHexString(); } });
    // a thing is "on" for its own floor: which floor you stand on is the Godot walker's business, not the thing's
    // ... and which side of the alcove's curtain you are on is too
    const on = (t, lv) => { if (!t.on) return true; const was = [P.x, P.y, P.z]; P.y = lv ? GY : 0; if (ID === 'dining-hall' && !lv) { const p = typeof t.pos === 'function' ? t.pos() : t.pos; P.z = p.z < -1 ? -2 : p.z < -.3 ? -.6 : 1.9; P.x = p.z < 0 ? 1.7 : 8; } const ok = !!t.on(); [P.x, P.y, P.z] = was; return ok; };
    const things = H.things.map(t => { const lv = upstairs(t); return { rec: t, kind: 'point', range: t.r || 1.8, cone: t.cone != null ? t.cone : .72, level: lv, wide: false,
      pos: () => typeof t.pos === 'function' ? t.pos() : t.pos, label: () => typeof t.label === 'function' ? t.label() : t.label, enabled: () => on(t, lv), use: () => t.act(t) }; });
    const stair = (label, pos, up) => ({ rec: {}, kind: 'point', range: 2.2, cone: .5, level: up ? 0 : 1, wide: true, pos: () => new T.Vector3(...pos), label: () => label, enabled: () => true, use: () => ride(up) });
    if (HALL.stair) things.push(stair('climb the oak stair', [SX, 1.0, 5.2], true), stair('go down the oak stair', [11.7, GY + 1.0, .8], false));
    return {
      kit: 'halls', title: HALL.title, where: '', intro: HALL.intro, named: () => H.named ? H.named() : {}, spawn, eye: 1.6, walk: 1.7, run: 3.1, fov: 70, physical: true,
      scene: H.scene, camera: cam, renderer: H.renderer, step: () => H.__frame(), ctx: H, busy: () => S.busy,
      things,
      prepare: i => { const t = things[i]; S.seat = null; S.busy = false; S.reading = false; const p = t.pos(); if (t.level) at(...HALL.nearUp(p), 1); else at(...HALL.near(p), 0); },
      sitting: () => !!S.seat, stand: () => H.standUp(),
      view: () => ({ x: cam.position.x, y: cam.position.y, z: cam.position.z, yaw: cam.rotation.y, pitch: cam.rotation.x, fov: cam.fov }),
      mode: () => S.seat ? 'sit' : 'walk', level, place: (x, z) => { P.x = x; P.z = z; }, home: () => at(spawn.x, spawn.z, 0),
      levels: [{ y: 0 }, { y: GY }], bounds: HALL.bounds,
      walkable: (x, z, lv) => { const was = [P.x, P.y, P.z]; [P.x, P.z] = HALL.mid; P.y = lv ? GY : 0; const ok = H.cfg.walkable(x, z) && (!lv || HALL.upper(x, z)); P.x = was[0]; P.y = was[1]; P.z = was[2]; return ok; }, floor: () => 0,
      moods: [['drizzle', '1'], ['rain', '2'], ['storm', '3']].map(([n, k], i) => ({ id: n, label: n, key: k, apply: () => { H.setTod('night', true); H.setRain(i + 1, true); } }))
        .concat(['dawn', 'day', 'gold'].map(n => ({ id: 'time_' + n, label: n === 'gold' ? 'golden hour' : n === 'day' ? 'midday' : 'dawn', key: 'T', apply: () => { H.setRain(1, true); H.setTod(n, true); } }))),
      startMood: () => { at(spawn.x, spawn.z, 0); H.setTod('night', true); H.setRain(2, true); },
      start: () => {}
    };
  }

  async function tower() {
    await until(() => window.__room && window.__room.ctx.__frame);
    const E = window.__room.ctx, P = E.player, cfg = E.cfg;
    E.secrets.clear();
    E.toast = (txt, secret) => ev({ type: secret ? 'secret' : 'toast', text: bb(txt) });
    E.read = (title, html) => ev({ type: 'read', pages: ['[font_size=26]' + bb(title) + '[/font_size]\n\n' + bb(html)] });
    E.sfx = (name, o) => ev({ type: 'sfx', name: name + (o && o.variants ? '1' : ''), variants: (o && o.variants) || 0, db: r4(20 * Math.log10(Math.max(.02, (o && o.volume) || 1))), rate: (o && o.rate) || 1 });
    E.voice = E.ui = () => {};
    E.go = href => ev({ type: 'go', to: (href.match(/\.\.\/([^/]+)\//) || [, href])[1] });
    E.stuck = what => ev({ type: 'toast', text: bb(what || 'The door is stuck. Nothing gives, however hard you push.') });
    const step = () => { window.__manual = DT; E.__frame(); };
    const spawn = { x: P.x, z: P.z, yaw: P.yaw, pitch: P.pitch };
    const label = r => typeof r.label === 'function' ? r.label() : r.label;
    const R = cfg.R || 4;
    return {
      kit: 'tower', title: cfg.title, where: cfg.where || '', intro: (cfg.intro || []).join(' '), spawn, eye: 1.62, walk: 2.0, run: 3.6, fov: 70, env: cfg.env || ['#8aa0b8', '#cdb28a', '#4a3828'],
      physical: false, scene: E.scene, camera: E.camera, renderer: E.renderer, step, ctx: E,
      busy: () => E.anims.length > 0,
      things: E.ix.map(r => ({ rec: r, kind: 'ray', range: r.range, label: () => label(r), enabled: () => !r.off && r.obj.visible !== false, obj: r.obj, use: () => r.fn(E, r) })),
      sitting: () => !!P.lock, stand: () => { if (E.exitEye) E.exitEye(); if (E.standUp) E.standUp(); P.lock = null; },
      view: () => ({ x: E.camera.position.x, y: E.camera.position.y, z: E.camera.position.z, yaw: E.camera.rotation.y, pitch: E.camera.rotation.x, fov: E.fov }),
      mode: () => (E.state && E.state.eyepiece) ? 'eye' : P.lock ? 'sit' : 'walk',
      level: () => 0,
      place: (x, z) => { P.x = x; P.z = z; },
      home: () => { if (!P.lock) { P.x = spawn.x; P.z = spawn.z; P.yaw = spawn.yaw; P.pitch = spawn.pitch; } },
      levels: [{ y: 0 }], bounds: { x0: -R, z0: -R, x1: R, z1: R },
      walkable: (x, z) => { const p = E.__resolve(x, z); return Math.hypot(p[0] - x, p[1] - z) < 1e-4; },
      floor: (x, z) => cfg.floorY ? cfg.floorY(x, z, E) : 0,
      moods: (cfg.moods || []).map((m, i) => ({ id: m.id, label: m.label, key: String(i + 1), apply: () => E.setMood(m.id) })),
      named: () => { const E2 = E; const o = {}; for (const k of ['dome', 'tube', 'skyG', 'scope', 'moon', 'wander', 'sunSpr', 'orrery', 'conLines']) if (E2[k]) o[k] = E2[k]; if (E2.oPlanets) o.planets = E2.oPlanets; if (E2.old) o.oldLiquid = E2.old.userData.liq;
        if (E2.interior) { const B = E2.interior.beds; o.plots = B.flatMap(b => b.plots); o.flowers = B.flatMap(b => b.plots.map(p => p.userData.flowers)); o.soils = B.map(b => b.soil);
          const g = E2.gerald.userData; Object.assign(o, { gerald: E2.gerald, upperJaw: g.upper, lowerJaw: g.lower, geraldHead: g.head });
          o.bud = E2.flower.userData.bud; o.petals = o.bud.children.filter(c => c.userData.pe).map(c => c.userData.pe); o.petalPivots = o.bud.children.filter(c => c.userData.pe); o.budCore = E2.flower.userData.core; o.budLight = E2.flower.userData.pl;
          o.trail = E2.trail; o.ivy = E2.crawl.userData.ivy; o.reveal = E2.crawl.userData.reveal; o.rain = E2.rain.rain; }
        return o; },
      start: () => {}
    };
  }

  // web/shared/cozy-core.js: the Kitchen. Its things are meshes you aim at, like the tower rooms', so it is written as one ('tower' in Godot).
  async function cozy() {
    await until(() => window.__room && window.__room.A && window.__room.A.__frame && document.getElementById('enter'));
    const C = window.__room.A, P = C.P, cfg = C.cfg;
    C.soundOn = false; C.sfx = () => null; C.loop = () => {};
    document.getElementById('enter').click();
    window.__manual = DT;
    const db = v => r4(20 * Math.log10(Math.max(.02, v === undefined ? .6 : v)));
    C.sfx = (name, vol, variants) => { ev({ type: 'sfx', name: name + (variants ? '1' : ''), variants: variants || 0, db: db(vol), rate: 1 }); return null; };
    C.note = (t, sub) => ev({ type: 'toast', text: bb(t + (sub ? '<small>' + sub + '</small>' : '')) });
    C.page = html => ev({ type: 'read', pages: [bb(html)] });
    C.go = (url, msg) => { const to = (url.match(/\.\.\/([^/]+)\//) || [, url])[1]; ev({ type: 'go', to }); };
    // the steamers (the simmering pot, the kettle) puff a new sprite every few frames, so nothing would ever be still: each is
    // made one plume of rising dots instead (wing.gd plays it like the tower rooms' puffs), shown while its steamer is on
    const puff0 = C.puff; C.puff = (...a) => a[7] && a[7].steam ? null : puff0(...a);
    for (const st of C.__steamers || []) {
      const n = Math.round(6 + (st.rate || 3) * 3), seed = Array.from({ length: n }, () => Math.random());
      const pts = new T.Points(new T.BufferGeometry(), new T.PointsMaterial({ color: st.color || 0xffffff, size: (st.size || .1) * 2.6, transparent: true, opacity: .3, depthWrite: false }));
      pts.userData = { n, seed, base: new T.Vector3(st.x, st.y, st.z), spread: .07, rise: .65, speed: .38 };
      pts.frustumCulled = false; pts.visible = !!st.on(); C.scene.add(pts);
      C.tickers.push(() => { pts.visible = !!st.on(); });
    }
    const label = u => typeof u.label === 'function' ? u.label() : u.label;
    const uses = C.__all || Object.values(C.uses);
    const spawn = { x: P.x, z: P.z, yaw: P.yaw, pitch: P.pitch };
    const b = cfg.bounds;
    // the bar of buttons under the room: its hours and moods (the rain and sound buttons are the castle's own)
    const RAIN = ['off', 'drizzle', 'rain', 'storm'];
    const buttons = [...document.querySelectorAll('#ctl button')].filter(x => !RAIN.includes(x.textContent) && x.textContent !== 'sound');
    const moods = buttons.map((x, i) => ({ id: x.textContent.replace(/\s+/g, '_'), label: x.textContent, key: String(i + 1), apply: () => x.click() }));
    return {
      kit: 'tower', title: cfg.title, where: cfg.where || '', intro: cfg.intro || '', spawn, eye: 1.62, walk: 1.7, run: 3.0, fov: 70,
      env: ['#8aa0b8', '#cdb28a', '#4a3828'], physical: false, scene: C.scene, camera: C.camera, renderer: C.renderer, ctx: C,
      step: () => { window.__manual = DT; C.__frame(); },
      busy: () => C.anims.length > 0 || !!C.busy,
      things: uses.map(u => ({ rec: u, kind: 'ray', range: u.dist, label: () => label(u), enabled: () => !(u.hidden && u.hidden()), obj: u.objs.filter(o => o !== C.scene)[0], objs: u.objs.filter(o => o !== C.scene), owns: o => !o.userData.use || o.userData.use === u, use: () => { if (!C.busy) u.act(); } })),   // a teacup on the dresser is the teacup's, not the dresser's
      sitting: () => !!C.seat, stand: () => C.standUp(),
      view: () => ({ x: C.camera.position.x, y: C.camera.position.y, z: C.camera.position.z, yaw: C.camera.rotation.y, pitch: C.camera.rotation.x, fov: C.camera.fov }),
      mode: () => C.seat ? 'sit' : 'walk', level: () => 0,
      place: (x, z) => { P.x = x; P.z = z; P.vx = P.vz = 0; },
      home: () => { if (!C.seat) { P.x = spawn.x; P.z = spawn.z; P.yaw = spawn.yaw; P.pitch = spawn.pitch; } },
      levels: [{ y: 0 }], bounds: { x0: b[0], z0: b[1], x1: b[2], z1: b[3] },
      walkable: (x, z) => !C.blocked(x, z), floor: () => 0,
      moods,      // the room opens as the web page does: the morning bake
      named: () => ({ spoons: C.uses.spoons ? C.uses.spoons.objs : [] }),     // wing_kitchen.gd lays them down when they rest
      start: () => {}
    };
  }

  async function court() {
    await until(() => window.__court && window.__court.__interacts && document.getElementById('enter'));
    const W = window.__court, K = window.CourtKit, P = W.player, cfg = W.cfg;
    window.__manual = DT;
    document.getElementById('enter').click();
    const note = (text, sub) => ev({ type: 'toast', text: bb(text + (sub ? '<small>' + sub + '</small>' : '')) });
    W.say = note;
    const found = new Set();
    W.discover = (id, title, text) => { if (found.has(id)) return false; found.add(id); ev({ type: 'secret', text: bb(title + '<small>Written in your journal</small>'), journal: bb('<p><b>' + title + '.</b> ' + text + '</p>') }); return true; };
    W.found = id => found.has(id);
    W.playOnce = (name, o) => ev({ type: 'sfx', name, db: r4(20 * Math.log10(Math.max(.02, (o && o.volume) || 1))), rate: (o && o.rate) || 1 });
    const kitAreas = W.__areas;
    const xs = kitAreas.flatMap(a => [a.x0, a.x1]), zs = kitAreas.flatMap(a => [a.z0, a.z1]);
    const label = it => typeof it.label === 'function' ? it.label() : it.label;
    const spawn = { x: P.x, z: P.z, yaw: P.yaw, pitch: P.pitch };
    return {
      kit: 'court', title: cfg.title, where: '', intro: (cfg.intro || []).join(' '), spawn, eye: 1.62, walk: 1.85, run: 3.2, fov: 64, physical: true,
      scene: W.scene, camera: W.camera, renderer: W.renderer, step: () => W.sim(DT), ctx: W, sky: () => K.skyUniforms,
      busy: () => W.state.busy,
      things: W.__interacts.map(it => ({ rec: it, kind: 'point', range: it.radius || 1.6, cone: it.cone != null ? it.cone : .45, pos: () => it.pos, label: () => label(it), enabled: () => !it.enabled || !!it.enabled(), use: () => it.use(it) })),
      sitting: () => !!W.state.sit, stand: () => W.standUp(),
      view: () => ({ x: W.camera.position.x, y: W.camera.position.y, z: W.camera.position.z, yaw: W.camera.rotation.y, pitch: W.camera.rotation.x, fov: W.camera.fov }),
      mode: () => W.state.sit ? 'sit' : 'walk', level: () => 0,
      place: (x, z) => { P.x = x; P.z = z; P.vx = P.vz = 0; },
      home: () => {},
      levels: [{ y: 0 }], bounds: { x0: Math.min(...xs), z0: Math.min(...zs), x1: Math.max(...xs), z1: Math.max(...zs) },
      walkable: (x, z) => W.free(x, z), floor: () => 0,
      moods: Object.keys(K.TIMES).map(t => ({ id: 'time_' + t, label: t, key: 'T', apply: () => { W.setTime(t); W.setRain('off'); W.snap(); } }))
        .concat(['off', 'drizzle', 'steady', 'storm', 'fog'].map((r, i) => ({ id: 'rain_' + r, label: ['clear', 'drizzle', 'rain', 'storm', 'fog'][i], key: String(i + 1), apply: () => { W.setTime(cfg.time || 'golden'); W.setRain(r); W.snap(); } }))),
      startMood: () => { W.setTime(cfg.time || 'golden'); W.setRain(cfg.rain || 'off'); W.snap(); },
      start: () => {}
    };
  }

  async function library() {
    await until(() => window.__libx && window.__things);
    const L = window.__libx, S = window.__lib.S, pos = window.__lib.pos, cam = window.__lib.cam;
    window.__manual = DT;
    // the furniture pack arrives after the room is drawn
    let n = 0, same = 0; await until(() => { let k = 0; window.__scene.traverse(() => k++); if (k === n) same++; else same = 0; n = k; return same > 24; }, 120000);
    const SOUNDS = { strike: 'candle/match_strike', catch: 'candle/wick_catch', paper: 'paper/page_turn_1', close: 'paper/book_close', cloth: 'foley/cloth_blanket_1', creak: 'foley/rocking_chair_creak_1', door: 'foley/door_creak_open', roll: 'foley/drawer_open', logs: 'fire/log_settle', whoosh: 'fire/fire_ignite_whoosh' };
    for (const k in L.sfx) L.sfx[k] = () => { if (SOUNDS[k]) ev({ type: 'sfx', name: SOUNDS[k], db: -4, rate: 1 }); };
    let lastNote = '';
    const watchDom = () => { const e = document.getElementById('note'), on = e.classList.contains('on'), h = on ? e.innerHTML : ''; if (h && h !== lastNote) ev({ type: 'toast', text: bb(h) }); lastNote = h; };
    window.__leave = url => ev({ type: 'go', to: (url.match(/([a-z-]+)\/(index\.html|\?|$)/) || [, url])[1] });
    window.__lib.begin();
    const step = () => { L.frame(); watchDom(); if (S.reading) {
        const pages = []; const grab = () => { const c = document.getElementById('pageBody').cloneNode(true); c.querySelectorAll('small,.pg').forEach(x => x.remove()); pages.push(bb(c.innerHTML)); };
        grab(); if (S.book) { const i = S.book.i; for (let p = 1; p < L.BOOKS[i].pages.length; p++) { L.openBook(i, p); grab(); } }
        ev({ type: 'read', pages }); window.__lib.closePage(); events = events.filter(e => !(e.type === 'sfx' && e.name.startsWith('paper') && e.t > 0)); } };
    const things = window.__things;
    const home = { x: pos.x, z: pos.z, yaw: L.yaw(), pitch: L.pitch() };
    return {
      kit: 'library', title: 'The Library', where: '', intro: (document.querySelector('#veil p') || {}).textContent || '', spawn: home, eye: 1.62, walk: 1.5, run: 2.6, fov: 70, physical: true, scene: window.__scene, camera: cam, renderer: L.renderer, step, ctx: L,
      busy: () => S.busy || S.mode === 'ride',
      things: things.map(th => ({ rec: th, kind: 'point', range: th.range, wide: !!th.wide, level: th.lv || 0, walkOnly: !!th.walkOnly, inNook: !!th.inNook, follow: th.follow || '', pos: () => th.pos,
        label: () => th.label(), enabled: () => !!th.label(), use: () => th.act() })),
      prepare: i => { const th = things[i]; S.level = th.lv || 0; if (S.mode !== 'walk') S.mode = 'walk'; S.busy = false; if (S.match > 0) S.match = 30; if (th.follow === 'ladder') th.pos.z = S.ladderZ; if (th.follow === 'ribbon') L.ribbon.getWorldPosition(th.pos);
        const y = S.level ? 4.8 : 0; pos.set(th.pos.x, y, th.pos.z); },
      sitting: () => S.mode === 'sit', stand: () => { window.__lib.settle('walk'); },
      view: () => ({ x: cam.position.x, y: cam.position.y, z: cam.position.z, yaw: cam.rotation.y, pitch: cam.rotation.x, fov: cam.fov }),
      mode: () => S.mode === 'sit' ? 'sit' : 'walk', level: () => S.level,
      place: (x, z) => { pos.x = x; pos.z = z; },
      home: () => {},
      levels: [{ y: 0 }, { y: 4.8 }], bounds: { x0: -9, z0: -1.4, x1: 12, z1: 11.3 },
      walkable: (x, z, lv) => { const was = S.level; S.level = lv; const ok = L.walkable(x, z); S.level = was; return ok; }, floor: () => 0,
      moods: [['drizzle', '1', 0], ['rain', '2', 1], ['storm', '3', 2]].map(([n, k, r]) => ({ id: n, label: n, key: k, apply: () => { S.gold = 0; L.setRain(r); } }))
        .concat([{ id: 'gold', label: 'golden hour', key: 'G', apply: () => { S.gold = 1; S.goldK = 1; } }]),
      startMood: () => { S.gold = 0; L.setRain(1); },
      named: () => L.named(),
      start: () => {}
    };
  }

  // ---------------------------------------------------------------- wait for pictures, hand the clock over
  const scene = A.scene;
  const texturesOf = () => { const s = new Set(); scene.traverse(o => { for (const m of [].concat(o.material || [])) for (const k of ['map', 'normalMap', 'roughnessMap', 'emissiveMap', 'alphaMap', 'metalnessMap']) if (m[k]) s.add(m[k]); }); return [...s]; };
  say('waiting for textures');
  await sleep(2500);
  const there = t => !!(t.image && t.image.complete !== false && t.image.width > 0);
  try { await until(() => texturesOf().every(there), 40000); } catch (e) { console.warn('some textures never arrived'); }
  A.renderer.render = () => {};          // nothing needs drawing while it is stepped
  fakeTimers();
  if (A.startMood) A.startMood();
  for (let i = 0; i < 150; i++) { runTimers(); A.step(); }

  // ---------------------------------------------------------------- every object gets a name, and its state is read from these
  const reg = new Map(); let serial = 0;
  const camChild = o => { for (let p = o; p; p = p.parent) if (p.isCamera) return true; return false; };
  const read = o => { const m = o.material && [].concat(o.material)[0];
    if (!o.matrixAutoUpdate) o.matrix.decompose(o.position, o.quaternion, o.scale);
    return { p: o.position.toArray(), q: o.quaternion.toArray(), s: o.scale.toArray(), v: o.visible ? 1 : 0, a: m && m.opacity !== undefined ? (m.visible === false ? 0 : m.opacity) : 1, e: m && m.emissiveIntensity !== undefined ? m.emissiveIntensity : 0 }; };
  const register = () => { const added = []; scene.traverse(o => { if (o === scene || reg.has(o) || camChild(o)) return; const r = { id: 'n' + serial++, o, parent: o.parent, first: read(o) }; reg.set(o, r); added.push(r); }); return added; };
  register();
  const snapshot = () => { const m = new Map(); for (const [o, r] of reg) { const s = read(o); if (!o.parent) s.v = 0; m.set(r, s); } return m; };
  const far = (a, b, k) => a.some((v, i) => Math.abs(v - b[i]) > k);
  const moved = (a, b) => far(a.p, b.p, 2e-3) || (far(a.q, b.q, 2e-3) && far(a.q, b.q.map(v => -v), 2e-3)) || far(a.s, b.s, 2e-3);
  const looks = (a, b) => a.v !== b.v || Math.abs(a.a - b.a) > .06 || Math.abs(a.e - b.e) > .15;
  const gone = (a, b) => a.a < .01 && b.a < .01 && a.v === b.v;

  // ---------------------------------------------------------------- what moves by itself
  say('watching the room at rest');
  const idle = new Set(), idleLook = new Set(), samples = [snapshot()];
  const lightsNow = () => { const l = []; scene.traverse(o => { if (o.isLight && !camChild(o)) l.push(o); }); return l; };
  const idleLight = new Map(lightsNow().map(l => [l, [l.intensity, l.intensity]]));
  for (let s = 0; s < 40; s++) { for (let i = 0; i < 6; i++) { runTimers(); A.step(); } samples.push(snapshot());
    for (const l of lightsNow()) { const m = idleLight.get(l); if (m) { m[0] = Math.min(m[0], l.intensity); m[1] = Math.max(m[1], l.intensity); } } }
  register();
  // against the first look, so that something as slow as the sky is still caught
  for (let s = 1; s < samples.length; s++) for (const [r, v] of samples[s]) { const u = samples[0].get(r); if (!u) continue; if (moved(u, v)) idle.add(r); if (looks(u, v)) idleLook.add(r); }
  // steady turning (an orrery, the sky) is told as an axis and a speed; other drifting is kept as a loop of poses
  const spins = [], sways = [], IV = 6 * DT;
  const qq = a => new T.Quaternion().fromArray(a);
  for (const r of idle) {
    const seq = samples.map(s => s.get(r)).filter(Boolean); if (seq.length < 10) continue;
    const still = seq.every(s => !far(s.p, seq[0].p, 2e-3) && !far(s.s, seq[0].s, 2e-3));
    const d = []; for (let i = 1; i < 6; i++) d.push(qq(seq[i].q).multiply(qq(seq[i - 1].q).invert()));
    const ang = q => 2 * Math.acos(Math.min(1, Math.abs(q.w)));
    if (still && d.every(q => Math.abs(q.dot(d[0])) > .999999) && ang(d[0]) > 1e-5) { const q = d[0].w < 0 ? new T.Quaternion(-d[0].x, -d[0].y, -d[0].z, -d[0].w) : d[0], n = Math.hypot(q.x, q.y, q.z) || 1;
      spins.push({ n: r.id, axis: arr([q.x / n, q.y / n, q.z / n]), rate: ang(q) / IV }); }
    else if (seq.some(s => far(s.p, seq[0].p, .004) || far(s.q, seq[0].q, .01))) sways.push({ n: r.id, dt: r4(IV), k: seq.map(s => arr(s.p.concat(s.q, s.s))) });
  }

  // ---------------------------------------------------------------- the walkable floor
  const CELL = .08, B = A.bounds, nx = Math.ceil((B.x1 - B.x0) / CELL) + 1, nz = Math.ceil((B.z1 - B.z0) / CELL) + 1;
  const grids = () => A.levels.map((lv, i) => { let s = ''; for (let j = 0; j < nz; j++) for (let k = 0; k < nx; k++) s += A.walkable(B.x0 + k * CELL, B.z0 + j * CELL, i) ? '1' : '0'; return s; });
  const grid0 = grids(); let gridLast = grid0;
  const heights = []; let anyH = false; for (let j = 0; j < nz; j += 2) for (let k = 0; k < nx; k += 2) { const h = r4(A.floor(B.x0 + k * CELL, B.z0 + j * CELL)); if (h) anyH = true; heights.push(h); }

  // ---------------------------------------------------------------- lights, glows, points: as they stand now
  const snap0 = snapshot();
  const lin = c => arr([c.r, c.g, c.b]);
  const tp = new T.Vector3();
  const lightInfo = (l) => { const o = { type: l.isPointLight ? 'point' : l.isSpotLight ? 'spot' : l.isDirectionalLight ? 'directional' : l.isHemisphereLight ? 'hemisphere' : 'ambient', color: lin(l.color), intensity: r4(l.intensity), shadow: !!l.castShadow };
    if (l.distance !== undefined) o.range = r4(l.distance);
    if (l.decay !== undefined) o.decay = l.decay;
    if (l.isSpotLight) { o.angle = r4(l.angle * 2 * 180 / Math.PI); o.penumbra = l.penumbra; }
    if (l.target) { scene.updateMatrixWorld(true); const a = new T.Vector3().setFromMatrixPosition(l.matrixWorld); l.target.updateMatrixWorld(true); tp.setFromMatrixPosition(l.target.matrixWorld); o.dir = arr(tp.sub(a).normalize().toArray()); }
    if (l.isHemisphereLight) o.ground = lin(l.groundColor);
    return o; };

  // ---------------------------------------------------------------- moods
  say('moods');
  const environment = () => { const e = { exposure: r4(A.renderer.toneMappingExposure) };
    if (scene.background && scene.background.isColor) e.bg = lin(scene.background);
    if (scene.fog) e.fog = { color: lin(scene.fog.color), density: scene.fog.density || 0, near: scene.fog.near || 0, far: scene.fog.far || 0 };
    if (A.sky) { const u = A.sky(); e.sky = {}; for (const k in u) { const v = u[k].value; e.sky[k] = typeof v === 'number' ? r4(v) : arr(v.toArray()); } }
    return e; };
  const moodSnap = () => { const lights = {}; for (const [o, r] of reg) if (o.isLight) lights[r.id] = lightInfo(o);
    const looksNow = {}; for (const [o, r] of reg) { const m = o.material && [].concat(o.material)[0]; if (!m) continue; const s = read(o);
      looksNow[r.id] = { v: s.v, a: r4(s.a), e: r4(s.e), c: m.color ? lin(m.color) : [1, 1, 1], size: m.isPointsMaterial ? m.size : 0 }; }
    return { env: environment(), lights, looks: looksNow }; };
  const moods = [];
  for (const m of A.moods) { events = []; m.apply(); for (let i = 0; i < 180; i++) { runTimers(); A.step(); } register();
    moods.push(Object.assign({ id: m.id, label: m.label, key: m.key, toast: (events.find(e => e.type === 'toast') || {}).text || '' }, moodSnap())); }
  if (moods.length) {   // only what differs between moods is worth keeping
    const ids = Object.keys(moods[0].looks);
    for (const id of ids) { const first = JSON.stringify(moods[0].looks[id]); if (moods.every(m => JSON.stringify(m.looks[id]) === first)) for (let i = moods.length - 1; i >= 0; i--) delete moods[i].looks[id]; }
  }
  if (A.startMood) A.startMood(); else if (A.moods.length) A.moods[0].apply();
  for (let i = 0; i < 180; i++) { runTimers(); A.step(); }
  register();

  // ---------------------------------------------------------------- use everything, and write down what happens
  const pack = s => arr(s.p.concat(s.q, s.s, [s.v, s.a, s.e]));
  const labels = () => A.things.map(t => { try { const l = t.label(); return l == null ? null : String(l); } catch (e) { return null; } });
  const enabled = () => A.things.map(t => { try { return !!t.enabled(); } catch (e) { return false; } });
  const same = (a, b) => { for (const [r, s] of a) { const u = b.get(r); if (!u) continue; if (u.v !== s.v) return false; if (idle.has(r) || gone(s, u)) continue; if (moved(s, u) || (!idleLook.has(r) && looks(s, u))) return false; } return true; };
  function runStep(t, maxT) {
    events = []; stepT = 0;
    const lab0 = labels(), en0 = enabled();
    const pre = snapshot(), preL = lightsNow().map(l => [l, l.intensity, l.color.clone()]), tracks = new Map(), cam = [];
    let prev = pre, quiet = 0; const v0 = A.view(), m0 = A.mode();
    t.use();
    for (let f = 1; f < maxT / DT; f++) {
      stepT = f * DT; runTimers(); A.step();
      if (f % 3) continue;
      for (const r of register()) { r.first.v = 0; }
      const now = snapshot(); let changed = false;
      for (const [r, s] of now) { const u = prev.get(r) || r.first; const m = !idle.has(r) && moved(u, s), l = u.v !== s.v || (!idleLook.has(r) && looks(u, s));
        if ((!m && !l) || gone(u, s)) continue; changed = true; if (!tracks.has(r)) tracks.set(r, [[r4(stepT - 3 * DT)].concat(pack(pre.get(r) || r.first))]); tracks.get(r).push([r4(stepT)].concat(pack(s))); }
      prev = now;
      const v = A.view(), last = cam.length ? cam[cam.length - 1] : [0, v0.x, v0.y, v0.z, v0.yaw, v0.pitch];
      if (Math.abs(v.x - last[1]) + Math.abs(v.y - last[2]) + Math.abs(v.z - last[3]) + Math.abs(v.yaw - last[4]) + Math.abs(v.pitch - last[5]) > .01) { cam.push([r4(stepT), r4(v.x), r4(v.y), r4(v.z), r4(v.yaw), r4(v.pitch)]); changed = true; }
      quiet = changed || timers.some(x => x.at - vnow < 2.5) || A.busy() ? 0 : quiet + 1;
      if (stepT > .5 && quiet > 5) break;
    }
    const post = snapshot();
    // a thing that stayed hidden or shown needs its final pose too
    for (const [r, k] of tracks) if (idle.has(r)) k.push([r4(stepT)].concat(pack(post.get(r))));
    const lights = [];
    for (const [l, i, c] of preL) { const r = reg.get(l); if (!r) continue; const band = idleLight.get(l), wob = band ? band[1] - band[0] : 0;
      if (Math.abs(l.intensity - i) > Math.max(.05, wob * 1.2, i * .2) || Math.abs(l.color.r - c.r) + Math.abs(l.color.g - c.g) + Math.abs(l.color.b - c.b) > .2) lights.push({ n: r.id, intensity: r4(l.intensity), color: lin(l.color) }); }
    const mode = A.mode(), v = A.view();
    // only what this use changed: other things keep whatever you have left them saying
    const changed = (was, now) => { const o = {}; now.forEach((x, i) => { if (x !== was[i]) o[i] = x; }); return o; };
    const out = { dur: r4(stepT), tracks: [...tracks].map(([r, k]) => ({ n: r.id, k })), lights, events, labels: changed(lab0, labels()), enabled: changed(en0, enabled()), mode, level: A.level() };
    if (cam.length) out.cam = [[0, r4(v0.x), r4(v0.y), r4(v0.z), r4(v0.yaw), r4(v0.pitch)]].concat(cam);
    if (mode !== 'walk') out.view = { x: r4(v.x), y: r4(v.y), z: r4(v.z), yaw: r4(v.yaw), pitch: r4(v.pitch), fov: v.fov || 70 };
    const g = grids(); if (g.some((s, i) => s !== gridLast[i])) { out.grid = g; gridLast = g; }
    return { out, pre, post };
  }

  const startLabels = labels(), startEnabled = enabled();
  const ix = [];
  for (let i = 0; i < A.things.length; i++) {
    const t = A.things[i];
    say('using ' + (i + 1) + '/' + A.things.length + ' ' + startLabels[i]);
    const entry = { label: startLabels[i], enabled: startEnabled[i], kind: t.kind, range: t.range, steps: [], loop: 0 };
    if (t.cone !== undefined) entry.cone = t.cone;
    for (const k of ['wide', 'level', 'walkOnly', 'inNook', 'follow']) if (t[k] !== undefined) entry[k] = t[k];
    if (A.prepare) A.prepare(i); else A.home();
    if (HALLS) { runTimers(); A.step(); }
    if (t.pos) { entry.pos = arr(t.pos().toArray()); if (!A.prepare) A.place(t.pos().x, t.pos().z + .6); }
    if (t.obj) { const own = reg.get(t.obj); if (own) entry.root = own.id; const ids = []; for (const ob of t.objs || [t.obj]) ob.traverse(o => { const r = reg.get(o); if (r && o.isMesh && !ids.includes(r.id) && (!t.owns || t.owns(o))) ids.push(r.id); }); entry.nodes = ids; }
    for (let k = 0; k < 10; k++) { runTimers(); A.step(); }
    const history = [];
    for (let n = 0; n < 14; n++) {
      const lab = labels()[i];
      if (n && lab == null) break;
      let res; try { res = runStep(t, ID === 'library' ? 14 : 9); } catch (e) { console.error('using ' + startLabels[i] + ': ' + e.stack); break; }
      res.out.label = lab; entry.steps.push(res.out); history.push({ lab, snap: res.pre });
      if (res.out.mode !== 'walk') {          // sat down, lay back or looking through something: get up again, then it all repeats
        entry.loop = n; A.stand(); stepT = 0; events = []; for (let f = 0; f < 90; f++) { runTimers(); A.step(); } break; }
      const now = labels()[i], k = history.findIndex(h => h.lab === now && same(h.snap, res.post));
      if (k >= 0) { entry.loop = k; break; }
      entry.loop = n;
      if (A.prepare) A.prepare(i);
    }
    ix.push(entry);
  }

  // ---------------------------------------------------------------- the model
  say('writing the model');
  const pictures = [], matCache = new Map(), images = new Map(), rough = new Map(), instances = [], points = [], lines = [], sprites = [], glows = [], shaders = [], lightList = [];
  const shareImage = t => { if (!t || !t.image || !t.image.src) return; const first = images.get(t.image.src); if (first) t.image = first; else images.set(t.image.src, t.image); };
  // glTF keeps roughness in green and metalness in blue: a grey roughness picture would dull every metal
  const roughTex = t => { if (!t || !t.image || !t.image.width) return t; const key = t.image; let c = rough.get(key);
    if (!c) { c = document.createElement('canvas'); c.width = Math.min(1024, t.image.width); c.height = Math.min(1024, t.image.height); const g = c.getContext('2d'); g.drawImage(t.image, 0, 0, c.width, c.height);
      const d = g.getImageData(0, 0, c.width, c.height); for (let i = 0; i < d.data.length; i += 4) { d.data[i] = 0; d.data[i + 2] = 255; } g.putImageData(d, 0, 0); rough.set(key, c); }
    const n = t.clone(); if (HALLS) n.source = new T.Source(c); else { n.image = c; n.format = T.RGBFormat; } n.needsUpdate = true; return n; };
  const cleanMat = m => {
    if (matCache.has(m)) return matCache.get(m);
    const kept = m.userData; m.userData = {};     // a room may keep whole objects in here, which cannot be copied
    let n;
    if (m.isShaderMaterial) { n = new T.MeshStandardMaterial({ color: 0x6fb7c4, transparent: true, opacity: .5, side: m.side }); n.name = 'fx_shader_' + shaders.length;
      const u = m.uniforms || {}; shaders.push({ name: n.name, kind: u.uDeep ? 'water' : u.uFlare ? 'fire' : u.uSize ? 'window' : u.uGold ? 'beam' : 'other', deep: u.uDeep ? lin(u.uDeep.value) : null });
    } else if (m.isMeshStandardMaterial || m.isMeshBasicMaterial) { n = m.clone(); n.name = m.name || ''; n.envMap = null; n.lightMap = null; n.aoMap = null; n.bumpMap = null; n.skinning = false;
      if (n.isMeshStandardMaterial) { n.metalnessMap = null; if (n.roughnessMap) { if (n.metalness > 0) { n.roughnessMap = roughTex(n.roughnessMap); n.metalnessMap = n.roughnessMap; } } }
    } else n = new T.MeshStandardMaterial({ color: m.color || 0xffffff, map: m.map || null, side: m.side, transparent: m.transparent, opacity: m.opacity, vertexColors: m.vertexColors });
    for (const k of ['map', 'normalMap', 'emissiveMap', 'alphaMap', 'roughnessMap', 'metalnessMap']) if (n[k] && !there(n[k])) { console.warn('left out a picture that never arrived: ' + k); n[k] = null; }
    for (const k of ['map', 'normalMap', 'emissiveMap', 'alphaMap']) shareImage(n[k]);
    if (!n.metalnessMap) shareImage(n.roughnessMap);
    if (n.transparent && n.opacity < .02) n.opacity = .02;
    if (n.side === T.BackSide) n.side = T.DoubleSide;
    m.userData = kept;
    matCache.set(m, n); return n;
  };
  const geoCache = new Map();
  const cleanGeo = g => {
    if (geoCache.has(g)) return geoCache.get(g);
    const out = new T.BufferGeometry();
    for (const name of ['position', 'normal', 'uv', 'color']) {
      const a = g.attributes[name]; if (!a) continue;
      const src = a.isInterleavedBufferAttribute ? a.data.array : a.array, stride = a.isInterleavedBufferAttribute ? a.data.stride : a.itemSize, off = a.isInterleavedBufferAttribute ? a.offset : 0;
      const k = !a.normalized ? 1 : src instanceof Int8Array ? 127 : src instanceof Uint8Array ? 255 : src instanceof Int16Array ? 32767 : src instanceof Uint16Array ? 65535 : 1;
      const arrF = new Float32Array(a.count * a.itemSize);
      for (let i = 0; i < a.count; i++) for (let j = 0; j < a.itemSize; j++) { const v = src[i * stride + off + j] / k; arrF[i * a.itemSize + j] = isFinite(v) ? v : 0; }
      if (name === 'normal') for (let i = 0; i < a.count; i++) { const x = arrF[i * 3], y = arrF[i * 3 + 1], z = arrF[i * 3 + 2], l = Math.hypot(x, y, z); if (l < 1e-6) arrF.set([0, 1, 0], i * 3); else arrF.set([x / l, y / l, z / l], i * 3); }
      out.setAttribute(name, new T.BufferAttribute(arrF, a.itemSize));
    }
    if (g.index) out.setIndex(new T.BufferAttribute(new Uint32Array(g.index.array), 1));
    for (const gr of g.groups) out.addGroup(gr.start, gr.count, gr.materialIndex);
    if (g.drawRange.count !== Infinity) out.setDrawRange(g.drawRange.start, g.drawRange.count);
    geoCache.set(g, out); return out;
  };
  const b64 = f => { const u = new Uint8Array(f.buffer, f.byteOffset, f.byteLength); let s = ''; for (let i = 0; i < u.length; i += 32768) s += String.fromCharCode.apply(null, u.subarray(i, i + 32768)); return btoa(s); };
  const texData = t => { const im = t && t.image; if (!im || !im.width) return ''; const c = document.createElement('canvas'); c.width = Math.min(256, im.width); c.height = Math.min(256, im.height); c.getContext('2d').drawImage(im, 0, 0, c.width, c.height); return c.toDataURL('image/png').split(',')[1]; };
  const skies = new Set();
  scene.traverse(o => { if (o.isMesh && o.material && o.material.isShaderMaterial && o.material.side === T.BackSide && o.material.uniforms.uTop) skies.add(o); });

  // parents first: the registry is in the order things were met
  const nodes = new Map(), root = new T.Group(); root.name = ID; let meshes = 0;
  for (const [o, r] of reg) {
    const s = snap0.get(r) || r.first, m = o.material && [].concat(o.material)[0];
    let n = null;
    if (o.isInstancedMesh) { const a = new Float32Array(o.count * 16), c = new Float32Array(o.count * 3).fill(1); const col = new T.Color();
      for (let i = 0; i < o.count; i++) { a.set(o.instanceMatrix.array.subarray(i * 16, i * 16 + 16), i * 16); if (o.instanceColor) { o.getColorAt(i, col); c.set([col.r, col.g, col.b], i * 3); } }
      n = new T.Group(); const src = new T.Mesh(cleanGeo(o.geometry), cleanMat(m)); src.name = r.id + '_src'; n.add(src); instances.push({ n: r.id, count: o.count, matrices: b64(a), colors: b64(c) }); meshes++;
    } else if (o.isMesh && !skies.has(o)) { const g = o.geometry;
      const blank = !g.attributes.position || !g.attributes.position.count || (m && m.blending === T.AdditiveBlending && !m.isShaderMaterial);
      if (!blank) { n = new T.Mesh(cleanGeo(g), Array.isArray(o.material) ? o.material.map(cleanMat) : cleanMat(m)); meshes++; }
      else if (m && g.attributes.position) { n = new T.Mesh(cleanGeo(g), (() => { const c = cleanMat(m).clone(); c.name = 'fx_add_' + r.id; return c; })()); meshes++; }
    } else if (o.isSprite) { const size = arr(o.getWorldScale(new T.Vector3()).toArray());
      if (m.blending === T.AdditiveBlending) glows.push({ n: r.id, color: lin(m.color), alpha: r4(s.a), center: arr(o.center.toArray()) });
      else { const im = texData(m.map); let k = pictures.indexOf(im); if (k < 0) { k = pictures.length; pictures.push(im); } sprites.push({ n: r.id, color: lin(m.color), alpha: r4(s.a), pic: k, size }); }   // one copy of each picture, however many sprites wear it
    } else if (o.isPoints) { const g = o.geometry, p = g.attributes.position;
      if (o.userData.seed) points.push({ n: r.id, puff: { count: o.userData.n, base: arr(o.userData.base.toArray()), spread: o.userData.spread, rise: o.userData.rise, speed: o.userData.speed, seed: arr(o.userData.seed) }, size: m.size, color: lin(m.color), opacity: r4(m.opacity), additive: m.blending === T.AdditiveBlending });
      else if (p && p.count) { const c = g.attributes.color; points.push({ n: r.id, pos: b64(new Float32Array(p.array.subarray(0, p.count * 3))), col: c && m.vertexColors ? b64(new Float32Array(c.array.subarray(0, c.count * 3))) : '', size: m.size, attenuate: !!m.sizeAttenuation, color: m.color ? lin(m.color) : [1, 1, 1], opacity: r4(m.opacity === undefined ? 1 : m.opacity), additive: m.blending === T.AdditiveBlending }); }
    } else if (o.isLine) { const g = o.geometry, p = g.attributes.position; if (p && p.count) lines.push({ n: r.id, pos: b64(new Float32Array(p.array.subarray(0, p.count * 3))), segments: !!o.isLineSegments, color: m.color ? lin(m.color) : [1, 1, 1], opacity: r4(m.opacity === undefined ? 1 : m.opacity) });
    } else if (o.isLight) lightList.push(Object.assign({ n: r.id }, lightInfo(o)));
    if (!n) n = new T.Group();
    n.name = r.id;
    n.position.fromArray(s.p); n.quaternion.fromArray(s.q).normalize(); n.scale.fromArray(s.s.map(v => Math.abs(v) < 1e-5 ? 1e-5 : v));
    nodes.set(o, n);
  }
  for (const [o, r] of reg) { const n = nodes.get(o), p = r.parent === scene ? root : nodes.get(r.parent) || root; p.add(n); }
  // empty branches that nothing refers to are noise
  const used = new Set();
  for (const e of ix) { if (e.root) used.add(e.root); (e.nodes || []).forEach(n => used.add(n)); for (const s of e.steps) { s.tracks.forEach(t => used.add(t.n)); s.lights.forEach(t => used.add(t.n)); } }
  [instances, points, lines, sprites, glows, lightList, spins, sways].forEach(l => l.forEach(e => used.add(e.n)));
  moods.forEach(m => { Object.keys(m.looks).forEach(n => used.add(n)); Object.keys(m.lights).forEach(n => used.add(n)); });
  const prune = n => { for (const c of n.children.slice()) prune(c); if (n !== root && !n.isMesh && !n.children.length && !used.has(n.name)) n.parent.remove(n); };
  // pieces the Godot room moves with its own code
  const named = {}; if (A.named) for (const [k, v] of Object.entries(A.named())) { const id = o => { const r = reg.get(o); if (r) used.add(r.id); return r ? r.id : ''; }; named[k] = Array.isArray(v) ? v.map(id) : id(v); }
  prune(root);
  const hidden = []; for (const [o, r] of reg) if (!(snap0.get(r) || r.first).v || !snap0.has(r)) hidden.push(r.id);

  const info = {
    id: ID, kit: A.kit, title: A.title, where: A.where, intro: A.intro, physical: A.physical,
    spawn: { x: r4(A.spawn.x), z: r4(A.spawn.z), yaw: r4(A.spawn.yaw), pitch: r4(A.spawn.pitch) }, eye: A.eye, walk: A.walk, run: A.run, fov: A.fov, env: A.env || null,
    grid: { cell: CELL, x0: B.x0, z0: B.z0, nx, nz, levels: A.levels.map((l, i) => ({ y: l.y, cells: grid0[i] })), heights: anyH ? heights : [] },
    named, start: environment(), lights: lightList, glows, sprites, pictures, points, lines, instances, shaders, spins, sways, hidden, labels: startLabels, enabled: startEnabled, ix, moods
  };
  const opts = { binary: true, onlyVisible: false, maxTextureSize: 1024 };
  const buf = await new Promise((res, rej) => { try { if (HALLS) new Exporter().parse(root, res, rej, opts); else new T.GLTFExporter().parse(root, res, opts); } catch (e) { rej(e); } });
  await fetch('/save/' + ID + '.glb', { method: 'POST', body: buf });
  await fetch('/save/' + ID + '.json', { method: 'POST', body: JSON.stringify(info) });
  say('done: ' + meshes + ' meshes, ' + ix.length + ' things, ' + lightList.length + ' lights, ' + spins.length + ' spins, ' + sways.length + ' sways, ' + (buf.byteLength / 1e6).toFixed(1) + ' MB');
})().catch(e => { document.title = 'export: failed ' + e; console.error('[export] failed ' + (e && e.stack || e)); window.__exportError = String(e && e.stack || e); });
