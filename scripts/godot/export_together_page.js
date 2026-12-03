/* Saves what Godot needs for the companions' menu and the bed, from web/bedroom/playable.html:
 * their lines, pet names, standing / holding / lying poses, where your head lies, the height of the quilt, and the bed
 * linen that only shows when you are in it. Writes data/together.json and model/BedLinen.glb. Instructions: export_anim.py. */
(async () => {
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const say = m => { document.title = 'export: ' + m; };
  say('loading');
  await window.__folkReady;
  while (!(window.__room && window.__room.FOLK.length === 2)) await sleep(500);
  await sleep(5000);
  const W = window.__room, T = window.THREE, scene = W.PERF.scene;
  await new Promise((res, rej) => { const s = document.createElement('script'); s.src = 'https://cdn.jsdelivr.net/npm/three@0.128.0/examples/js/exporters/GLTFExporter.js'; s.onload = res; s.onerror = rej; document.head.appendChild(s); });
  const r5 = v => Math.round(v * 1e5) / 1e5, arr = a => a.map(r5);
  const bones = f => { const q = {}; f.root.traverse(b => { if (b.isBone) q[b.name] = arr(b.quaternion.toArray()); }); return q; };
  const state = f => { f.root.updateMatrixWorld(true); const p = new T.Vector3(), q = new T.Quaternion(), s = new T.Vector3(); f.root.matrixWorld.decompose(p, q, s); return { bones: bones(f), pos: arr(p.toArray()), quat: arr(q.toArray()), scale: r5(s.x) }; };
  const meshes = () => { const m = new Map(); const folk = new Set(); for (const f of W.FOLK) f.root.traverse(o => folk.add(o));
    scene.traverse(o => { if (!o.isMesh || folk.has(o)) return; let v = true; for (let p = o; p; p = p.parent) if (!p.visible) v = false; m.set(o, v); }); return m; };

  say('standing poses');
  const poses = {};
  for (const f of W.FOLK) { const was = f.state; poses[f.name] = {}; for (const n of ['stand', 'hold', 'floor']) { f.setState(n); poses[f.name][n] = state(f); } poses[f.name].stand.head = r5(f.headY); f.setState(was); }
  const walking = meshes();

  say('getting into bed');
  const enter = document.getElementById('enter'); if (enter) { enter.disabled = false; enter.click(); }
  await sleep(500);
  const bed = W.things.find(t => { try { return t.label() === 'get into bed'; } catch (e) { return false; } });
  // the greeting at the door has to finish (or be answered) before the bed will take you
  for (let i = 0; i < 120 && W.S.mode !== 'bed'; i++) { if (W.CO.menu) W.CO.menu.done(null); if (W.CO.ask) W.CO.ask(null); if (!W.CO.busy && !W.S.busy) bed.act(); await W.ff(1); await sleep(250); say('getting into bed ' + i + (W.CO.busy ? ' (greeting)' : '')); }
  if (W.S.mode !== 'bed') throw new Error('could not get into bed');
  await sleep(1500); await W.ff(2); scene.updateMatrixWorld(true);
  for (const f of W.FOLK) { f.setState('lie'); poses[f.name].lie = state(f); }
  const lying = meshes();
  const shown = [], gone = [];
  for (const [m, v] of lying) { const was = walking.get(m); if (v && !was) shown.push(m); if (!v && was) gone.push(m); }
  const centre = m => arr(new T.Box3().setFromObject(m).getCenter(new T.Vector3()).toArray());
  // how high the quilt lies over you, on a grid
  const quilt = { x0: -2.8, z0: 0.6, step: 0.05, nx: 25, nz: 25, y: [] };
  for (let j = 0; j < quilt.nz; j++) for (let i = 0; i < quilt.nx; i++) { const y = W.quiltY(quilt.x0 + i * quilt.step, quilt.z0 + j * quilt.step); quilt.y.push(y === null ? -1 : r5(y)); }
  const eye = arr(W.cam.position.toArray()), look = arr(W.cam.getWorldDirection(new T.Vector3()).toArray()), yaw = r5(W.yawOf());

  say('writing the bed linen');
  const mat = m => new T.MeshStandardMaterial({ color: m.color ? m.color.clone() : 0xffffff, map: m.map || null, roughness: m.roughness === undefined ? .9 : m.roughness, metalness: 0, side: m.side === T.BackSide ? T.DoubleSide : m.side });
  const root = new T.Group(); root.name = 'BedLinen';
  shown.forEach((m, i) => { const g = m.geometry, out = new T.BufferGeometry(); for (const k of ['position', 'normal', 'uv']) if (g.attributes[k]) out.setAttribute(k, g.attributes[k]); if (g.index) out.setIndex(g.index); for (const gr of g.groups) out.addGroup(gr.start, gr.count, gr.materialIndex);
    const n = new T.Mesh(out, Array.isArray(m.material) ? m.material.map(mat) : mat(m.material)); m.matrixWorld.decompose(n.position, n.quaternion, n.scale); n.name = 'linen_' + i; root.add(n); });
  const buf = await new Promise((res, rej) => { try { new T.GLTFExporter().parse(root, res, { binary: true, onlyVisible: false, maxTextureSize: 1024 }); } catch (e) { rej(e); } });
  await fetch('/save/BedLinen.glb', { method: 'POST', body: buf });

  const companions = {};
  for (const k of ['elenwe', 'juniper']) companions[k] = { petNames: window.COMPANIONS[k].petNames };
  await fetch('/save/together.json', { method: 'POST', body: JSON.stringify({ say: W.SAY || null, companions, poses, bed: { eye, look, yaw, hide: gone.map(centre), quilt } }) });
  say('done shown:' + shown.length + ' gone:' + gone.length + ' say:' + (W.SAY ? Object.keys(W.SAY.elenwe).length : 0) + ' eye:' + eye.join(','));
})().catch(e => { document.title = 'export: failed ' + e; window.__exportError = String(e && e.stack || e); });
