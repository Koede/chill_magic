/* Records the web Lantern Bath's wash for Godot, running inside the page (export_take.py injects it).
 * The page is stepped by hand at 30 frames a second and sampled at 15: both attendants (bones and face), your own
 * body and its linen, every prop, the player's eye, any pouring stream, and each spoken line and sound cue.
 * Saves LBTake.glb (props and linen, as separate named pieces) and bath_take.json. */
(async () => {
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const say = m => { document.title = 'export: ' + m; };
  say('loading');
  while (!(window.__bathhouse && window.__bathhouse.LB && window.LB.__ST && Object.keys(window.LB.__ST).length > 1)) await sleep(500);
  await sleep(2500);
  const B = window.__bathhouse, LB = B.LB, E = LB.E, T = window.THREE, ST = LB.__ST, P = LB.P, sc = LB.sc;
  const enter = document.getElementById('enter'); if (enter) { enter.disabled = false; enter.click(); }
  await sleep(500);
  window.__manual = 1 / 30;                     // the kit's own loop stops; we drive it
  await sleep(300);
  E.renderer.render = () => {};                 // nothing needs drawing
  const r4 = v => Math.round(v * 1e4) / 1e4, arr = a => a.map(r4);
  const wp = new T.Vector3(), wq = new T.Quaternion(), ws = new T.Vector3();
  const xform = o => { o.updateWorldMatrix(true, false); o.matrixWorld.decompose(wp, wq, ws); return arr([wp.x, wp.y, wp.z, wq.x, wq.y, wq.z, wq.w, ws.x, ws.y, ws.z]); };
  const seen = o => { for (let p = o; p; p = p.parent) if (!p.visible) return false; return true; };

  // ---------------------------------------------------------------- the actors
  const FACE = ['Fcl_EYE_Close', 'Fcl_MTH_A', 'Fcl_MTH_O', 'Fcl_MTH_I', 'Fcl_MTH_Fun', 'Fcl_EYE_Joy', 'Fcl_BRW_Joy', 'Fcl_EYE_Surprised', 'Fcl_BRW_Surprised', 'Fcl_MTH_Surprised'];
  const figs = {};
  for (const id in ST) { const st = ST[id], faces = [];
    st.f.scene.traverse(x => { if (x.isMesh && x.morphTargetDictionary && x.morphTargetDictionary.Fcl_EYE_Close !== undefined) faces.push(x); });
    figs[id] = { st, faces }; }
  const you = LB.you; let bodyRoot = null; const bodyBones = [], cloth = [];
  const findBody = () => { if (bodyRoot) return; you.traverse(x => { if (!bodyRoot && x.isSkinnedMesh) { let r = x; while (r.parent && r.parent.parent !== you && r.parent !== you) r = r.parent; bodyRoot = x; } });
    if (bodyRoot) { for (const b of bodyRoot.skeleton.bones) bodyBones.push(b); } };
  findBody();
  you.traverse(x => { if (x.isMesh && !x.isSkinnedMesh) cloth.push(x); });
  const props = Object.keys(LB.prop).filter(k => LB.prop[k] && LB.prop[k].obj);
  const clothProps = {};
  for (const k of props) { let m = null; LB.prop[k].obj.traverse(x => { if (x.isMesh && !m) m = x; }); if (LB.prop[k].cloth || LB.prop[k].kind === 'cloth') clothProps[k] = m; }

  // ---------------------------------------------------------------- the props and your linen, as a model
  say('writing the props');
  const mat = m => { const n = new T.MeshStandardMaterial({ name: m.name || '', color: m.color ? m.color.clone() : 0xffffff, map: m.map || null, roughness: m.roughness === undefined ? .6 : m.roughness,
      metalness: Math.min(m.metalness || 0, .6), side: m.side === T.BackSide ? T.DoubleSide : m.side, transparent: m.transparent, opacity: m.opacity });
    if (m.emissive && m.emissive.getHex()) { n.emissive = m.emissive.clone(); n.emissiveIntensity = m.emissiveIntensity; } return n; };
  const plainGeo = g => { const out = new T.BufferGeometry(); for (const k of ['position', 'normal', 'uv']) { const a = g.attributes[k]; if (!a) continue; const f = new Float32Array(a.count * a.itemSize);
        const src = a.isInterleavedBufferAttribute ? a.data.array : a.array, stride = a.isInterleavedBufferAttribute ? a.data.stride : a.itemSize, off = a.isInterleavedBufferAttribute ? a.offset : 0;
        const d = !a.normalized ? 1 : src instanceof Int8Array ? 127 : src instanceof Uint8Array ? 255 : src instanceof Int16Array ? 32767 : 65535;
        for (let i = 0; i < a.count; i++) for (let j = 0; j < a.itemSize; j++) f[i * a.itemSize + j] = src[i * stride + off + j] / d; out.setAttribute(k, new T.BufferAttribute(f, a.itemSize)); }
    if (g.index) out.setIndex(new T.BufferAttribute(new Uint32Array(g.index.array), 1)); for (const gr of g.groups) out.addGroup(gr.start, gr.count, gr.materialIndex); return out; };
  const copy = (o, top) => { if (o.isSprite || o.isPoints || o.isLine || o.isLight) return null; let n;
    if (o.isMesh) { const ms = [].concat(o.material); if (ms[0].visible === false || ms[0].isShaderMaterial) return null; n = new T.Mesh(plainGeo(o.geometry), Array.isArray(o.material) ? ms.map(mat) : mat(ms[0])); } else n = new T.Group();
    if (!top) { n.position.copy(o.position); n.quaternion.copy(o.quaternion); n.scale.copy(o.scale); }
    for (const c of o.children) { const k = copy(c); if (k) n.add(k); } return n; };
  const root = new T.Group(); root.name = 'LBTake';
  const centres = [];                            // where each prop's meshes stand in the room model, so Godot can hide the still copies
  E.scene.updateMatrixWorld(true);
  for (const k of props) { const n = copy(LB.prop[k].obj, true) || new T.Group(); n.name = 'prop_' + k; root.add(n);
    LB.prop[k].obj.traverse(x => { if (x.isMesh) { const bb = new T.Box3().setFromObject(x), c = bb.getCenter(new T.Vector3()); if (isFinite(c.x)) centres.push(arr(c.toArray())); } }); }
  cloth.forEach((m, i) => { const n = new T.Mesh(plainGeo(m.geometry), mat([].concat(m.material)[0])); n.name = 'cloth_' + i; root.add(n); });
  const buf = await new Promise((res, rej) => { try { new T.GLTFExporter().parse(root, res, { binary: true, onlyVisible: false, maxTextureSize: 1024 }); } catch (e) { rej(e); } });
  await fetch('/save/LBTake.glb', { method: 'POST', body: buf });

  // ---------------------------------------------------------------- cues
  let events = [], clock = 0;
  const log = (k, a) => events.push([r4(clock), k, a]);
  const wrap = (obj, name, fn) => { const was = obj[name]; if (typeof was !== 'function') return; obj[name] = function () { try { fn.apply(null, arguments); } catch (e) {} return was.apply(this, arguments); }; };
  const vec = v => v && v.isVector3 ? arr(v.toArray()) : null;
  let lips = [];
  wrap(E, 'note', t => log('note', [String(t).replace(/<[^>]+>/g, '')]));
  wrap(LB, 'talk', (id, secs) => log('talk', [id, secs || 3]));
  wrap(LB, 'steam', v => log('steam', [v]));
  wrap(LB, 'splash', (x, z) => log('splash', [x, z]));
  wrap(LB, 'pour', (on, src) => { log('pour', [!!on, src === 'lion' ? 'lion' : 'vessel']);
    if (src !== 'lion') { lips = lips.filter(l => l !== src); if (on && src && src.getWorldPosition) lips.push(src); if (!on) lips = []; } });
  wrap(LB, 'lather', (where, on, amt) => log('lather', [where, !!on, amt || 1]));
  for (const k in LB.snd) if (!['ready', 'voice'].includes(k)) wrap(LB.snd, k, (a) => log('snd', [k, typeof a === 'string' ? a : '']));

  // ---------------------------------------------------------------- the takes
  const takes = {};
  const sample = take => {
    const f = { you: null, figs: {}, props: [], cloth: [], eye: arr([P.x, P.y + P.eye, P.z, P.yaw, P.pitch]), lips: lips.map(l => arr(l.getWorldPosition(new T.Vector3()).toArray())) };
    for (const id in figs) { const { st, faces } = figs[id]; f.figs[id] = { x: xform(st.f.scene), show: seen(st.holder),
        q: st.bones.map(b => arr(b.quaternion.toArray())), face: FACE.map(n => { const m = faces[0]; return m ? r4(m.morphTargetInfluences[m.morphTargetDictionary[n]] || 0) : 0; }) }; }
    findBody();
    if (bodyRoot) { let s = bodyRoot; while (s.parent && s.parent.type !== 'Group') s = s.parent;
      f.you = { x: xform(bodyBones[0].parent), show: seen(bodyRoot), q: bodyBones.map(b => arr(b.quaternion.toArray())), p: arr(bodyBones[0].position.toArray()) }; }
    for (const k of props) { const o = LB.prop[k].obj, e = { x: xform(o), show: seen(o) };
      const cm = clothProps[k]; if (cm && e.show) { e.verts = arr(Array.from(cm.geometry.attributes.position.array)); e.vx = xform(cm); } f.props.push(e); }
    for (const m of cloth) f.cloth.push({ x: xform(m), show: seen(m) });
    take.frames.push(f);
  };
  const run = async (name, begin, limit) => {
    say('recording ' + name);
    const take = takes[name] = { frames: [], events: null }; events = []; clock = 0; begin();
    let calm = 0;
    for (let i = 0; i < limit * 30; i++) { E.__frame(); clock += 1 / 30; if (i % 2 === 0) sample(take);
      calm = (!sc.busy && i > 60) ? calm + 1 : 0; if (calm > 45) break;
      if (i % 90 === 0) await sleep(0); }
    take.events = events; take.seconds = r4(clock);
  };
  P.x = 1.6; P.z = 3.3; sc.quiet = false;
  await run('sit', () => B.sit(), 30);
  const steps = [];
  for (let i = 0; i < B.STEPS.length && sc.on; i++) { if (sc.step >= B.STEPS.length - 1) break; const k = 'step' + steps.length; const label = B.STEPS[sc.step + 1].label;
    await run(k, () => B.next(), 60); steps.push({ take: k, id: B.STEPS[sc.step].id, label }); }
  await run('finish', () => B.standUp(), 30);

  // bones that never move within a take are stored once
  say('packing');
  for (const name in takes) { const t = takes[name], n = t.frames.length;
    const pack = get => { const first = get(t.frames[0]); const moving = []; const still = {};
      for (let b = 0; b < first.length; b++) { let m = false; for (let i = 1; i < n && !m; i++) { const q = get(t.frames[i])[b]; for (let j = 0; j < 4; j++) if (Math.abs(q[j] - first[b][j]) > .0015) { m = true; break; } }
        if (m) moving.push(b); else still[b] = first[b]; }
      return { moving, still }; };
    t.pack = {};
    for (const id in figs) { const p = t.pack[id] = pack(f => f.figs[id].q); for (const f of t.frames) f.figs[id].q = p.moving.map(b => f.figs[id].q[b]); }
    if (t.frames[0].you) { const p = t.pack.you = pack(f => f.you.q); for (const f of t.frames) f.you.q = p.moving.map(b => f.you.q[b]); }
    // cloth shapes only when they change
    const last = {}; for (const f of t.frames) f.props.forEach((e, i) => { if (!e.verts) return; const s = e.verts.join(); if (last[i] === s) delete e.verts; else last[i] = s; });
  }
  const clothInfo = Object.keys(clothProps).map(k => { const g = clothProps[k] && clothProps[k].geometry; return { prop: props.indexOf(k), index: g && g.index ? Array.from(g.index.array) : null, color: clothProps[k] ? [].concat(clothProps[k].material)[0].color.toArray() : [1, 1, 1] }; });
  const out = { fps: 15, bones: Object.fromEntries(Object.entries(figs).map(([id, f]) => [id, f.st.bones.map(b => b.name)])), youBones: bodyBones.map(b => b.name), face: FACE, props, clothInfo, centres, steps, takes };
  const text = JSON.stringify(out);
  await fetch('/save/bath_take.json', { method: 'POST', body: text });
  say('done ' + Object.entries(takes).map(([k, t]) => k + ':' + t.frames.length).join(' ') + ' ' + (text.length / 1048576).toFixed(1) + 'MB you:' + bodyBones.length + ' cloth:' + cloth.length + ' props:' + props.join(','));
})().catch(e => { document.title = 'export: failed ' + e; window.__exportError = String(e && e.stack || e); });
