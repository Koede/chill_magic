/* Runs inside web/bedroom/playable.html, injected by export_folk.mjs: exports each companion as a skinned glTF. */
(async () => {
  const W = window.__room, T = window.THREE;
  const plain = m => { const n = new T.MeshStandardMaterial({ name: m.name, color: m.color ? m.color.clone() : 0xffffff, map: m.map || null, transparent: m.transparent, opacity: m.opacity,
      alphaTest: m.alphaTest || 0, side: m.side === T.BackSide ? T.DoubleSide : m.side, roughness: m.roughness === undefined ? .6 : m.roughness, metalness: 0 });
    if (m.emissive && m.emissiveMap === null && m.emissive.getHex()) { n.emissive = m.emissive.clone(); n.emissiveIntensity = m.emissiveIntensity; } return n; };
  // GLTFExporter r128 mixes up the vertex data of morphing meshes that share one geometry (the faces come out about 3 mm wide).
  // So each morphing mesh gets a geometry of its own.
  const splitMorphing = root => root.traverse(o => { if (o.isSkinnedMesh && o.geometry.morphAttributes.position) o.geometry = o.geometry.clone(); });
  const glb = {}, info = {};
  for (const f of W.FOLK) {
    const root = f.root; root.updateMatrixWorld(true);
    splitMorphing(root);
    const keep = { p: root.position.clone(), q: root.quaternion.clone(), s: root.scale.clone() };      // exported at the origin: Godot puts them where the baked figure stands
    root.position.set(0, 0, 0); root.quaternion.identity(); root.scale.set(1, 1, 1); root.updateMatrixWorld(true);
    const saved = []; root.traverse(o => { if (o.isMesh) { saved.push([o, o.material]); o.material = Array.isArray(o.material) ? o.material.map(plain) : plain(o.material); } });
    const buf = await new Promise((res, rej) => { try { new T.GLTFExporter().parse(root, res, { binary: true, onlyVisible: false, maxTextureSize: 2048, trs: true }); } catch (e) { rej(e); } });
    for (const [o, m] of saved) o.material = m;
    root.position.copy(keep.p); root.quaternion.copy(keep.q); root.scale.copy(keep.s); root.updateMatrixWorld(true);
    let bin = ''; const u = new Uint8Array(buf); for (let i = 0; i < u.length; i += 32768) bin += String.fromCharCode.apply(null, u.subarray(i, i + 32768));
    const name = f.name === 'elenwe' ? 'Elenwe' : 'Juniper'; glb[name] = btoa(bin);
    info[f.name] = { file: name, doing: f.state, root: { pos: root.position.toArray(), yaw: root.rotation.y } };
  }
  window.__result = { glb, info };
})().catch(e => { window.__exportError = String(e && e.stack || e); });
