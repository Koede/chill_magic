// Extra residents for the bathhouse and elsewhere: Wynn the ghost (wynn) and Mother Hesketh (hesketh).
// Models are built by ../../bedroom/tools/build-bedfolk.mjs from free VRoid sample models (CC0). See CREDITS.md.
// Load the model scripts first (<name>-head.glb.js and <name>-body.glb.js, each adds itself to window.BEDFOLK), then:
//   const f = await window.Folk.load(THREE, 'wynn', { height: 1.72, ghost: 0.6 });   // joined head and body on one skeleton (the ghost Wynn also gets her cloud of bubbles; bubbles: false turns it off; towel: true drops her pearl dress, makes her top plain cream towelling and gives her cloud clear rainbow-rimmed bubbles)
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
      if (/Bubble/.test(n)) { m.roughness = 0.12; m.metalness = 0.25; m.emissive = m.color.clone().multiplyScalar(0.25); }      // Wynn's pearl bubbles: glossy
      if (o.towel) { if (/Bubble/.test(n)) m.visible = false; else if (/Tops/.test(n)) { m.color.set(0xf1e8d6); m.roughness = 1; m.map = null; m.emissive = new T.Color(0x000000); m.needsUpdate = true; } }      // towel: no pearl bubbles, and her white top reads as plain cream terry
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
    if (o.bubbles === undefined ? name === 'wynn' && o.ghost : o.bubbles) f.bubbles = bubbles(T, f, o.height || 1.6, o.bubbles > 1 ? o.bubbles : 420, o.towel);
    return f;
  }

  // Clear soap-bubble skin: nearly see-through in the middle, a rainbow fringe at the rim (a thin-film fresnel), the hue shifting with each bubble's height and the time. One cheap shader, still one instanced draw.
  function iridMat(T) {
    return new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: T.AdditiveBlending, uniforms: { uT: { value: 0 } },
      vertexShader: 'varying vec3 vN; varying vec3 vV; varying float vP; void main(){ mat4 im = instanceMatrix; vec4 mv = modelViewMatrix * im * vec4(position,1.); vN = normalize(mat3(modelViewMatrix) * mat3(im) * normal); vV = normalize(-mv.xyz); vP = im[3].y * 3.0 + im[3].x * 5.0; gl_Position = projectionMatrix * mv; }',
      fragmentShader: 'uniform float uT; varying vec3 vN; varying vec3 vV; varying float vP; void main(){ float f = 1.0 - abs(dot(normalize(vN), normalize(vV))); float rim = pow(f, 2.2); vec3 rb = 0.5 + 0.5 * cos(6.2832 * (f * 1.3 + vP * 0.35 + uT * 0.08 + vec3(0., 0.33, 0.67))); float spec = pow(max(dot(normalize(vN), normalize(vec3(-0.4, 0.7, 0.6))), 0.), 40.); gl_FragColor = vec4(rb * rim * 1.1 + vec3(spec * 0.8) + rb * 0.03, 1.); }' });
  }

  // A thick cloud of soap bubbles that drifts up and around a figure, from the knees to the shoulders (Wynn's). It is only an effect: she is fully dressed
  // under it, in her blouse and shorts. The cloud moves by itself each time it is drawn, so a room does not have to call anything.
  function bubbles(T, f, h, n, irid) {
    const mat = irid ? iridMat(T) : new T.MeshStandardMaterial({ color: 0xdff6ff, emissive: 0x38c8e8, emissiveIntensity: 0.35, roughness: 0.15, metalness: 0, transparent: true, opacity: 0.7, depthWrite: false });
    const mesh = new T.InstancedMesh(new T.SphereGeometry(1, 12, 9), mat, n), m4 = new T.Matrix4(), q = new T.Quaternion(), v = new T.Vector3(), sc = new T.Vector3();
    let seed = 11; const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647, lo = 0.36 * h, hi = 0.84 * h;
    const bs = Array.from({ length: n }, () => ({ a: rnd() * 6.283, d: (0.11 + 0.15 * rnd() * rnd()) * h / 1.6, y: rnd(), r: (0.02 + 0.036 * rnd() * rnd()) * h / 1.6, sp: 0.02 + 0.05 * rnd(), tw: (rnd() - 0.5) * 0.5, ph: rnd() * 6.283 }));
    mesh.frustumCulled = false; mesh.renderOrder = 3; mesh.castShadow = mesh.receiveShadow = false;
    const place = t => { for (let i = 0; i < n; i++) { const b = bs[i], y = (b.y + t * b.sp) % 1, a = b.a + t * b.tw, d = b.d * (1 + 0.12 * Math.sin(t * 0.9 + b.ph)), grow = Math.min(1, y * 8, (1 - y) * 8);
        v.set(Math.sin(a) * d, lo + (hi - lo) * y, Math.cos(a) * d * 0.8); sc.setScalar(b.r * grow + 1e-5); mesh.setMatrixAt(i, m4.compose(v, q, sc)); } mesh.instanceMatrix.needsUpdate = true; };
    let last = -1; place(0);
    mesh.onBeforeRender = () => { const t = performance.now() / 1000; if (t - last > 0.03) { last = t; place(t); } if (mat.uniforms) mat.uniforms.uT.value = t % 1000; };
    f.root.add(mesh); return mesh;
  }

  // Wynn's look: the whole figure, head included, translucent and tinted cyan with a soft glow, floating a hand above the floor. Opacity is base (0 to 1).
  // She is drawn as one shell: every solid part (skin, hair, clothes) first writes depth only, then is drawn in colour where it is the nearest surface.
  // So you see through her to the room, never through her blouse to her body or through one sleeve to the other, and overlapping parts leave no
  // lighter patches. Brows, lashes and eyes are see-through cut-outs, so they skip the depth step and are drawn on top of the face.
  // The face is a little more solid than the rest so she still reads as a person. setOpacity(a) changes it live (the float uses this).
  function ghostify(T, f, base, lift) {
    const mats = [], tint = new T.Color(0xa6dcff), solid = [];
    f.scene.traverse(x => { if (!x.isMesh) return; x.castShadow = false; const m = x.material, n = m.name, hair = /HAIR/.test(n), cut = /_FACE$|_EYE$/.test(n), face = cut || /Face_00/.test(n), cloth = /CLOTH/.test(n);
      m.transparent = true; m.depthWrite = false; m.color.multiply(tint); m.emissive = new T.Color(0x2cc4e6); m.emissiveIntensity = face ? 0.3 : 0.5;
      if (!hair && !face) m.side = T.FrontSide;
      x.renderOrder = cut ? 2 : 1; mats.push([m, face ? 0.22 : hair ? 0.1 : /Bubble/.test(n) ? -0.3 : cloth ? 0.2 : 0]); if (!cut) solid.push(x); });
    for (const x of solid) { const d = x.clone(false), m = d.material = x.material.clone();
      m.colorWrite = false; m.transparent = false; m.depthWrite = true; m.polygonOffset = true; m.polygonOffsetFactor = 1; m.polygonOffsetUnits = 1;
      if (x.morphTargetInfluences) { d.morphTargetInfluences = x.morphTargetInfluences; d.morphTargetDictionary = x.morphTargetDictionary; }      // the same face, blink for blink
      d.renderOrder = -1; d.castShadow = d.receiveShadow = false; d.frustumCulled = false; x.parent.add(d); }
    f.lift = lift;
    const g = { setOpacity(a) { for (const [m, more] of mats) m.opacity = Math.min(1, a + more); } };
    g.setOpacity(base); return g;
  }

  window.Folk = { load, ghostify };
})();
