// Lantern Bath module FURNISH: vanity, two copper basins, the steamed mirror stack, sconces, caddies, towel horse, settee, poufs,
// side table, stove, dressing, discoveries (duck, shell, House Rules), the eight lights, the room probe and ViewStream.
(function () { 'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
LB.modules.furnish = function (LB) {
  const E = LB.E, T = LB.T, PI = Math.PI, G = LB.groups.furnish, D = LB.decor;
  LB.ownDeep(G); LB.ownDeep(D);
  const BT = '../../web/assets/bulk-textures/';
  const walnut = E.mat('walnut_veneer', { size: 0.8, ao: true }), darkWood = E.mat('dark_wood', { size: 0.6, ao: true });
  const marble = E.mat(BT + 'stone/acg-marble-marble001', { size: 1.1, rough: 0.55, env: 1.0, tint: [1.0, 0.97, 0.92] });
  const blackMarble = E.mat(BT + 'stone/acg-marble-marble002', { size: 0.9, rough: 0.6, env: 0.9 });
  const tiles = E.mat(BT + 'roof-tiles/acg-tiles-4-tiles099', { size: 0.45, ao: true, rough: 0.35 });
  const brass = E.mat('brass_aged', { metal: 1, env: 1.3, size: 0.3 }), brightBrass = E.mat(BT + 'metal/acg-metal-2-metal034', { metal: 1, env: 1.4 });
  const copper = E.mat('copper_hammered', { metal: 1, env: 1.3, size: 0.4 });
  const iron = E.mat('cast_iron', { metal: 0.6, env: 0.8 }), damask = E.mat('rose_damask', { size: 0.5, ao: true });
  const velour = E.mat('velour_velvet', { ao: true, tint: [1.0, 0.75, 0.72] }), moss = E.mat('moss_velvet', { size: 0.5, ao: true });
  const sageTowel = E.mat('curly_teddy_natural', { size: 0.25, ao: true, tint: [0.75, 0.85, 0.74] }), roseTowel = E.mat('curly_teddy_natural', { size: 0.25, ao: true, tint: [0.95, 0.8, 0.76] });
  const boucle = E.mat('wool_boucle', { ao: true });
  const invisible = new T.MeshBasicMaterial({ visible: false }); LB.own(invisible);
  const hitBox = (w, h, d, x, y, z, parent) => { const m = new T.Mesh(new T.BoxGeometry(w, h, d), invisible); m.position.set(x, y, z); (parent || G).add(m); return m; };
  const slab = (x0, z0, x1, z1, y0, y1, m, p) => E.slab(x0, z0, x1, z1, y0, y1, m, p || G);
  const col = LB.colliders = LB.colliders || {};
  const mk = (x, y, z, parent) => { const g = new T.Group(); g.position.set(x, y, z); (parent || D).add(g); return g; };
  const cyl = (r0, r1, h, m, x, y, z, p, seg) => E.mesh(new T.CylinderGeometry(r0, r1, h, seg || 12), m, x, y, z, p || G);
  const nocast = o => { o.traverse(c => { if (c.isMesh) c.castShadow = false; }); return o; };
  // load a model, fit it to a target (height or largest dimension), stand it on y 0, centred on x/z, then hand it to cb
  const fit = (name, opts, cb) => {
    E.model(name, obj => {
      const w = new T.Group(); w.add(obj); obj.updateMatrixWorld(true);
      const b = new T.Box3().setFromObject(obj), s = new T.Vector3(); b.getSize(s);
      const k = opts.h ? opts.h / (s.y || 1) : opts.max ? opts.max / (Math.max(s.x, s.y, s.z) || 1) : (opts.scale || 1);
      obj.scale.multiplyScalar(k); obj.updateMatrixWorld(true);
      const b2 = new T.Box3().setFromObject(obj), c = new T.Vector3(); b2.getCenter(c);
      obj.position.x -= c.x; obj.position.z -= c.z; obj.position.y -= opts.mid ? c.y : b2.min.y;
      if (opts.noshadow) nocast(w);
      cb(w, b2.getSize(new T.Vector3()));
    }, { dir: opts.dir, fallback: opts.fallback ? () => opts.fallback() : undefined });
  };

  // ---------------------------------------------------------------- vanity on the west wall (x 0-0.62, z 2.20-4.80)
  slab(0, 2.20, 0.62, 4.80, 0.08, 0.86, walnut); slab(0, 2.24, 0.56, 4.76, 0, 0.08, darkWood);
  slab(0, 2.20, 0.66, 4.80, 0.86, 0.91, marble);
  slab(0, 2.20, 0.03, 4.80, 0.91, 1.15, tiles); slab(0, 2.20, 0.045, 4.80, 1.15, 1.18, blackMarble);
  for (const z of [2.62, 3.50, 4.38]) { slab(0.62, z - 0.37, 0.64, z + 0.37, 0.15, 0.80, darkWood); E.mesh(new T.SphereGeometry(0.018, 10, 8), brightBrass, 0.665, 0.70, z + (z < 3 ? 0.30 : -0.30), G); }
  col.vanity = LB.collideBox(0, 2.20, 0.66, 4.80);

  // ---------------------------------------------------------------- two copper basins, goosenecks, valves; tap(on) turns the handle, pours and fills
  const waterM = new T.MeshStandardMaterial({ color: 0x63a6a0, roughness: 0.05, transparent: true, opacity: 0.8, depthWrite: false }); LB.own(waterM);
  const basinGeo = new T.LatheGeometry([[0.001, 0.0], [0.13, 0.0], [0.16, 0.004], [0.21, 0.07], [0.222, 0.14], [0.21, 0.14], [0.198, 0.075], [0.15, 0.014], [0.001, 0.014]].map(p => new T.Vector2(p[0], p[1])), 28);
  const neckPts = z => [[0.10, 0.91], [0.10, 1.12], [0.115, 1.21], [0.19, 1.20], [0.255, 1.12], [0.26, 1.10]].map(p => new T.Vector3(p[0], p[1], z));
  LB.sinks = [2.85, 4.15].map((z, i) => {
    const bowl = E.mesh(basinGeo, copper, 0.36, 0.91, z, G); bowl.material.side = T.DoubleSide;
    E.mesh(new T.TorusGeometry(0.216, 0.007, 6, 28), brass, 0.36, 1.05, z, G).rotation.x = PI / 2;
    E.mesh(new T.CylinderGeometry(0.02, 0.026, 0.03, 12), brass, 0.36, 0.925, z, G);                          // drain flange
    const water = new T.Mesh(new T.CircleGeometry(0.2, 24), waterM); water.rotation.x = -PI / 2; water.position.set(0.36, 0.93, z); water.renderOrder = 3; G.add(water);
    E.mesh(new T.TubeGeometry(new T.CatmullRomCurve3(neckPts(z)), 24, 0.011, 8), brass, 0, 0, 0, G);
    E.mesh(new T.CylinderGeometry(0.018, 0.022, 0.03, 10), brightBrass, 0.26, 1.095, z, G);                     // aerator
    cyl(0.026, 0.03, 0.05, brass, 0.10, 0.935, z, G);                                                           // tap base
    const valves = [-0.10, 0.10].map(dz => { const v = new T.Group(); v.position.set(0.10, 1.00, z + dz); v.userData.dyn = true; G.add(v);
      cyl(0.008, 0.008, 0.07, brass, 0, -0.035, 0, v, 8); cyl(0.014, 0.018, 0.024, brightBrass, 0, 0.0, 0, v, 10);
      const bar = E.box(0.085, 0.012, 0.012, brightBrass, 0, 0.022, 0, v); for (const sx of [-1, 1]) E.mesh(new T.SphereGeometry(0.011, 8, 6), brightBrass, sx * 0.043, 0.022, 0, v);
      return v; });
    const handle = valves[1];
    const s = { pos: new T.Vector3(0.36, 0.98, z), spout: new T.Vector3(0.26, 1.10, z), handle: new T.Vector3(0.10, 1.00, z + 0.10), water, level: 0, on: false,
      hit: hitBox(0.5, 0.25, 0.5, 0.36, 1.0, z),
      tap(on) { s.on = !!on; const r0 = handle.rotation.y, r1 = on ? PI / 2 : 0; LB.tween(0.4, k => { handle.rotation.y = LB.lerp(r0, r1, k); });
        LB.pour(s.on, 'sink' + i); LB.snd.tap(s.on ? 'open' : 'close'); } };
    return s; });

  // ---------------------------------------------------------------- the mirror stack (section 8). u 0 = viewer's left (south, z 4.58), v 0 = bottom.
  const GL = { x: 0.040, z0: 4.58, z1: 2.42, y0: 1.15, y1: 2.81 };
  const CW = 512, CH = 384, NPX = CW * CH;
  const glassM = new T.MeshStandardMaterial({ color: 0xdfe6e8, metalness: 1, roughness: 0.07, envMapIntensity: 1.0 });
  const glass = new T.Mesh(new T.PlaneGeometry(1, 1), glassM); glass.rotation.y = PI / 2; glass.userData.dyn = true; G.add(glass); LB.probeHide.push(glass);
  // blur layer: painted soft colour blobs (no figure, no face), invisible until reveal(k)
  const blurTex = E.canvasTex(CW, CH, (g, w, h) => {
    const blob = (u, v0, v1, rx, col, a) => { g.save(); try { g.filter = 'blur(18px)'; } catch (e) {} g.globalAlpha = a; g.fillStyle = col; g.beginPath();
      g.ellipse(u * w, (1 - (v0 + v1) / 2) * h, rx * w, (v1 - v0) / 2 * h, 0, 0, 7); g.fill(); g.restore(); };
    // the lamplit room behind you, softly: cream vault and plaster above, the stone wainscot as a soft band, the floor darker below
    // (a flat dark fill read as smudges through the wipe). Integrator.
    { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, '#e2d2b6'); gr.addColorStop(0.5, '#cdb594'); gr.addColorStop(0.62, '#a48a6c'); gr.addColorStop(1, '#8c765e');
      g.fillStyle = gr; g.fillRect(0, 0, w, h); g.save(); try { g.filter = 'blur(10px)'; } catch (e) {} g.globalAlpha = 0.45; g.fillStyle = '#8a7056'; g.fillRect(0, (1 - 0.47) * h, w, 0.08 * h); g.restore(); }
    // heights as a mirror shows them from the wipe spot (you and Elenwë stand below the glass's middle): integrator
    blob(0.50, 0.00, 0.26, 0.11, '#8fb095', 0.9);           // sage towel
    blob(0.50, 0.22, 0.36, 0.05, '#e0bfa4', 0.4);          // a soft, faceless warm blur above it
    blob(0.30, 0.02, 0.34, 0.06, '#d9c9a6', 0.8);           // pale hair
    blob(0.30, 0.00, 0.20, 0.05, '#8fb095', 0.8);           // and sage
    blob(0.12, 0.75, 0.90, 0.05, '#ffb766', 0.9); blob(0.88, 0.75, 0.90, 0.05, '#ffb766', 0.9); blob(0.69, 0.80, 0.92, 0.04, '#ffcf8a', 0.9);
  });
  const blurM = new T.MeshBasicMaterial({ map: blurTex, transparent: true, opacity: 0, depthWrite: false, fog: false });
  const blur = new T.Mesh(glass.geometry, blurM); blur.rotation.y = PI / 2; blur.renderOrder = 5; blur.visible = false; G.add(blur); LB.probeHide.push(blur);
  // the reflection pass: the wiped glass shows the real room from a mirrored eye (a window seen from behind the glass: the virtual eye sits as far behind it as you stand in front,
  // looking through the glass rectangle), drawn small (128 x 96) so bodies are soft colour and nothing is sharp enough to read a face. Only drawn while the wipe is showing, 12 times a second.
  const reflM = new T.MeshBasicMaterial({ transparent: true, opacity: 0, depthWrite: false, fog: false });
  const refl = new T.Mesh(glass.geometry, reflM); refl.rotation.y = PI / 2; refl.renderOrder = 5.5; refl.visible = false; G.add(refl); LB.probeHide.push(refl);
  let reflRT = null, reflCam = null, reflT = 0;
  const reflect = () => { const r = E.renderer, c = E.camera; if (!r || !c || !LB.alive) return;
    const xm = GL.x + 0.015, ex = 2 * xm - c.position.x, d = xm - ex; if (d < 0.2) return;      // you must be in front of the glass
    if (!reflRT) { reflRT = new T.WebGLRenderTarget(128, 96, { minFilter: T.LinearFilter, magFilter: T.LinearFilter, depthBuffer: true }); reflRT.texture.wrapS = T.RepeatWrapping; reflRT.texture.repeat.x = -1; reflRT.texture.offset.x = 1;      // flipped: the glass shows the view from behind it the right way round
      reflCam = new T.PerspectiveCamera(60, 128 / 96, 0.1, 30); reflM.map = reflRT.texture; reflM.needsUpdate = true; }
    const ey = c.position.y, ez = c.position.z, n = 0.1, k = n / d;
    reflCam.position.set(ex, ey, ez); reflCam.rotation.set(0, -PI / 2, 0); reflCam.updateMatrixWorld(true);
    reflCam.projectionMatrix.makePerspective((GL.z1 - ez) * k, (GL.z0 - ez) * k, (GL.y1 - ey) * k, (GL.y0 - ey) * k, n, 30);      // the glass rectangle (camera right = +z)
    reflCam.projectionMatrixInverse.copy(reflCam.projectionMatrix).invert();
    const hidden = []; for (const o of LB.probeHide) if (o && o.visible) { hidden.push(o); o.visible = false; }
    const prev = r.getRenderTarget(), shadowAuto = r.shadowMap.autoUpdate; r.shadowMap.autoUpdate = false;
    const oldClip = r.clippingPlanes; r.clippingPlanes = [new T.Plane(new T.Vector3(1, 0, 0), -xm)];      // the wall behind the glass is not part of the reflection: keep only what is in front of it
    try { r.setRenderTarget(reflRT); r.clear(); r.render(E.scene, reflCam); } catch (e) { console.warn('mirror reflection failed', e); }
    r.clippingPlanes = oldClip; r.setRenderTarget(prev); r.shadowMap.autoUpdate = shadowAuto; for (const o of hidden) o.visible = true; };
  // fog layer: alpha = (1 - cleared) with a floor so it never fully clears (cleared max 0.70)
  const fogCv = document.createElement('canvas'); fogCv.width = CW; fogCv.height = CH; const fogCx = fogCv.getContext('2d'); const fogImg = fogCx.createImageData(CW, CH);
  const clearA = new Float32Array(NPX), noise = new Uint8Array(NPX); for (let i = 0; i < NPX; i++) noise[i] = 215 + Math.random() * 20;
  const fogTex = new T.CanvasTexture(fogCv); fogTex.encoding = T.sRGBEncoding;
  const fogM = new T.MeshStandardMaterial({ map: fogTex, color: 0xffffff, roughness: 1, transparent: true, opacity: 0.85, depthWrite: false });
  const fog = new T.Mesh(glass.geometry, fogM); fog.rotation.y = PI / 2; fog.renderOrder = 6; G.add(fog); LB.probeHide.push(fog);
  const MAXCLEAR = 0.70; let fogBase = 0.85, steam = 1, dirty = true, refogT = 0, anyClear = false;
  // a few resting drip streaks and dots cleared into the fog
  const stampAt = (cu, cv, r, k) => { const cx = cu * CW, cy = (1 - cv) * CH, rp = Math.max(1, r * CH), x0 = Math.max(0, Math.floor(cx - rp)), x1 = Math.min(CW - 1, Math.ceil(cx + rp)), y0 = Math.max(0, Math.floor(cy - rp)), y1 = Math.min(CH - 1, Math.ceil(cy + rp));
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { const d = Math.hypot(x - cx, y - cy) / rp; if (d >= 1) continue; const f = 1 - d * d * (3 - 2 * d), idx = y * CW + x, a = MAXCLEAR * f * k; if (a > clearA[idx]) clearA[idx] = a; } anyClear = true; dirty = true; };
  const resting = new Float32Array(NPX);
  for (const [u, v, len] of [[0.18, 0.92, 0.35], [0.47, 0.96, 0.22], [0.83, 0.90, 0.30], [0.66, 0.97, 0.18]]) for (let t = 0; t <= 1; t += 0.02) stampAt(u + Math.sin(t * 9) * 0.004, v - t * len, 0.004, 0.55);
  for (let i = 0; i < 14; i++) stampAt(0.05 + Math.random() * 0.9, 0.1 + Math.random() * 0.85, 0.005 + Math.random() * 0.004, 0.5);
  resting.set(clearA);
  const redraw = () => { const d = fogImg.data; for (let i = 0; i < NPX; i++) { const o = i * 4, n = noise[i]; d[o] = n; d[o + 1] = n - 2; d[o + 2] = n - 9; d[o + 3] = (1 - clearA[i]) * 255; }
    fogCx.putImageData(fogImg, 0, 0); fogTex.needsUpdate = true; dirty = false; };
  const nop = () => {};
  const layout = () => { const w = GL.z0 - GL.z1, h = GL.y1 - GL.y0, cy = (GL.y0 + GL.y1) / 2, cz = (GL.z0 + GL.z1) / 2;
    for (const [m, x] of [[glass, GL.x + 0.015], [blur, GL.x + 0.018], [refl, GL.x + 0.0195], [fog, GL.x + 0.021]]) { m.scale.set(w, h, 1); m.position.set(x, cy, cz); }
    if (LB.mirror && LB.mirror.hit) { LB.mirror.hit.scale.set(1, h, w); LB.mirror.hit.position.set(0.07, cy, cz); } };
  const stroke = (pts, r, dur) => { const n = (pts.length / 2) | 0; if (n < 1) return; const run = k => { const f = k * (n - 1), i = Math.min(n - 2, Math.floor(f)), t = f - i;
      if (n === 1) stampAt(pts[0], pts[1], r, 1); else { for (let j = 0; j < 4; j++) { const q = i + t - (3 - j) * 0.08; if (q < 0) continue; const qi = Math.min(n - 2, Math.floor(q)), qt = q - qi;
        stampAt(LB.lerp(pts[qi * 2], pts[qi * 2 + 2], qt), LB.lerp(pts[qi * 2 + 1], pts[qi * 2 + 3], qt), r, 1); } } };
    if (!dur || n === 1) { for (let i = 0; i + 1 < n; i++) for (let t = 0; t < 1; t += 0.15) stampAt(LB.lerp(pts[i * 2], pts[i * 2 + 2], t), LB.lerp(pts[i * 2 + 1], pts[i * 2 + 3], t), r, 1); stampAt(pts[n * 2 - 2], pts[n * 2 - 1], r, 1); }
    else LB.tween(dur, run); };
  const writeText = (text, u, v, size) => { const c = document.createElement('canvas'); c.width = CW; c.height = CH; const g = c.getContext('2d'); g.fillStyle = '#fff';
    g.font = 'italic ' + Math.round((size || 0.08) * CH) + 'px Georgia, "Times New Roman", serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(text, u * CW, (1 - v) * CH);
    const px = g.getImageData(0, 0, CW, CH).data; let any = false; for (let i = 0; i < NPX; i++) { const a = px[i * 4 + 3] / 255 * MAXCLEAR; if (a > clearA[i]) { clearA[i] = a; any = true; } } if (any) { anyClear = true; dirty = true; } };
  LB.mirror = { glass, hit: hitBox(0.06, 1, 1, 0.07, 1.98, 3.5), blur, fogMesh: fog,
    fog(base) { fogBase = LB.clamp(base, 0, 1); fogM.opacity = fogBase; },
    wipe(u, v, r) { stampAt(u, v, r === undefined ? 0.1 : r, 1); },
    stroke, write: writeText,
    reveal(k, dur) { const t = LB.clamp(k, 0, 1), a = blurM.opacity; blur.visible = true; if (!dur) { blurM.opacity = t; blur.visible = t > 0; } else LB.tween(dur, p => { blurM.opacity = LB.lerp(a, t, p); blur.visible = blurM.opacity > 0.001; }); },
    worldAt(u, v, out) { return (out || new T.Vector3()).set(0.065, LB.lerp(GL.y0, GL.y1, v), LB.lerp(GL.z0, GL.z1, u)); } };
  layout(); LB.mirror.fog(0.85);
  // the frame: fancy_picture_frame_01 scaled 3.6, canvas hidden, glass sized to the canvas Box3; procedural brass moulding as the fallback
  const frameRoot = new T.Group(); G.add(frameRoot);
  const buildFallbackFrame = () => { const f = new T.Group(); const bw = 0.07, z0 = 2.36, z1 = 4.64, y0 = 1.09, y1 = 2.87;
    slab(0, z0, 0.05, z1, y0, y0 + bw, brass, f); slab(0, z0, 0.05, z1, y1 - bw, y1, brass, f); slab(0, z0, 0.05, z0 + bw, y0, y1, brass, f); slab(0, z1 - bw, 0.05, z1, y0, y1, brass, f);
    slab(0.04, z0 + bw, 0.062, z1 - bw, y0 + bw, y0 + bw + 0.02, brightBrass, f); slab(0.04, z0 + bw, 0.062, z1 - bw, y1 - bw - 0.02, y1 - bw, brightBrass, f);
    GL.z0 = z1 - bw; GL.z1 = z0 + bw; GL.y0 = y0 + bw; GL.y1 = y1 - bw; return f; };
  E.model('fancy_picture_frame_01', obj => {
    try {
      const w = new T.Group(); w.add(obj); obj.rotation.y = PI / 2; obj.updateMatrixWorld(true);
      let cv = null; obj.traverse(c => { if (c.isMesh && /canvas/i.test(c.name + ' ' + (c.parent ? c.parent.name : ''))) cv = cv || c; });
      const b0 = new T.Box3().setFromObject(obj), s0 = b0.getSize(new T.Vector3()); const k = 1.66 / (s0.y || 1);
      obj.scale.multiplyScalar(k); obj.updateMatrixWorld(true);
      const b = new T.Box3().setFromObject(obj), c = b.getCenter(new T.Vector3());
      obj.position.set(-b.min.x, 1.15 - b.min.y, 3.50 - c.z); obj.updateMatrixWorld(true);
      if (cv) { cv.visible = false; const cb = new T.Box3().setFromObject(cv); if (isFinite(cb.min.z) && cb.max.z - cb.min.z > 0.5) { GL.z0 = cb.max.z; GL.z1 = cb.min.z; GL.y0 = cb.min.y; GL.y1 = cb.max.y; } }
      nocast(w); frameRoot.add(w); layout(); LB.mirror.frameSize = new T.Box3().setFromObject(w).getSize(new T.Vector3());
    } catch (e) { console.warn('mirror frame', e); frameRoot.add(buildFallbackFrame()); layout(); }
  }, { fallback: () => { const f = buildFallbackFrame(); frameRoot.add(f); layout(); return new T.Group(); } });

  // ---------------------------------------------------------------- sconces (back-plate, arm, candle_taper); flames are lights 4 and 5
  for (const z of [2.15, 4.85]) {
    cyl(0.07, 0.07, 0.012, brass, 0.025, 2.05, z, G, 20).rotation.z = PI / 2;
    cyl(0.009, 0.009, 0.10, brass, 0.075, 2.03, z, G, 8).rotation.z = PI / 2;
    cyl(0.035, 0.02, 0.012, brightBrass, 0.12, 2.03, z, G, 14);
    const hold = mk(0.12, 2.04, z, G);
    fit('candle_taper', { dir: 'props/', h: 0.10, noshadow: true, fallback: () => { const g = new T.Group(); cyl(0.012, 0.012, 0.10, E.flat(0xf1e6c8), 0, 0.05, 0, g, 10); return g; } }, o => hold.add(o));
  }

  // ---------------------------------------------------------------- vanity-top dressing (small: ViewStream root)
  const dressing = mk(0, 0.91, 0);
  fit('wooden_bowl_02', { dir: '../web/assets/tavern-kitchen/', max: 0.20, noshadow: true, fallback: () => { const g = new T.Group(); cyl(0.09, 0.05, 0.06, walnut, 0, 0.03, 0, g, 16); return g; } }, o => { o.position.set(0.40, 0, 3.50); dressing.add(o); });
  { const soap = cyl(0.04, 0.04, 0.025, E.flat(0xe8d9b4, { rough: 0.7 }), 0.40, 0.045, 3.50, dressing, 14); soap.scale.z = 0.8; }
  fit('brass_vase_03', { dir: '../web/assets/bulk-decor/decor-and-art/', h: 0.15, noshadow: true, fallback: () => { const g = new T.Group(); cyl(0.03, 0.045, 0.15, brass, 0, 0.075, 0, g, 12); return g; } }, o => { o.position.set(0.18, 0, 3.30); dressing.add(o); });
  fit('brass_vase_04', { dir: '../web/assets/bulk-decor/decor-and-art/', h: 0.12, noshadow: true, fallback: () => { const g = new T.Group(); cyl(0.03, 0.04, 0.12, brass, 0, 0.06, 0, g, 12); return g; } }, o => { o.position.set(0.20, 0, 3.70); dressing.add(o); });
  E.box(0.16, 0.025, 0.12, sageTowel, 0.40, 0.0125, 3.85, dressing); E.box(0.15, 0.02, 0.11, sageTowel, 0.40, 0.035, 3.85, dressing).rotation.y = 0.08;

  // ---------------------------------------------------------------- bath caddies on the piers (sockets along z at 1.50, 1.64, 1.76)
  for (const [x0, x1] of [[4.16, 4.32], [2.08, 2.24]]) {
    slab(x0, 1.40, x1, 1.80, 0.06, 0.18, walnut);
    for (const z of [1.42, 1.78]) slab(x0 - 0.005, z - 0.012, x1 + 0.005, z + 0.012, 0.07, 0.185, brass);
    for (const x of [x0 + 0.02, x1 - 0.02]) for (const z of [1.43, 1.77]) E.mesh(new T.SphereGeometry(0.022, 8, 6), brass, x, 0.03, z, G);
  }
  // towel horse (bars at y 0.60, 0.85, 1.05)
  for (const z of [1.55, 2.25]) { E.mesh(new T.CylinderGeometry(0.012, 0.012, 1.10, 8), brass, 1.30, 0.55, z, G); E.mesh(new T.SphereGeometry(0.02, 8, 6), brightBrass, 1.30, 1.11, z, G);
    E.box(0.34, 0.025, 0.05, brass, 1.30, 0.015, z, G); }
  for (const y of [0.60, 0.85, 1.05]) { const b = E.mesh(new T.CylinderGeometry(0.01, 0.01, 0.70, 8), brass, 1.30, y, 1.90, G); b.rotation.x = PI / 2; }
  col.horse = LB.collideBox(1.20, 1.50, 1.40, 2.30);

  // ---------------------------------------------------------------- settee, bolster, poufs, side table
  slab(2.70, 5.55, 3.70, 6.28, 0.05, 0.30, darkWood); slab(2.74, 5.58, 3.66, 6.26, 0.30, 0.44, damask);
  for (const x of [2.70, 3.64]) slab(x, 5.50, x + 0.06, 6.28, 0.05, 0.62, darkWood);                    // arms
  for (const [x, z] of [[2.72, 5.58], [3.68, 5.58], [2.72, 6.26], [3.68, 6.26]]) E.box(0.05, 0.05, 0.05, marble, x, 0.025, z, G);
  { const back = E.box(1.0, 0.46, 0.12, damask, 3.20, 0.645, 5.45, G); back.rotation.x = -Math.atan2(0.20, 0.41); back.position.set(3.20, 0.645, 5.45);
    const frame = E.box(1.0, 0.50, 0.06, darkWood, 3.20, 0.66, 5.37, G); frame.rotation.x = back.rotation.x; }
  { const bol = E.mesh(new T.CylinderGeometry(0.10, 0.10, 0.90, 14), moss, 3.20, 0.60, 5.62, G); bol.rotation.z = PI / 2; }
  col.settee = LB.collideBox(2.70, 5.35, 3.70, 6.30);
  for (const [x, k] of [[3.95, 'poufE'], [2.45, 'poufW']]) { E.cyl(0.22, 0.22, 0.42, velour, x, 0, 6.50, 20, G); E.mesh(new T.TorusGeometry(0.22, 0.012, 6, 24), brass, x, 0.42, 6.50, G).rotation.x = PI / 2; col[k] = LB.collideCircle(x, 6.50, 0.22); }
  E.cyl(0.20, 0.20, 0.03, walnut, 4.40, 0.52, 6.10, 20, G); E.cyl(0.03, 0.03, 0.52, walnut, 4.40, 0, 6.10, 8, G); E.cyl(0.10, 0.12, 0.03, walnut, 4.40, 0, 6.10, 14, G); col.side = LB.collideCircle(4.40, 6.10, 0.20);
  { const lampG = mk(4.48, 0.55, 6.00, G);
    fit('oil_lamp_vintage', { dir: 'lighting/', h: 0.40, fallback: () => { const g = new T.Group(); cyl(0.05, 0.07, 0.10, brass, 0, 0.05, 0, g, 12); cyl(0.045, 0.045, 0.18, E.flat(0xf6e6c0, { rough: 0.2, emissive: 0xffa050 }), 0, 0.19, 0, g, 12); return g; } }, o => lampG.add(o));
    const sm = new T.SpriteMaterial({ map: E.radialTex, color: 0xffa860, blending: T.AdditiveBlending, depthWrite: false, transparent: true, opacity: 0.55, fog: false }); LB.own(sm);
    const spr = new T.Sprite(sm); spr.scale.set(0.22, 0.22, 1); spr.position.set(0, 0.17, 0); lampG.add(spr); }

  // ---------------------------------------------------------------- stove (east wall) with glowing grate and copper flue
  slab(5.75, 2.70, 6.35, 3.30, 0, 0.75, iron); slab(5.72, 2.68, 6.38, 3.32, 0.75, 0.78, iron); slab(5.72, 2.68, 5.76, 3.32, 0, 0.06, iron);
  E.mesh(new T.CylinderGeometry(0.07, 0.07, 2.95, 12), copper, 6.05, 2.225, 3.0, G); E.mesh(new T.CylinderGeometry(0.085, 0.085, 0.06, 12), copper, 6.05, 0.80, 3.0, G);
  { const grateTex = E.canvasTex(128, 80, (g, w, h) => { const gr = g.createLinearGradient(0, h, 0, 0); gr.addColorStop(0, '#ff9a3a'); gr.addColorStop(0.6, '#b8350f'); gr.addColorStop(1, '#3a0c04'); g.fillStyle = gr; g.fillRect(0, 0, w, h);
      g.fillStyle = '#151210'; for (let x = 6; x < w; x += 14) g.fillRect(x, 0, 4, h); g.fillRect(0, 0, w, 6); g.fillRect(0, h - 6, w, 6); });
    const gm = new T.MeshStandardMaterial({ map: grateTex, emissive: 0xff6a20, emissiveMap: grateTex, emissiveIntensity: 1.1, roughness: 0.8 }); LB.own(gm);
    const gp = new T.Mesh(new T.PlaneGeometry(0.34, 0.22), gm); gp.rotation.y = -PI / 2; gp.position.set(5.748, 0.33, 3.0); G.add(gp);
    E.box(0.02, 0.28, 0.40, iron, 5.745, 0.33, 3.0, G); }
  col.stove = LB.collideBox(5.70, 2.60, 6.40, 3.40);

  // ---------------------------------------------------------------- discoveries and small dressing live under LB.decor (ViewStream root)
  LB.duck = { obj: new T.Group() }; LB.duck.obj.position.set(4.59, 0.59, 4.69); LB.duck.obj.userData.dyn = true; G.add(LB.duck.obj);   // not under the ViewStream root: it gets floated
  fit('rubber_duck_toy', { dir: '../web/assets/bulk-decor/leisure/', max: 0.08, fallback: () => { const g = new T.Group(); E.mesh(new T.SphereGeometry(0.035, 12, 10), E.flat(0xf2c230, { rough: 0.4 }), 0, 0.035, 0, g); return g; } }, o => LB.duck.obj.add(o));
  LB.shell = { obj: mk(1.81, 0.59, 4.69) };
  fit('lambis_shell', { dir: 'props/polyhaven/', max: 0.13, fallback: () => { const g = new T.Group(); E.mesh(new T.ConeGeometry(0.04, 0.12, 10), E.flat(0xe8cdb8, { rough: 0.5 }), 0, 0.04, 0, g).rotation.z = PI / 2; return g; } }, o => LB.shell.obj.add(o));
  LB.rules = { obj: mk(6.37, 1.60, 5.20) };
  { const tex = E.canvasTex(320, 400, (g, w, h) => {
      g.fillStyle = '#e7dcc0'; g.fillRect(0, 0, w, h); g.strokeStyle = '#6b5a3a'; g.lineWidth = 3; g.strokeRect(10, 10, w - 20, h - 20);
      g.fillStyle = '#2f2418'; g.textAlign = 'center'; g.font = 'bold 22px Georgia, serif'; g.fillText('THE LANTERN BATH', w / 2, 46);
      g.textAlign = 'left'; g.font = '18px Georgia, serif';
      ['1. Hands and face first.', '2. Down the steps slowly;', '    the second one knows.', '3. Bubbles are not optional.', '4. Everyone stays decent.', '5. Tea afterwards. Always.'].forEach((l, i) => g.fillText(l, 28, 100 + i * 30));
      g.fillStyle = 'rgba(80,66,52,0.55)'; g.font = 'italic 17px "Palatino Linotype", Georgia, serif'; g.fillText('6. Kindly leave Bartholomew', 30, 318); g.fillText('    alone.   W.', 30, 342); });
    const nm = new T.MeshStandardMaterial({ map: tex, roughness: 0.9 }); LB.own(nm);
    const np = new T.Mesh(new T.PlaneGeometry(0.5, 0.62), nm); np.rotation.y = -PI / 2; np.position.set(-0.016, 0, 0); LB.rules.obj.add(np); E.box(0.03, 0.62, 0.5, darkWood, 0, 0, 0, LB.rules.obj);
    for (const [w, h, y, z] of [[0.03, 0.04, 0.33, 0], [0.03, 0.04, -0.33, 0]]) E.box(w, h, 0.54, darkWood, 0, y, z, LB.rules.obj);
    np.position.x = -0.0165; }
  // basket with rolled towels, fern, mossy pot, bath mat, robe on a hook
  fit('basket_wicker_2', { dir: '../web/assets/textiles-wash/', h: 0.42, fallback: () => { const g = new T.Group(); cyl(0.22, 0.17, 0.35, E.flat(0xb08b55, { rough: 0.9 }), 0, 0.175, 0, g, 16); return g; } }, o => { o.position.set(5.90, 0, 4.30); D.add(o);
    for (const [dx, dz, m] of [[-0.06, 0, sageTowel], [0.07, 0.02, roseTowel], [0, -0.07, sageTowel]]) { const r = cyl(0.05, 0.05, 0.20, m, 5.90 + dx, 0.42, 4.30 + dz, D, 12); r.rotation.z = PI / 2; r.rotation.y = dx * 6; } });
  fit('fern_02', { dir: '../web/assets/plants-instruments/', scale: 0.7, fallback: () => { const g = new T.Group(); for (let i = 0; i < 7; i++) { const l = E.box(0.02, 0.5, 0.1, E.flat(0x3f6b3a, { rough: 0.8 }), 0, 0.25, 0, g); l.rotation.set(0.5, i * 0.9, 0.4); } return g; } }, o => { o.position.set(5.85, 0, 6.60); D.add(o); });
  fit('planter_pot_clay', { dir: 'props/polyhaven/', h: 0.28, fallback: () => { const g = new T.Group(); cyl(0.14, 0.10, 0.26, E.flat(0xb5654a, { rough: 0.85 }), 0, 0.13, 0, g, 16); return g; } }, o => { o.position.set(0.60, 0, 6.60); D.add(o);
    fit('moss_01', { dir: '../web/assets/plants-instruments/', max: 0.24, fallback: () => { const g = new T.Group(); E.mesh(new T.SphereGeometry(0.1, 10, 6), E.flat(0x4e6b34, { rough: 1 }), 0, 0, 0, g).scale.y = 0.5; return g; } }, m => { m.position.set(0.60, 0.26, 6.60); D.add(m); }); });
  E.box(0.62, 0.012, 1.0, boucle, 1.47, 0.006 + 0.004, 3.30, D);      // ends at x 1.78 where the raised coping starts, so it no longer sinks into it
  { const hook = mk(1.95, 1.70, 0.03); cyl(0.012, 0.012, 0.09, brass, 0, 0.0, 0.045, hook, 8).rotation.x = PI / 2; E.mesh(new T.SphereGeometry(0.02, 8, 6), brightBrass, 0, 0, 0.095, hook);
    const robeM = E.mat('curly_teddy_natural', { size: 0.3, ao: true, tint: [0.7, 0.82, 0.72] });
    E.box(0.34, 0.80, 0.05, robeM, 0, -0.42, 0.075, hook); E.box(0.10, 0.60, 0.07, robeM, -0.20, -0.45, 0.08, hook).rotation.z = 0.08; E.box(0.10, 0.60, 0.07, robeM, 0.20, -0.45, 0.08, hook).rotation.z = -0.08; }

  // ---------------------------------------------------------------- rim candles: one InstancedMesh of candle_pillar geometry plus flame sprites (no lights)
  const candleSpots = [[1.86, 0.04, 4.62], [4.54, 0.04, 4.62], [1.86, 0.04, 2.40], [4.54, 0.04, 2.40]];
  for (const [cx, cz] of [[1.81, 4.69], [4.59, 4.69]]) for (const [dx, dz] of [[-0.10, -0.08], [0.11, -0.05], [0.0, -0.12]]) candleSpots.push([cx + dx, 0.59, cz + dz]);
  const flameM = new T.SpriteMaterial({ map: E.radialTex, color: 0xffb36b, blending: T.AdditiveBlending, depthWrite: false, transparent: true, opacity: 0.85, fog: false }); LB.own(flameM);
  const flameCore = new T.SpriteMaterial({ map: E.radialTex, color: 0xfff0c8, blending: T.AdditiveBlending, depthWrite: false, transparent: true, opacity: 0.9, fog: false }); LB.own(flameCore);
  const CH_H = 0.13, candleFlames = [];
  const placeCandles = (geo, mat) => { const im = new T.InstancedMesh(geo, mat, candleSpots.length); const m = new T.Matrix4();
    candleSpots.forEach((p, i) => { m.makeTranslation(p[0], p[1], p[2]); im.setMatrixAt(i, m); });
    im.instanceMatrix.needsUpdate = true; im.castShadow = false; D.add(im); };
  // the flames: two Points clouds (glow and core) instead of 22 sprites, so all eleven candles cost two draw calls. Flicker is per-candle
  // brightness through the colour attribute (additive). Point size = world size / tan(fov / 2), so they keep their 0.10 / 0.04 m size.
  for (const [mt, sz] of [[flameM, 0.10], [flameCore, 0.045]]) {
    const n = candleSpots.length, pos = new Float32Array(n * 3), colA = new Float32Array(n * 3);
    candleSpots.forEach((p, i) => { pos.set([p[0], p[1] + CH_H + 0.014, p[2]], i * 3); colA.set([1, 1, 1], i * 3); });
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3)); const ca = new T.BufferAttribute(colA, 3); ca.setUsage(T.DynamicDrawUsage); g.setAttribute('color', ca);
    const pmat = new T.PointsMaterial({ map: mt.map, color: mt.color, size: sz / Math.tan((E.camera.fov || 70) * PI / 360), sizeAttenuation: true, vertexColors: true,
      blending: T.AdditiveBlending, depthWrite: false, transparent: true, opacity: mt.opacity, fog: false }); LB.own(pmat);
    const pts = new T.Points(g, pmat); pts.renderOrder = 4; pts.frustumCulled = false; pts.userData.noStream = true; D.add(pts); if (sz > 0.05) candleFlames.push(ca); }
  E.model('candle_pillar', obj => { try { let mesh = null; obj.updateMatrixWorld(true); obj.traverse(c => { if (c.isMesh && !mesh) mesh = c; });
      const geo = mesh.geometry.clone(); geo.applyMatrix4(mesh.matrixWorld); geo.computeBoundingBox(); const bb = geo.boundingBox, k = CH_H / (bb.max.y - bb.min.y);
      geo.translate(-(bb.min.x + bb.max.x) / 2, -bb.min.y, -(bb.min.z + bb.max.z) / 2); geo.scale(k, k, k); placeCandles(geo, mesh.material);
    } catch (e) { placeCandles(new T.CylinderGeometry(0.022, 0.025, CH_H, 10).translate(0, CH_H / 2, 0), E.flat(0xf1e6c8, { rough: 0.6 })); } },
    { dir: 'props/', fallback: () => { placeCandles(new T.CylinderGeometry(0.022, 0.025, CH_H, 10).translate(0, CH_H / 2, 0), E.flat(0xf1e6c8, { rough: 0.6 })); return new T.Group(); } });
  nocast(D);

  // ---------------------------------------------------------------- the eight point lights (section 6); one shadow caster
  LB.lights = {
    chandelier: E.lamp(3.20, 2.55, 3.10, { color: 0xffb36b, i: 1.4, dist: 7.5, shadow: true, group: 'night', flicker: 0.06, glow: 0.6 }),
    pierW: E.lamp(2.20, 2.20, 1.25, { color: 0xffb060, i: 0.8, dist: 4.5, group: 'niche', glow: 0.5 }),
    pierE: E.lamp(4.20, 2.20, 1.25, { color: 0xffb060, i: 0.8, dist: 4.5, group: 'niche', glow: 0.5 }),
    sconceN: E.flame(0.15, 2.12, 2.15, {}), sconceS: E.flame(0.15, 2.12, 4.85, {}),
    stove: E.lamp(5.85, 0.35, 3.00, { color: 0xff7a3a, i: 0.6, dist: 3, flicker: 0.25, glow: 0 }),
    plinth: E.lamp(3.20, 0.90, 4.80, { color: 0xffa860, i: 0.6, dist: 3.5, glow: 0.3 }),
    under: E.lamp(3.25, -0.55, 3.20, { color: 0x7fd0c8, i: 0.35, dist: 2.6, glow: 0, flicker: 0 }),
  };
  for (const k of ['pierW', 'pierE', 'plinth']) if (LB.lights[k].spr) LB.lights[k].spr.renderOrder = 4;
  // chandelier (shadow caster: its own meshes must not cast, the light sits inside) and the hanging lanterns, on chains up to the vault
  const chain = (x, y0, y1, z) => { const c = cyl(0.006, 0.006, y1 - y0, brass, x, (y0 + y1) / 2, z, G, 6); return c; };
  { const cg = mk(3.20, 2.55, 3.10, G);
    const fallback = () => { const g = new T.Group(); const ring = E.mesh(new T.TorusGeometry(0.28, 0.012, 6, 28), brass, 0, 0.0, 0, g); ring.rotation.x = PI / 2;
      for (let i = 0; i < 6; i++) { const a = i / 6 * PI * 2; cyl(0.016, 0.016, 0.07, E.flat(0xf1e6c8, { rough: 0.6 }), Math.cos(a) * 0.28, 0.0, Math.sin(a) * 0.28, g, 8); } return g; };
    fit('lantern_chandelier_01', { dir: '../web/assets/bulk-decor/lighting/', h: 0.8, mid: true, noshadow: true, fallback }, o => cg.add(o));
    chain(3.20, 2.95, 3.70, 3.10); }
  for (const x of [2.20, 4.20]) { const lg = mk(x, 2.20, 1.25, G);
    const fallback = () => { const g = new T.Group(); cyl(0.12, 0.09, 0.02, brass, 0, -0.17, 0, g, 8); cyl(0.0, 0.14, 0.12, brass, 0, 0.16, 0, g, 8);
      for (let i = 0; i < 4; i++) { const a = i * PI / 2 + PI / 4; E.box(0.012, 0.28, 0.012, brass, Math.cos(a) * 0.10, 0, Math.sin(a) * 0.10, g); } E.mesh(new T.SphereGeometry(0.05, 10, 8), E.flat(0xffe2a0, { rough: 0.3, emissive: 0xffb060 }), 0, -0.04, 0, g); return g; };
    fit('brass_diya_lantern', { dir: 'lighting/', h: 0.55, mid: true, noshadow: true, fallback }, o => lg.add(o));
    chain(x, 2.38, 3.60, 1.25); }
  for (const x of [2.85, 3.55]) { const pg = mk(x, 0.70, 4.75, G);
    fit('brass_diya_lantern', { dir: 'lighting/', h: 0.22, noshadow: true, fallback: () => { const g = new T.Group(); cyl(0.07, 0.09, 0.14, brass, 0, 0.07, 0, g, 8); E.mesh(new T.SphereGeometry(0.04, 8, 6), E.flat(0xffe2a0, { emissive: 0xffa050 }), 0, 0.10, 0, g); return g; } }, o => pg.add(o)); }
  // the procedural furniture is static: one mesh per material (draw calls and shadow-map draws; CONTRACT 10). Integrator.
  if (LB.batch) LB.batch(G);
  LB.vs = null;
  const vs = window.ViewStream ? window.ViewStream.attach(T, { camera: E.camera, root: D }) : null; LB.vs = vs;

  // ---------------------------------------------------------------- the room probe: a cube capture of the finished room, as scene.environment
  let probeRT = null, probeEnv = null, probeAt = -1, probeAsked = false, probeDone = false, clock = 0;
  const runProbe = () => { const r = E.renderer; if (!r || !LB.alive) return;
    const hidden = []; for (const o of LB.probeHide) if (o && o.visible) { hidden.push(o); o.visible = false; }
    let pm = null, cc = null;
    try {
      probeRT = probeRT || new T.WebGLCubeRenderTarget(128, { encoding: T.sRGBEncoding });
      cc = new T.CubeCamera(0.1, 30, probeRT); cc.position.set(3.2, 1.4, 3.0); E.scene.add(cc); cc.update(r, E.scene); E.scene.remove(cc);
      pm = new T.PMREMGenerator(r); const res = pm.fromCubemap(probeRT.texture);
      const prev = probeEnv; probeEnv = res; E.scene.environment = res.texture; if (prev) prev.dispose(); probeDone = true;
    } catch (e) { console.warn('room probe failed', e); }
    if (pm) pm.dispose(); for (const o of hidden) o.visible = true; };
  LB.probe = () => { probeAt = 0.05; };
  const scheduleProbe = delay => { probeAt = clock + delay; };

  let vsStarted = false, ticks = 0;
  return {
    update(dt, t) {
      clock += dt;
      for (const s of LB.sinks) { s.level = LB.clamp(s.level + (s.on ? dt * 0.25 : -dt * 0.02), 0, 1); s.water.position.y = 0.93 + 0.06 * s.level; }
      // mirror: refog +0.02 * steam per 0.5 s (back toward the resting fog), redraw at 4 Hz only while dirty
      if (anyClear) { refogT += dt; if (refogT >= 0.5) { refogT = 0; const dec = 0.02 * (0.5 + steam); let live = false; for (let i = 0; i < NPX; i++) { const c = clearA[i], r = resting[i]; if (c > r) { const n = c - dec; clearA[i] = n > r ? n : r; live = true; } } dirty = true; if (!live) anyClear = false; } }
      if (dirty && (ticks++ & 1) === 0) redraw();
      reflM.opacity = blurM.opacity * 0.85; refl.visible = blur.visible && !!reflRT;
      if (blur.visible && blurM.opacity > 0.02 && E.loading() === 0 && (reflT += dt) >= 1 / 12) { reflT = 0; reflect(); refl.visible = !!reflRT; }
      if (vs) { if (!vsStarted && E.loading() === 0) vsStarted = true; if (vsStarted) vs.tick(dt); }
      for (let j = 0; j < candleFlames.length; j++) { const ca = candleFlames[j]; for (let i = 0; i < ca.count; i++) { const s = 0.88 + Math.sin(clock * 9 + i * 2.1) * 0.08 + Math.sin(clock * 23 + i) * 0.04; ca.setXYZ(i, s, s * 0.97, s * 0.92); } ca.needsUpdate = true; }
      if (!probeAsked && E.loading() === 0) { probeAsked = true; // small things stop casting (each caster is drawn again into all six faces of the chandelier's cube shadow): integrator
        for (const r of [G, D]) r.traverse(o => { if (!o.isMesh || !o.castShadow || !o.geometry) return; if (!o.geometry.boundingSphere) o.geometry.computeBoundingSphere();
          const ws = o.getWorldScale(new T.Vector3()); if (o.geometry.boundingSphere.radius * Math.max(ws.x, ws.y, ws.z) < 0.15) o.castShadow = false; });
        if (LB.batch) { LB.batch(G, { byName: true }); for (const z of D.children.slice()) LB.batch(z, { byName: true }); }   // the loaded models too; decor per ViewStream zone (integrator)
        Promise.resolve(LB.figuresReady).catch(() => {}).then(() => { scheduleProbe(1.0); }); }
      if (probeAt >= 0 && clock >= probeAt) { probeAt = -1; runProbe(); }
    },
    onMood(name, mood) { E.glassSteam(name === 'lanterns' ? 0.5 : 0.2); steam = mood && mood.steam !== undefined ? mood.steam : 1; LB.mirror.fog(mood && mood.mirrorFog !== undefined ? mood.mirrorFog : 0.85); if (probeDone || probeAsked) scheduleProbe(2.5); },
    dispose() { for (const k in LB.lights) { const l = LB.lights[k]; l.light.parent && l.light.parent.remove(l.light); if (l.spr && l.spr.parent) l.spr.parent.remove(l.spr); if (l.flame && l.flame.parent) l.flame.parent.remove(l.flame); }
      if (probeEnv) { probeEnv.dispose(); if (E.scene.environment === probeEnv.texture) E.scene.environment = null; } if (probeRT) probeRT.dispose(); fogTex.dispose(); blurTex.dispose(); if (reflRT) reflRT.dispose(); reflM.dispose(); },
  };
};
})();
