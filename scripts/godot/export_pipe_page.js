/* Saves the web pipe ritual for Godot, running inside web/shared/pipe-ritual-demo.html (export_anim.py injects it and
 * serves pipe-ritual.js with its parts named): model/PipeSet.glb (table, tray, plants, grinder, pipe, matchbox, thumb)
 * and data/pipe.json (the plants, the helpers' lines, where things stand, and the outlines of the smoke shapes). */
(async () => {
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const say = m => { document.title = 'export: ' + m; };
  say('loading');
  while (!(window.PipeRitual && window.PipeRitual.shapePts && window.THREE && window.THREE.GLTFLoader)) await sleep(500);
  const T = window.THREE, R = window.PipeRitual;
  await new Promise((res, rej) => { const s = document.createElement('script'); s.src = 'https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/exporters/GLTFExporter.js'; s.onload = res; s.onerror = rej; document.head.appendChild(s); });
  const camera = new T.PerspectiveCamera(68, 1, .02, 50), scene = new T.Scene();
  const ritual = R.create(T, { scene, camera, dom: document.body, at: { x: 0, y: .5, z: 0, yaw: 0 }, soundOn: () => false });
  say('waiting for the models');
  await sleep(9000);
  const P = ritual._parts;
  const r5 = v => Math.round(v * 1e5) / 1e5, arr = a => a.map(r5);
  scene.updateMatrixWorld(true);
  const mats = new Map();
  const mat = m => { if (mats.has(m)) return mats.get(m);
    const n = new T.MeshStandardMaterial({ name: m.name || '', color: m.color ? m.color.clone() : 0xffffff, map: m.map || null, roughness: m.roughness === undefined ? .8 : m.roughness, metalness: Math.min(m.metalness || 0, .6),
      side: m.side === T.BackSide ? T.DoubleSide : m.side, transparent: m.transparent, opacity: m.opacity, alphaTest: m.alphaTest || 0 });
    if (m.emissive && m.emissive.getHex()) { n.emissive = m.emissive.clone(); n.emissiveIntensity = m.emissiveIntensity; } mats.set(m, n); return n; };
  const plain = g => { const out = new T.BufferGeometry(); for (const k of ['position', 'normal', 'uv', 'color']) { const a = g.attributes[k]; if (!a) continue; const f = new Float32Array(a.count * a.itemSize);
        const src = a.isInterleavedBufferAttribute ? a.data.array : a.array, stride = a.isInterleavedBufferAttribute ? a.data.stride : a.itemSize, off = a.isInterleavedBufferAttribute ? a.offset : 0;
        const d = !a.normalized ? 1 : src instanceof Int8Array ? 127 : src instanceof Uint8Array ? 255 : src instanceof Int16Array ? 32767 : 65535;
        for (let i = 0; i < a.count; i++) for (let j = 0; j < a.itemSize; j++) f[i * a.itemSize + j] = src[i * stride + off + j] / d; out.setAttribute(k, new T.BufferAttribute(f, a.itemSize)); }
    if (g.index) out.setIndex(new T.BufferAttribute(new Uint32Array(g.index.array), 1)); for (const gr of g.groups) out.addGroup(gr.start, gr.count, gr.materialIndex); return out; };
  let serial = 0;
  const copy = o => { if (o.isSprite || o.isPoints || o.isLine || o.isLight) return null; let n;
    if (o.isMesh) { const m = [].concat(o.material)[0]; if (!m || m.isShaderMaterial || m.blending === T.AdditiveBlending || (m.transparent && m.opacity < .02 && o.name !== 'ember')) return null;
      if (o.isInstancedMesh) { n = new T.Group(); const m4 = new T.Matrix4(); for (let i = 0; i < o.count; i++) { const c = new T.Mesh(plain(o.geometry), mat(m)); o.getMatrixAt(i, m4); m4.decompose(c.position, c.quaternion, c.scale); n.add(c); } }
      else n = new T.Mesh(plain(o.geometry), Array.isArray(o.material) ? o.material.map(mat) : mat(m)); } else n = new T.Group();
    n.name = o.name || 'p' + serial++; n.position.copy(o.position); n.quaternion.copy(o.quaternion); n.scale.copy(o.scale);
    for (const c of o.children) { const k = copy(c); if (k) n.add(k); } return n; };
  const root = new T.Group(); root.name = 'PipeSet';
  for (const g of [ritual.group, ritual.live]) { const n = copy(g); n.position.set(0, 0, 0); n.quaternion.identity(); root.add(n); }
  say('writing');
  const buf = await new Promise((res, rej) => { try { new T.GLTFExporter().parse(root, res, { binary: true, onlyVisible: false, maxTextureSize: 1024 }); } catch (e) { rej(e); } });
  await fetch('/save/PipeSet.glb', { method: 'POST', body: buf });
  const shapes = {};
  for (const k of ['heart', 'star', 'moth', 'flame', 'cloud', 'ring', 'firefly', 'constellation']) shapes[k] = R.shapePts(k).map(q => { const o = {}; for (const f in q) o[f] = Array.isArray(q[f]) ? arr(q[f]) : typeof q[f] === 'number' ? r5(q[f]) : q[f] ? 1 : 0; return o; });
  await fetch('/save/pipe.json', { method: 'POST', body: JSON.stringify({ herbs: R.HERBS, order: R.ORDER, lines: R.LINES, pots: P.pots.map(p => ({ id: p.id, top: arr(p.top.toArray()) })),
    grinder: arr(P.grinder.position.toArray()), pipe: arr(P.pipe.position.toArray()), pipeYaw: r5(P.pipe.rotation.y), matchbox: arr(P.matchbox.position.toArray()), shapes }) });
  say('done pots:' + P.pots.length + ' ' + (buf.byteLength / 1048576).toFixed(1) + 'MB');
})().catch(e => { document.title = 'export: failed ' + e; window.__exportError = String(e && e.stack || e); });
