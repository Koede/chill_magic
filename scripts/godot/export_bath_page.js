/* Exports the Lantern Bath (web/bathhouse/index.html) for Godot: LanternBath.glb and LanternBath.json.
 * Runs inside the page, injected by scripts/godot/export_bath.mjs, which posts the result back. See godot/CircleRoom/README.md. */
(async () => {
  const LB = window.__bathhouse.LB, T = window.THREE, E = LB.E;
  const say = m => { document.title = 'export: ' + m; console.log('[export] ' + m); };
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  await sleep(4000);
  const scene = LB.scene; scene.updateMatrixWorld(true);
  const T_ = T;
  const skip = new Set(), moving = new Set(), index = new Map();
  const isFire = () => false;
  const exportable = o => {
    if (skip.has(o) || o.isSprite || o.isPoints || o.isLine || o.isLight || o.isCamera) return false;
    if (!o.visible && o.userData.merged) return false;
    if (o.isMesh) { const m = [].concat(o.material)[0]; if (!m || (m.blending === T.AdditiveBlending) || (m.opacity < .02 && m.transparent)) return false;
      if (m.visible === false) return false; }
    return true;
  };
  const matCache = new Map(), shaders = [];
  const cleanMat = m => {
    if (matCache.has(m)) return matCache.get(m);
    let n;
    if (m.isShaderMaterial) {
      n = new T.MeshStandardMaterial({ color: 0x6fb7c4, transparent: true, opacity: .55, roughness: .15, side: m.side });
      n.name = 'water_' + shaders.length; shaders.push(n.name);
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
  const names = new Map(), hidden = [];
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
    if (o.matrixAutoUpdate) { n.position.copy(o.position); n.quaternion.copy(o.quaternion); n.scale.copy(o.scale); }
    else o.matrix.decompose(n.position, n.quaternion, n.scale);
    if (moving.has(index.get(o))) { n.position.copy(o.position); n.quaternion.copy(o.quaternion); n.scale.copy(o.scale); }
    for (const ch of o.children) { const c = copy(ch); if (c) n.add(c); }
    // empty branches are noise, unless something moves them
    if (!n.isMesh && !n.children.length && !moving.has(index.get(o))) return null;
    return n;
  };
  const root = new T.Group(); root.name = 'LanternBath';
  for (const ch of scene.children) { const c = copy(ch); if (c) root.add(c); }
  const linear = c => { const l = c.clone(); return [l.r, l.g, l.b]; };
  const carrier = o => { for (let p = o.parent; p; p = p.parent) if (names.has(p)) return names.get(p); return ''; };
  const warm = c => c.r > .98 && c.g > .98 && c.b > .98 ? [1, .48, .12] : linear(c);
  const glows = [], wp = new T.Vector3(), ws = new T.Vector3(), tp = new T.Vector3();
  scene.traverse(o => {
    if (!o.isSprite || o.material.blending !== T.AdditiveBlending || o.material.opacity < .02) return;
    for (let p = o; p; p = p.parent) if (!p.visible || p.isCamera) return;
    o.getWorldPosition(wp); o.getWorldScale(ws);
    glows.push({ pos: wp.toArray(), size: [ws.x, ws.y], color: warm(o.material.color), alpha: o.material.opacity, flame: ws.x < .06, parent: carrier(o) });
  });
  const lights = [];
  scene.traverse(l => {
    if (!l.isLight || l.userData.pool) return;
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
  // the floor: how high the ground is on a 0.1 m grid (steps, the sunken pool)
  const B = { x0: 0.15, z0: 0.15, x1: 6.25, z1: 7.05 }, g = .1, nx = Math.round((B.x1 - B.x0) / g) + 1, nz = Math.round((B.z1 - B.z0) / g) + 1, ground = [];
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) ground.push(+(E.ground(B.x0 + i * g, B.z0 + j * g) || 0).toFixed(3));
  const info = { spawn: [E.player.x, 0, E.player.z], yaw: E.player.yaw, bounds: B, grid: { step: g, nx, nz, heights: ground },
    boxes: (window.__boxes || []).filter(b => b.on).map(b => ({ x0: b.x0, x1: b.x1, z0: b.z0, z1: b.z1 })),
    circles: (window.__circles || []).filter(c => c.on).map(c => ({ x: c.x, z: c.z, r: c.r })),
    exposure: E.renderer.toneMappingExposure, lights, glows, hidden };
  say('writing ' + meshes + ' meshes');
  const buf = await new Promise((res, rej) => { try { new T.GLTFExporter().parse(root, res, { binary: true, onlyVisible: false, maxTextureSize: 2048 }); } catch (e) { rej(e); } });
  let bin = ''; const u = new Uint8Array(buf); for (let i = 0; i < u.length; i += 32768) bin += String.fromCharCode.apply(null, u.subarray(i, i + 32768));
  window.__result = { glb: btoa(bin), json: JSON.stringify(info), meshes, lights: lights.length };
  say('done: ' + meshes + ' meshes, ' + lights.length + ' lights');
})().catch(e => { document.title = 'export: failed ' + e; window.__exportError = String(e && e.stack || e); });
