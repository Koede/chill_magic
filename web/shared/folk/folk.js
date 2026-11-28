// Extra residents for the bathhouse and elsewhere: Wynn the ghost (wynn) and Mother Hesketh (hesketh).
// Models are built by ../../bedroom/tools/build-bedfolk.mjs from free VRoid sample models (CC0). See CREDITS.md.
// Load the model scripts first (<name>-head.glb.js and <name>-body.glb.js, each adds itself to window.BEDFOLK), then:
//   const f = await window.Folk.load(THREE, 'wynn', { height: 1.72, ghost: 0.6 });   // joined head and body on one skeleton
//   scene.add(f.root); f.face('Fcl_MTH_Fun', 0.8); f.update(dt, t);                // f.bone.J_Bip_* are the standard VRoid bones
// It is deliberately separate from any room: a room places f.root and drives hands/bones itself (see the bathhouse hook).
(function () {
  const parse = (T, b64) => new Promise((ok, no) => new T.GLTFLoader().parse(Uint8Array.from(atob(b64), c => c.charCodeAt(0)).buffer, '', ok, no));

  // Joins a head file and a body file onto one skeleton, bone for bone by name (the same join the bedroom and the bathhouse use).
  async function load(T, name, o) {
    o = o || {};
    const [B, Hd] = await Promise.all([parse(T, window.BEDFOLK[name + '-body']), parse(T, window.BEDFOLK[name + '-head'])]);
    const bone = {}, faces = [], skinned = [];
    B.scene.traverse(x => { if (x.isBone) bone[x.name] = x; });
    const extra = []; Hd.scene.traverse(x => { if (x.isBone && !bone[x.name] && x.parent && bone[x.parent.name]) extra.push(x); });
    for (const x of extra) { bone[x.parent.name].add(x); x.traverse(c => { if (c.isBone) bone[c.name] = c; }); }
    Hd.scene.traverse(x => { if (x.isSkinnedMesh) skinned.push(x); });
    for (const m of skinned) { B.scene.add(m); m.bind(new T.Skeleton(m.skeleton.bones.map(b => bone[b.name] || b), m.skeleton.boneInverses), m.bindMatrix); }
    B.scene.traverse(x => { if (!x.isMesh) return; x.frustumCulled = false; x.castShadow = !x.material.transparent; x.receiveShadow = true;
      const m = x.material, n = m.name; m.metalness = 0; m.roughness = /HAIR/.test(n) ? 0.5 : /CLOTH/.test(n) ? 0.95 : 0.7;
      if (/SKIN|Mouth/.test(n)) { m.emissive = new T.Color(0x3a1a12); m.emissiveIntensity = 0.2; }
      if (x.morphTargetDictionary) faces.push(x); });
    const root = new T.Group(); root.add(B.scene);
    if (o.height) { B.scene.updateMatrixWorld(true); B.scene.scale.setScalar(o.height / new T.Box3().setFromObject(B.scene).max.y); }
    if (o.bust) for (const s of 'LR') { const b = bone['J_Sec_' + s + '_Bust1']; if (b) b.scale.setScalar(o.bust); }
    root.updateMatrixWorld(true);
    const f = { name, root, bone, faces, scene: B.scene, lift: 0, ghost: null,
      face(k, v) { for (const m of faces) { const i = m.morphTargetDictionary[k]; if (i !== undefined) m.morphTargetInfluences[i] = v; } },
      // a gentle idle: blink, sway, and (for a ghost) a slow float. Rooms that animate bones themselves can skip this.
      update(dt, t) { if (f.ghost) { root.position.y = f.lift + Math.sin(t * 1.1) * 0.035; f.ghost.setOpacity(f.ghostBase * (0.92 + 0.08 * Math.sin(t * 0.7))); } } };
    if (o.ghost) f.ghostBase = o.ghost, f.ghost = ghostify(T, f, o.ghost, o.lift === undefined ? 0.14 : o.lift);
    return f;
  }

  // Wynn's look: the whole figure translucent with a soft blue glow, floating a hand above the floor. Opacity is base (0 to 1).
  // Hair, eyes and face stay nearly solid and write depth (a see-through fringe over a see-through face turns to mush), so she still reads as a person.
  // setOpacity(a) changes the body and clothes live (the float uses this).
  function ghostify(T, f, base, lift) {
    const mats = [];
    f.scene.traverse(x => { if (!x.isMesh) return; x.castShadow = false; const m = x.material, face = /HAIR|EYE|FACE|Mouth|Brow/.test(m.name);
      m.emissive = new T.Color(0x7fb2ff); m.emissiveIntensity = face ? 0.12 : 0.32;
      if (face) { m.opacity = 0.92; if (/HAIR/.test(m.name)) x.renderOrder = 2; else if (/EYE|Brow|FACE/.test(m.name)) x.renderOrder = 1; }
      else { m.transparent = true; m.side = T.FrontSide; mats.push(m); } });      // depth stays on and back faces off, so her clothes do not show their own far side through the near one
    f.lift = lift;
    const g = { setOpacity(a) { for (const m of mats) m.opacity = a; } };
    g.setOpacity(base); return g;
  }

  window.Folk = { load, ghostify };
})();
