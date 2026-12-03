/* Exports the circle room (web/bedroom/playable.html) for Unity: CircleRoom.glb and CircleRoom.json.
 * Runs inside the page. export_server.py serves the repository, loads this file into the page and saves what it posts back.
 * Instructions are in unity/CircleRoom/README.md. */
(async () => {
  const W = window.__room, T = window.THREE;
  const say = m => { document.title = 'export: ' + m; console.log('[export] ' + m); };
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  say('waiting for the room');
  await window.__folkReady;
  // wait until models and textures have stopped arriving
  let last = -1, same = 0;
  while (same < 6) { await sleep(1000); const n = performance.getEntriesByType('resource').length; same = n === last ? same + 1 : 0; last = n; }
  await new Promise((res, rej) => { const s = document.createElement('script');
    s.src = 'https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/exporters/GLTFExporter.js'; s.onload = res; s.onerror = rej; document.head.appendChild(s); });

  const scene = W.PERF.scene, PART = W.PART, S = W.S;
  const keys = Object.keys(PART);
  // how the room stands when you open it in Unity: tea up, lanterns down, desk down, roof and shutters closed
  const START = { desk: 1, tea: 1, lamps: 1 };
  S.fireT = 1; for (const c of W.candles) c.target = 1;
  const pose = async f => { for (const k of keys) { PART[k].on = f(k) > 0; PART[k].t = f(k); } W.snap(); S.t = 1.2; await W.ff(.1); scene.updateMatrixWorld(true); };

  // the pose of everything with each part away, then with that part alone out: whatever differs belongs to that part
  say('finding the moving parts');
  const nodes = []; scene.traverse(o => nodes.push(o));
  const grab = () => nodes.map(o => ({ p: o.position.toArray(), q: o.quaternion.toArray(), s: o.scale.toArray(), v: o.visible }));
  const diff = (a, b) => { const d = (x, y) => x.some((v, i) => Math.abs(v - y[i]) > .004); return a.v !== b.v || d(a.p, b.p) || d(a.q, b.q) || d(a.s, b.s); };
  await pose(() => 0); const away = grab();
  await pose(() => 0); const again = grab();      // what moves on its own (sway, steam, flicker) is not a part
  // the two of them breathe and look about all the time: only Juniper's place, which follows the tea table, counts
  const folk = new Set(); for (const f of (W.FOLK || [])) f.root.traverse(o => folk.add(o));
  const rides = (o, k) => !folk.has(o) || (k === 'tea' && W.FOLK.some(f => f.name === 'juniper' && f.root === o));
  const restless = new Set(); nodes.forEach((o, i) => { if (diff(away[i], again[i])) restless.add(i); });
  const moves = {};
  for (const k of ['desk', 'tea', 'lamps', 'sky', 'shut', 'ladder']) {
    await pose(j => j === k ? 1 : 0); const out = grab(); moves[k] = [];
    nodes.forEach((o, i) => { if (!restless.has(i) && rides(o, k) && diff(away[i], out[i])) moves[k].push({ i, a: away[i], b: out[i] }); });
  }
  // a node belongs to one part only: the one that moves it furthest (the rest is sway)
  const far = m => Math.hypot(...m.a.p.map((v, j) => v - m.b.p[j])) + Math.hypot(...m.a.q.map((v, j) => v - m.b.q[j])) + Math.hypot(...m.a.s.map((v, j) => v - m.b.s[j])) + (m.a.v !== m.b.v ? 1 : 0);
  const owner = new Map();
  for (const k in moves) for (const m of moves[k]) { const was = owner.get(m.i); if (!was || far(m) > was.d) owner.set(m.i, { k, d: far(m) }); }
  for (const k in moves) moves[k] = moves[k].filter(m => owner.get(m.i).k === k && far(m) > .02);
  await pose(k => START[k] || 0);
  S.t = 1.3; await W.ff(.1); scene.updateMatrixWorld(true);

  // Everything goes: the room, the two of them (in the pose they hold, as plain meshes), and what is hidden for now
  // (listed in "hidden", so Unity can switch it off). Left out: the welded originals, which would be duplicates, and
  // sprites and points, which are recorded as glows for Unity to draw itself.
  say('building the export copy');
  const skip = new Set();
  const drop = o => o && o.traverse && skip.add(o);
  const moving = new Set(); for (const k in moves) for (const m of moves[k]) moving.add(m.i);
  const index = new Map(nodes.map((o, i) => [o, i]));
  // the flames in the stove window: the one small plane with a shader of its own
  const isFire = o => { const m = [].concat(o.material)[0], p = o.geometry.parameters; return m.isShaderMaterial && !!p && p.width === .2 && p.height === .2; };
  const exportable = o => {
    if (skip.has(o) || o.isSprite || o.isPoints || o.isLine || o.isLight || o.isCamera) return false;
    if (!o.visible && o.userData.merged) return false;
    if (o.isMesh) { const m = [].concat(o.material)[0]; if (!m || (m.blending === T.AdditiveBlending && !isFire(o)) || (m.opacity < .02 && m.transparent)) return false;
      if (m.visible === false) return false; }
    return true;
  };

  const matCache = new Map(), shaders = [];
  const cleanMat = m => {
    if (matCache.has(m)) return matCache.get(m);
    let n;
    if (m.isShaderMaterial) {
      const fire = !!(m.uniforms && !m.uniforms.uRain && m.transparent);
      n = new T.MeshBasicMaterial({ color: fire ? 0xff8a30 : 0x2a3a50, side: m.side });
      n.name = (fire ? 'fx_fire' : 'fx_window') + '_' + shaders.length; shaders.push(n.name);
    } else if (m.isMeshStandardMaterial || m.isMeshBasicMaterial) { n = m.clone(); n.name = m.name || ''; n.envMap = null; n.lightMap = null; n.aoMap = null; n.skinning = false; n.morphTargets = false; n.morphNormals = false;
      if (n.isMeshStandardMaterial && n.roughnessMap && n.metalnessMap && n.roughnessMap !== n.metalnessMap) n.metalnessMap = null;
    } else { n = new T.MeshStandardMaterial({ color: m.color || 0xffffff, map: m.map || null, side: m.side, transparent: m.transparent, opacity: m.opacity }); }
    if (n.side === T.BackSide) n.side = T.DoubleSide;      // glTF has no inside-only faces
    matCache.set(m, n); return n;
  };
  // GLTFExporter r128 can't write interleaved or normalized-integer data: unpack to plain floats
  const geoCache = new Map();
  const cleanGeo = g => {
    if (geoCache.has(g)) return geoCache.get(g);
    const out = new T.BufferGeometry();
    for (const name of ['position', 'normal', 'uv', 'color']) {
      const a = g.attributes[name]; if (!a) continue;
      const arr = new Float32Array(a.count * a.itemSize), src = a.isInterleavedBufferAttribute ? a.data.array : a.array;
      const stride = a.isInterleavedBufferAttribute ? a.data.stride : a.itemSize, off = a.isInterleavedBufferAttribute ? a.offset : 0;
      const k = !a.normalized ? 1 : src instanceof Int8Array ? 127 : src instanceof Uint8Array ? 255 : src instanceof Int16Array ? 32767 : src instanceof Uint16Array ? 65535 : 1;
      for (let i = 0; i < a.count; i++) for (let j = 0; j < a.itemSize; j++) { const v = src[i * stride + off + j] / k; arr[i * a.itemSize + j] = k > 1 ? Math.max(v, -1) : v; }
      out.setAttribute(name, new T.BufferAttribute(arr, a.itemSize));
    }
    if (g.index) out.setIndex(new T.BufferAttribute(new Uint32Array(g.index.array), 1));
    for (const gr of g.groups) out.addGroup(gr.start, gr.count, gr.materialIndex);
    if (g.drawRange.count !== Infinity) out.setDrawRange(g.drawRange.start, g.drawRange.count);
    geoCache.set(g, out); return out;
  };

  // a skinned mesh, frozen as it stands: each vertex moved by its bones
  const bake = o => { o.skeleton.update(); const src = o.geometry, pos = src.attributes.position, out = new T.BufferGeometry(), arr = new Float32Array(pos.count * 3), v = new T.Vector3();
    for (let i = 0; i < pos.count; i++) { o.boneTransform(i, v); arr[i * 3] = v.x; arr[i * 3 + 1] = v.y; arr[i * 3 + 2] = v.z; }
    out.setAttribute('position', new T.BufferAttribute(arr, 3));
    const plain = cleanGeo(src); if (plain.attributes.uv) out.setAttribute('uv', plain.attributes.uv); if (plain.attributes.color) out.setAttribute('color', plain.attributes.color);
    if (plain.index) out.setIndex(plain.index); for (const gr of src.groups) out.addGroup(gr.start, gr.count, gr.materialIndex);
    if (src.drawRange.count !== Infinity) out.setDrawRange(src.drawRange.start, src.drawRange.count);
    out.computeVertexNormals(); return out; };
  const names = new Map(), hidden = [], godotHidden = [];
  const denCush = new Set((W.DEN && W.DEN.cush) || []);
  let serial = 0, meshes = 0;
  const copy = o => {
    if (!exportable(o)) return null;
    let n;
    if (o.isInstancedMesh) {      // glTF from r128 has no instancing: one mesh for each instance
      n = new T.Group(); const m4 = new T.Matrix4(), col = new T.Color(), base = [].concat(o.material)[0], tints = new Map();
      for (let i = 0; i < o.count; i++) {
        let mat = cleanMat(base);
        if (o.instanceColor) { o.getColorAt(i, col); const hex = col.getHex(); if (!tints.has(hex)) { const t = mat.clone(); t.color.multiply(col); tints.set(hex, t); } mat = tints.get(hex); }
        const c = new T.Mesh(cleanGeo(o.geometry), mat); o.getMatrixAt(i, m4); m4.decompose(c.position, c.quaternion, c.scale); c.name = 'inst_' + serial++; n.add(c); meshes++;
      }
    } else if (o.isSkinnedMesh) { n = new T.Mesh(bake(o), Array.isArray(o.material) ? o.material.map(cleanMat) : cleanMat(o.material)); meshes++;
    } else if (o.isMesh) {
      if (!o.geometry.attributes.position || !o.geometry.attributes.position.count) n = new T.Group();
      else { n = new T.Mesh(cleanGeo(o.geometry), Array.isArray(o.material) ? o.material.map(cleanMat) : cleanMat(o.material)); meshes++; }
    } else n = new T.Group();
    n.name = 'n' + serial++; names.set(o, n.name);
    if (!o.visible && !moving.has(index.get(o))) hidden.push(n.name);
    const p = o.geometry && o.geometry.parameters, leaning = !!p && p.width === .42 && p.height === .34 && p.depth === .12;
    if (denCush.has(o) || leaning) godotHidden.push(n.name);   // the bubble den's cushions, floor and wall: Godot only (Unity keeps them)
    if (o.matrixAutoUpdate) { n.position.copy(o.position); n.quaternion.copy(o.quaternion); n.scale.copy(o.scale); }
    else o.matrix.decompose(n.position, n.quaternion, n.scale);
    if (moving.has(index.get(o))) { n.position.copy(o.position); n.quaternion.copy(o.quaternion); n.scale.copy(o.scale); }
    for (const ch of o.children) { const c = copy(ch); if (c) n.add(c); }
    // empty branches are noise, unless something moves them
    if (!n.isMesh && !n.children.length && !moving.has(index.get(o))) return null;
    return n;
  };
  const root = new T.Group(); root.name = 'CircleRoom';
  for (const ch of scene.children) { const c = copy(ch); if (c) root.add(c); }

  // colliders and meshes were welded by the page: the welded originals are hidden, so they were left out above
  say('reading lights and parts');
  const linear = c => { const l = c.clone(); return [l.r, l.g, l.b]; };
  // the exported node a light or glow rides on, so it moves with its lantern
  const carrier = o => { for (let p = o.parent; p; p = p.parent) if (names.has(p)) return names.get(p); return ''; };
  // flames and halos are sprites in the page: record them, Unity draws its own
  const warm = c => c.r > .98 && c.g > .98 && c.b > .98 ? [1, .48, .12] : linear(c);      // the page's glow picture is amber; a white tint means "as painted"
  const glows = [], wp = new T.Vector3(), ws = new T.Vector3();
  scene.traverse(o => {
    if (!o.isSprite || o.material.blending !== T.AdditiveBlending || o.material.opacity < .02) return;
    for (let p = o; p; p = p.parent) if (!p.visible || skip.has(p) || p.isCamera) return;
    o.getWorldPosition(wp); o.getWorldScale(ws);
    glows.push({ pos: wp.toArray(), size: [ws.x, ws.y], color: warm(o.material.color), alpha: o.material.opacity, flame: ws.x < .06, parent: carrier(o) });
  });
  // the halos of the string lights are points
  scene.traverse(o => {
    if (!o.isPoints || o.material.blending !== T.AdditiveBlending || o.material.opacity < .02 || o.material.size < .2) return;
    for (let p = o; p; p = p.parent) if (!p.visible || p.isCamera) return;
    const a = o.geometry.attributes.position;
    for (let i = 0; i < a.count; i++) { wp.fromBufferAttribute(a, i).applyMatrix4(o.matrixWorld);
      glows.push({ pos: wp.toArray(), size: [o.material.size, o.material.size], color: warm(o.material.color), alpha: o.material.opacity * .6, flame: false, parent: carrier(o) }); }
  });
  const people = (W.FOLK || []).filter(f => names.has(f.root)).map(f => ({ name: f.name, node: names.get(f.root), doing: f.state }));
  const lights = [], tp = new T.Vector3();
  scene.traverse(l => {
    if (!l.isLight || l.userData.pool || skip.has(l)) return;
    if (l.parent && l.parent.isCamera) return;
    const o = { type: l.isPointLight ? 'point' : l.isSpotLight ? 'spot' : l.isDirectionalLight ? 'directional' : l.isHemisphereLight ? 'hemisphere' : 'ambient',
      color: linear(l.color), intensity: l.intensity, shadow: !!l.castShadow };
    l.getWorldPosition(wp); o.pos = wp.toArray();
    if (l.distance !== undefined) o.range = l.distance;
    if (l.isSpotLight) { o.angle = l.angle * 2 * 180 / Math.PI; l.target.updateMatrixWorld(true); l.target.getWorldPosition(tp); o.target = tp.toArray(); }
    if (l.isHemisphereLight) o.ground = linear(l.groundColor);
    o.parent = carrier(l);
    if (o.intensity > .001) lights.push(o);
  });
  const parts = Object.keys(moves).map(k => ({ name: k, start: START[k] || 0,
    moves: moves[k].filter(m => names.has(nodes[m.i])).map(m => ({ node: names.get(nodes[m.i]), away: m.a, out: m.b })) }));
  const prompts = [];
  const where = { desk: 'fold the desk', tea: 'the tea table', lamps: 'the lanterns' };
  for (const t of W.things) {
    let label = null; try { label = t.label(); } catch (e) {}
    for (const k in where) if (label && label.indexOf(k === 'desk' ? 'desk' : k === 'tea' ? 'tea table' : 'lanterns') >= 0) prompts.push({ part: k, pos: t.pos.toArray(), range: t.range });
  }
  // where you can stand: walk the page's own collision over a grid, so Unity gets exactly the same floor
  const info = {
    spawn: W.cam.position.toArray(), yaw: W.yawOf(),
    centre: [1.36, 0, 1.2], radius: 2.25,
    solids: W.solids().map(c => ({ x0: c[0], x1: c[1], z0: c[2], z1: c[3] })),
    den: (({ x, z, r, y, d, th, half, phi, back, step, rise }) => ({ x, z, r, y, d, th, half, phi, back, step, rise }))(W.DEN),
    exposure: W.renderer.toneMappingExposure, lights, glows, parts, prompts, hidden, godotHidden, people,
  };

  say('writing ' + meshes + ' meshes');
  const buf = await new Promise((res, rej) => { try { new T.GLTFExporter().parse(root, res, { binary: true, onlyVisible: false, maxTextureSize: 2048, forceIndices: false }); } catch (e) { rej(e); } });
  await fetch('/save/CircleRoom.glb', { method: 'POST', body: buf });
  await fetch('/save/CircleRoom.json', { method: 'POST', body: JSON.stringify(info) });
  say('done: ' + meshes + ' meshes, ' + lights.length + ' lights, ' + (buf.byteLength / 1048576).toFixed(1) + ' MB');
  window.__exportDone = true;
})().catch(e => { document.title = 'export: failed ' + e; console.error(e); window.__exportError = String(e && e.stack || e); });
