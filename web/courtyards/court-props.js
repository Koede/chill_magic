// Wrenhaven court props: plants, lanterns, windows, mist and other dressing shared by the two courtyards.
// Needs court-kit.js first.
(function (global) {
'use strict';
const K = global.CourtKit, T = K.T, rnd = K.rnd, rr = K.rr, clamp = K.clamp, lerp = K.lerp;
const P = {};
P.uT = { value: 0 }; P.uWind = { value: .4 };

// wind sway injected into any MeshStandardMaterial (instanced or not). Local +y is "up the frond".
P.swayify = function (mat, amp, along) {
  mat.onBeforeCompile = sh => {
    sh.uniforms.uT = P.uT; sh.uniforms.uWind = P.uWind;
    sh.vertexShader = sh.vertexShader.replace('#include <common>', '#include <common>\nuniform float uT; uniform float uWind;')
      .replace('#include <begin_vertex>', `#include <begin_vertex>
      #ifdef USE_INSTANCING
        vec3 ip = vec3(instanceMatrix[3][0],instanceMatrix[3][1],instanceMatrix[3][2]);
      #else
        vec3 ip = vec3(0.);
      #endif
      float ph = ip.x*1.7+ip.z*1.3;
      float sw = (sin(uT*1.4+ph)+.55*sin(uT*2.9+ph*2.1))*uWind*${amp.toFixed(3)}*pow(max(position.${along || 'y'},0.),1.4);
      transformed.x += sw; transformed.z += sw*.55;`);
  };
  mat.customProgramCacheKey = () => 'sway' + amp + (along || 'y');
  return mat;
};
P.tick = function (W) {
  W.onFrame((dt, t) => { P.uT.value = t; const r = W.cur ? W.cur.rain : 0;
    P.uWind.value = .28 + .55 * r + (r > .9 ? .5 + .4 * Math.sin(t * .35) : 0) + .12 * Math.sin(t * .23); });
};

// ---------------------------------------------------------------- textures
P.ivyLeafTex = function () {
  return K.canvasTex(128, 128, (g, w, h) => {
    g.clearRect(0, 0, w, h);
    const lobe = (cx, cy, r, ang) => { g.save(); g.translate(cx, cy); g.rotate(ang); g.beginPath(); g.moveTo(0, 0); g.bezierCurveTo(-r * .8, -r * .2, -r * .5, -r * 1.2, 0, -r * 1.5); g.bezierCurveTo(r * .5, -r * 1.2, r * .8, -r * .2, 0, 0); g.fill(); g.restore(); };
    g.fillStyle = '#4c7a38'; lobe(64, 100, 32, 0); lobe(64, 100, 24, -1.0); lobe(64, 100, 24, 1.0);
    g.strokeStyle = 'rgba(200,230,150,.5)'; g.lineWidth = 1.5; g.beginPath(); g.moveTo(64, 100); g.lineTo(64, 40); g.stroke();
  });
};
P.frondTex = function () {
  return K.canvasTex(256, 512, (g, w, h) => {
    g.clearRect(0, 0, w, h);
    g.strokeStyle = '#2f5a24'; g.lineWidth = 4; g.beginPath(); g.moveTo(128, 510); g.quadraticCurveTo(126, 260, 128, 16); g.stroke();
    for (let i = 0; i < 38; i++) {
      const t = i / 37, y = 500 - t * 470, len = (1 - Math.pow(t, 1.6)) * 105 + 6;
      for (const s of [-1, 1]) {
        g.fillStyle = i % 2 ? '#3f7a30' : '#4a8a36';
        g.beginPath(); g.moveTo(128, y);
        g.quadraticCurveTo(128 + s * len * .55, y - 26, 128 + s * len, y - 16 - (1 - t) * 8);
        g.quadraticCurveTo(128 + s * len * .55, y - 2, 128, y + 4); g.fill();
      }
    }
  });
};

// ---------------------------------------------------------------- ferns (instanced fronds around a base)
P.ferns = function (parent, spots, o) {
  o = o || {};
  const geo = new T.PlaneBufferGeometry(.55, 1.0, 1, 6); geo.translate(0, .5, 0);
  const pos = geo.attributes.position;
  for (let i = 0; i < pos.count; i++) { const y = pos.getY(i); pos.setZ(i, -Math.pow(y, 2) * .55); pos.setY(i, y * (1 - .15 * y)); }
  geo.computeVertexNormals();
  const mat = new T.MeshStandardMaterial({ map: P.frondTex(), alphaTest: .45, side: T.DoubleSide, roughness: .8, color: o.color || 0xffffff, envMapIntensity: .5 });
  P.swayify(mat, .22);
  const per = o.per || 9, n = spots.length * per;
  const im = new T.InstancedMesh(geo, mat, n); im.castShadow = true; im.receiveShadow = true;
  const m4 = new T.Matrix4(), q = new T.Quaternion(), e = new T.Euler(), v = new T.Vector3(), s = new T.Vector3();
  let k = 0;
  for (const sp of spots) {
    const sc = (sp.s || 1) * (o.scale || 1);
    for (let i = 0; i < per; i++) {
      const a = (i / per) * Math.PI * 2 + rr(-.3, .3), tilt = rr(.35, .95);
      e.set(0, a, 0); q.setFromEuler(e); const q2 = new T.Quaternion().setFromAxisAngle(new T.Vector3(1, 0, 0), -tilt * .0); q.multiply(q2);
      v.set(sp.x + Math.sin(a) * .06 * sc, sp.y || 0, sp.z + Math.cos(a) * .06 * sc);
      const f = rr(.7, 1.15) * sc; s.set(f, f * rr(.8, 1.2), f);
      // lean outward by tilting about local X
      const lean = new T.Quaternion().setFromAxisAngle(new T.Vector3(1, 0, 0), tilt); q.multiply(lean);
      m4.compose(v, q, s); im.setMatrixAt(k++, m4);
    }
  }
  im.count = k; im.instanceMatrix.needsUpdate = true; parent.add(im); return im;
};

// ---------------------------------------------------------------- an open arch in a wall: jambs, a rounded head, and a painted view through
// (x,z) is the wall face, ry turns the arch's front (local -z) away from the wall; view = 'tree' or 'fountain', the court beyond
function paintView(c, w, h, view) {
  const fill = (col, pts) => { c.fillStyle = col; c.beginPath(); pts.forEach(([x, y], i) => i ? c.lineTo(x * w, y * h) : c.moveTo(x * w, y * h)); c.closePath(); c.fill(); };
  const dot = (col, x, y, rx, ry) => { c.fillStyle = col; c.beginPath(); c.ellipse(x * w, y * h, rx * w, (ry || rx / 2) * h, 0, 0, 7); c.fill(); };
  const sky = c.createLinearGradient(0, 0, 0, h * .5); sky.addColorStop(0, '#9fb6c4'); sky.addColorStop(1, '#e4d9bd'); c.fillStyle = sky; c.fillRect(0, 0, w, h);
  fill('#8b8478', [[0, .4], [1, .4], [1, .7], [0, .7]]);                                            // the far wall
  for (let i = 0; i < 70; i++) { c.fillStyle = `rgba(40,34,28,${.05 + rnd() * .12})`; c.fillRect(rnd() * w, h * (.4 + rnd() * .28), w * .12, h * .022); }
  if (view === 'tree') {
    fill('#4f6b34', [[0, .68], [1, .68], [1, 1], [0, 1]]); fill('#9a9080', [[.42, .69], [.54, .69], [.82, 1], [.2, 1]]);
    fill('#4b3628', [[.52, .72], [.56, .5], [.5, .32], [.68, .36], [.72, .52], [.8, .73], [.66, .71]]);
    for (let i = 0; i < 170; i++) dot(['#a8512a', '#c9792f', '#7d3f27', '#6f7a34', '#d39a3c'][i % 5], .08 + rnd() * .92, .1 + Math.pow(rnd(), 1.4) * .3, .035 + rnd() * .05);
    for (let i = 0; i < 90; i++) dot(i % 3 ? '#3f5a2a' : '#71883f', rnd(), .69 + rnd() * .07, .03 + rnd() * .05);
  } else {
    fill('#8f8676', [[0, .68], [1, .68], [1, 1], [0, 1]]);
    for (let i = 0; i < 9; i++) { c.fillStyle = 'rgba(60,52,44,.35)'; c.fillRect(0, h * (.7 + i * i * .0042), w, 1.5); }
    fill('#5c5f66', [[0, .36], [1, .36], [1, .43], [0, .43]]);
    for (const x of [.1, .34, .72, .94]) { fill('#4a4d55', [[x - .028, .43], [x + .028, .43], [x + .034, .7], [x - .034, .7]]); dot('#3c3f47', x, .43, .05, .012); }
    dot('#44474f', .53, .73, .27, .045); dot('#6fa9a2', .53, .72, .22, .028); fill('#4a4d55', [[.5, .6], [.56, .6], [.57, .72], [.49, .72]]); dot('#4a4d55', .53, .6, .14, .016); dot('#8cc2ba', .53, .596, .11, .009);
    c.strokeStyle = '#2f4a40'; c.lineWidth = w * .016; c.beginPath(); c.moveTo(w * .53, h * .59); c.lineTo(w * .53, h * .52); c.stroke(); dot('#2f4a40', .545, .505, .06, .018);
    c.beginPath(); c.moveTo(w * .57, h * .5); c.quadraticCurveTo(w * .62, h * .47, w * .57, h * .45); c.lineTo(w * .67, h * .456); c.stroke();
  }
  const v = c.createRadialGradient(w / 2, h * .56, w * .3, w / 2, h * .56, h * .62); v.addColorStop(0, 'rgba(20,14,10,0)'); v.addColorStop(1, 'rgba(20,14,10,.72)'); c.fillStyle = v; c.fillRect(0, 0, w, h);
}
P.arch = function (W, parent, x, z, ry, stone, view) {
  const g = new T.Group(); g.position.set(x, 0, z); g.rotation.y = ry; parent.add(g);
  for (const s of [-1, 1]) { const j = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(.42, 2.4, .46), 1), stone); j.position.set(s * 1.0, 1.2, -.2); j.castShadow = j.receiveShadow = true; g.add(j);
    const cap = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(.52, .14, .54), 1), stone); cap.position.set(s * 1.0, 2.4, -.22); cap.castShadow = true; g.add(cap); }
  const head = new T.Mesh(new T.TorusBufferGeometry(1.0, .21, 10, 28, Math.PI), stone); head.position.set(0, 2.4, -.2); head.castShadow = true; g.add(head);
  const step = new T.Mesh(K.worldUV(new T.BoxBufferGeometry(1.7, .07, .5), 1), stone); step.position.set(0, .035, -.25); step.receiveShadow = true; g.add(step);
  const mat = new T.MeshBasicMaterial({ map: K.canvasTex(512, 1024, (c, w, h) => paintView(c, w, h, view)) });
  const shape = new T.Shape(); shape.moveTo(-.82, 0); shape.lineTo(.82, 0); shape.lineTo(.82, 2.4); shape.absarc(0, 2.4, .82, 0, Math.PI, false); shape.lineTo(-.82, 0);
  const geo = new T.ShapeBufferGeometry(shape, 28), p = geo.attributes.position, uv = geo.attributes.uv;
  for (let i = 0; i < p.count; i++) uv.setXY(i, p.getX(i) / 1.64 + .5, p.getY(i) / 3.22);
  const through = new T.Mesh(geo, mat); through.position.set(0, 0, -.04); through.rotation.y = Math.PI; g.add(through);
  const light = { day: .9, golden: .74, dawn: .6, night: .16, moon: .26 };
  W.onFrame(() => { mat.color.setScalar(light[W.state.time] || .6); });
  return g;
};

// ---------------------------------------------------------------- ivy over a wall face
// face: 'N','S','E','W' says which way the leaves face; (x,z) is the wall point, y0..y1 the vertical extent, len along the wall
P.ivy = function (parent, x, z, face, len, y0, y1, count) {
  const geo = new T.PlaneBufferGeometry(.22, .22); geo.translate(0, .08, 0);
  const mat = new T.MeshStandardMaterial({ map: P.ivyLeafTex(), alphaTest: .4, side: T.DoubleSide, roughness: .7, envMapIntensity: .4 });
  P.swayify(mat, .06);
  const im = new T.InstancedMesh(geo, mat, count); im.castShadow = false; im.receiveShadow = true;
  const m4 = new T.Matrix4(), q = new T.Quaternion(), e = new T.Euler(), v = new T.Vector3(), s = new T.Vector3(), col = new T.Color();
  const ang = { N: Math.PI, S: 0, E: Math.PI / 2, W: -Math.PI / 2 }[face], fx = Math.sin(ang), fz = Math.cos(ang);
  const ax = Math.abs(fx) > .5 ? 0 : 1, az = Math.abs(fz) > .5 ? 0 : 1;   // which axis runs along the wall
  for (let i = 0; i < count; i++) {
    // ivy grows in drifts: clump the leaves with a few strands that climb
    const along = (rnd() + Math.sin(rnd() * 6) * .0) * len - len / 2;
    const strand = Math.sin(along * 1.7) * .5 + .5, y = y0 + Math.pow(rnd(), 1.6 + strand) * (y1 - y0) * (.4 + .6 * strand);
    v.set(x + ax * along + fx * (.04 + rnd() * .09), y, z + az * along + fz * (.04 + rnd() * .09));
    e.set(rr(-.5, .3), ang + rr(-.5, .5), rr(-3.2, 3.2), 'ZYX'); q.setFromEuler(new T.Euler(rr(-.4, .2), ang + rr(-.6, .6), rr(-.7, .7), 'YXZ'));
    const f = rr(.8, 1.7); s.set(f, f, f); m4.compose(v, q, s); im.setMatrixAt(i, m4);
    col.setHSL(rr(.22, .3), rr(.35, .55), rr(.22, .4)); im.setColorAt(i, col);
  }
  im.instanceMatrix.needsUpdate = true; if (im.instanceColor) im.instanceColor.needsUpdate = true; parent.add(im); return im;
};

// ---------------------------------------------------------------- grass and moss tufts along joints and edges
P.tufts = function (parent, spots, o) {
  o = o || {};
  const tex = K.canvasTex(64, 128, (g, w, h) => { g.clearRect(0, 0, w, h);
    for (let i = 0; i < 9; i++) { const x = 8 + i * 6 + rr(-2, 2); g.strokeStyle = `hsl(${rr(78, 104)},${rr(40, 60)}%,${rr(30, 46)}%)`; g.lineWidth = rr(1.5, 3); g.beginPath(); g.moveTo(x, h); g.quadraticCurveTo(x + rr(-14, 14), h * .5, x + rr(-20, 20), rr(6, 50)); g.stroke(); } });
  const geo = new T.PlaneBufferGeometry(.3, .3); geo.translate(0, .15, 0);
  const mat = new T.MeshStandardMaterial({ map: tex, alphaTest: .35, side: T.DoubleSide, roughness: 1, envMapIntensity: .3 });
  P.swayify(mat, .09);
  const per = 2, im = new T.InstancedMesh(geo, mat, spots.length * per), m4 = new T.Matrix4(), q = new T.Quaternion(), s = new T.Vector3(), v = new T.Vector3();
  let k = 0;
  for (const sp of spots) for (let i = 0; i < per; i++) {
    q.setFromEuler(new T.Euler(0, rnd() * 6.28, 0)); const f = rr(.45, 1.0) * (sp.s || 1) * (o.scale || 1); s.set(f, f * rr(.6, 1.1), f);
    v.set(sp.x + rr(-.05, .05), sp.y || 0, sp.z + rr(-.05, .05)); m4.compose(v, q, s); im.setMatrixAt(k++, m4);
  }
  im.instanceMatrix.needsUpdate = true; im.receiveShadow = true; parent.add(im); return im;
};

// flat moss decals on flagstones: soft green blotches
P.mossDecal = function (parent, x, z, w, d, y, opacity) {
  const tex = K.canvasTex(256, 256, (g, ww, hh) => {
    g.clearRect(0, 0, ww, hh);
    for (let i = 0; i < 160; i++) { const r = rr(6, 26), px = rnd() * ww, py = rnd() * hh, dx = (px / ww - .5) * 2, dy = (py / hh - .5) * 2, edge = Math.min(1, Math.hypot(dx, dy));
      if (rnd() < edge * .85) continue; const gr = g.createRadialGradient(px, py, 0, px, py, r);
      gr.addColorStop(0, `hsla(${rr(78, 105)},${rr(35, 55)}%,${rr(22, 36)}%,${rr(.5, .95)})`); gr.addColorStop(1, 'hsla(90,40%,28%,0)'); g.fillStyle = gr; g.beginPath(); g.arc(px, py, r, 0, 7); g.fill(); }
  });
  const m = new T.Mesh(new T.PlaneBufferGeometry(w, d), new T.MeshStandardMaterial({ map: tex, transparent: true, opacity: opacity == null ? .9 : opacity, roughness: 1, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2, envMapIntensity: .2 }));
  m.rotation.x = -Math.PI / 2; m.position.set(x, y || .012, z); m.receiveShadow = true; parent.add(m); return m;
};

// ---------------------------------------------------------------- dark conifer ring (the forest beyond the walls)
P.firs = function (parent, cx, cz, rMin, rMax, n, o) {
  o = o || {};
  const geo = new T.ConeBufferGeometry(1, 1, 9, 1, true); geo.translate(0, .5, 0);
  const mat = new T.MeshStandardMaterial({ color: 0x14201c, roughness: 1, side: T.DoubleSide, flatShading: true, envMapIntensity: .2 });
  const tiers = 6, im = new T.InstancedMesh(geo, mat, n * tiers), m4 = new T.Matrix4(), q = new T.Quaternion(), s = new T.Vector3(), v = new T.Vector3(), col = new T.Color();
  let k = 0;
  for (let i = 0; i < n; i++) {
    const a = rnd() * 6.283, r = rr(rMin, rMax), x = cx + Math.cos(a) * r, z = cz + Math.sin(a) * r, H = rr(14, 26) * (o.h || 1), W0 = H * rr(.2, .27);
    for (let t = 0; t < tiers; t++) {
      const f = t / tiers; v.set(x, f * H * .7, z); q.setFromEuler(new T.Euler(0, rnd() * 6, 0)); s.set(W0 * (1.15 - f * .9), H * .3, W0 * (1.15 - f * .9));
      m4.compose(v, q, s); im.setMatrixAt(k, m4); col.setHSL(rr(.35, .45), rr(.2, .35), rr(.07, .13)); im.setColorAt(k++, col);
    }
  }
  im.instanceMatrix.needsUpdate = true; im.instanceColor.needsUpdate = true; parent.add(im); return im;
};

// ---------------------------------------------------------------- low-lying mist (visible in fog mode)
P.mist = function (W, parent, x0, z0, x1, z1) {
  const tex = K.canvasTex(256, 256, (g, w, h) => { g.clearRect(0, 0, w, h);
    for (let i = 0; i < 40; i++) { const px = rnd() * w, py = rnd() * h, r = rr(30, 80), gr = g.createRadialGradient(px, py, 0, px, py, r); gr.addColorStop(0, 'rgba(255,255,255,.22)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.beginPath(); g.arc(px, py, r, 0, 7); g.fill(); } });
  const grp = new T.Group(), planes = [];
  for (let i = 0; i < 14; i++) {
    const m = new T.Mesh(new T.PlaneBufferGeometry(rr(7, 12), rr(7, 12)), new T.MeshBasicMaterial({ map: tex, transparent: true, opacity: .0, depthWrite: false, fog: false, color: 0xbfc9d6 }));
    m.rotation.x = -Math.PI / 2; m.rotation.z = rnd() * 6; m.position.set(rr(x0, x1), rr(.12, .9), rr(z0, z1)); m.userData = { sp: rr(.05, .14), ph: rnd() * 6 }; grp.add(m); planes.push(m);
  }
  parent.add(grp); W.mistParticles = grp;
  W.onFrame((dt, t) => { const f = clamp(W.cur.mist, 0, 1); const night = clamp(1 - W.cur.hor[0] * 1.6, .25, 1); for (const p of planes) { p.rotation.z += dt * p.userData.sp * .2; p.position.x += Math.sin(t * .1 + p.userData.ph) * dt * .06; p.material.opacity = f * (.5 + .3 * Math.sin(t * .2 + p.userData.ph)) * .8; p.material.color.setRGB(W.cur.fogC[0] * 1.5 + .1, W.cur.fogC[1] * 1.5 + .1, W.cur.fogC[2] * 1.5 + .12); } });
  return grp;
};

// ---------------------------------------------------------------- fireflies / glow motes
P.motes = function (W, parent, x0, y0, z0, x1, y1, z1, n, color) {
  const g = new T.BufferGeometry(), pos = new Float32Array(n * 3), ph = new Float32Array(n);
  for (let i = 0; i < n; i++) { pos[i * 3] = rr(x0, x1); pos[i * 3 + 1] = rr(y0, y1); pos[i * 3 + 2] = rr(z0, z1); ph[i] = rnd() * 6.28; }
  g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('aPh', new T.BufferAttribute(ph, 1));
  const m = new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: T.AdditiveBlending, uniforms: { uT: { value: 0 }, uAmt: { value: 0 }, uCol: { value: new T.Color(color || 0xfff2a8) }, uScale: { value: 400 } },
    vertexShader: `attribute float aPh; uniform float uT, uScale; varying float vA; void main(){ vec3 p = position + vec3(sin(uT*.4+aPh*3.),sin(uT*.6+aPh)*.4,cos(uT*.35+aPh*2.))*.7; vec4 mv = modelViewMatrix*vec4(p,1.); gl_Position = projectionMatrix*mv; gl_PointSize = uScale*.03/(-mv.z); vA = .5+.5*sin(uT*1.3+aPh*5.); }`,
    fragmentShader: `uniform vec3 uCol; uniform float uAmt; varying float vA; void main(){ float d = length(gl_PointCoord-.5)*2.; float a = smoothstep(1.,0.,d); gl_FragColor = vec4(uCol*a*vA*uAmt, a*vA*uAmt); }` });
  const pts = new T.Points(g, m); pts.frustumCulled = false; parent.add(pts);
  W.onFrame((dt, t) => { m.uniforms.uT.value = t; m.uniforms.uAmt.value = clamp((W.cur.lamp - .35) * 1.6, 0, 1) * (1 - W.cur.rain * .85); m.uniforms.uScale.value = innerHeight * 1.1; pts.visible = m.uniforms.uAmt.value > .02; });
  return pts;
};

// ---------------------------------------------------------------- lantern: emissive glass + warm light that follows the hour
P.lantern = function (W, parent, x, y, z, o) {
  o = o || {};
  const g = new T.Group(); g.position.set(x, y, z);
  const iron = K.std(0x1d1b19, { roughness: .5, metalness: .8 });
  const glassMat = new T.MeshStandardMaterial({ color: 0x2a1c0e, emissive: new T.Color(0xffb35a), emissiveIntensity: 0, roughness: .3, transparent: true, opacity: .92 });
  const body = new T.Mesh(new T.CylinderBufferGeometry(.075, .06, .22, 6), glassMat); g.add(body);
  const cap = new T.Mesh(new T.ConeBufferGeometry(.11, .1, 6), iron); cap.position.y = .16; g.add(cap);
  const base = new T.Mesh(new T.CylinderBufferGeometry(.07, .05, .03, 6), iron); base.position.y = -.125; g.add(base);
  for (let i = 0; i < 6; i++) { const a = i / 6 * 6.283; const bar = new T.Mesh(new T.BoxBufferGeometry(.008, .22, .008), iron); bar.position.set(Math.cos(a) * .072, 0, Math.sin(a) * .072); g.add(bar); }
  const ring = new T.Mesh(new T.TorusBufferGeometry(.03, .006, 6, 12), iron); ring.position.y = .23; g.add(ring);
  if (o.chain) { const ch = new T.Mesh(new T.CylinderBufferGeometry(.006, .006, o.chain, 4), iron); ch.position.y = .23 + o.chain / 2; g.add(ch); }
  let light = null;
  if (o.light !== false) { light = new T.PointLight(0xffb060, 0, 9, 2); light.position.set(0, 0, 0); light.castShadow = !!o.shadow; if (o.shadow) { light.shadow.mapSize.set(512, 512); light.shadow.bias = -.002; } g.add(light); }
  parent.add(g);
  const ph = rnd() * 6;
  W.onFrame((dt, t) => { const L = W.cur.lamp; const fl = 1 + .06 * Math.sin(t * 7 + ph) + .04 * Math.sin(t * 13.3 + ph * 2);
    glassMat.emissiveIntensity = L * 3.2 * fl; glassMat.color.setRGB(.17 + L * .5, .11 + L * .32, .05 + L * .1); if (light) { light.intensity = L * (o.power || 55) * fl; light.visible = L > .03; } });
  return g;
};

// ---------------------------------------------------------------- a tall leaded window set into a wall (face: where it looks)
P.window = function (W, parent, x, y, z, face, w, h, o) {
  o = o || {};
  const g = new T.Group(); g.position.set(x, y, z); g.rotation.y = { N: Math.PI, S: 0, E: Math.PI / 2, W: -Math.PI / 2 }[face];
  const stone = o.stone || K.std(0x77726a, { roughness: .95 });
  const frame = K.std(0x2e2118, { roughness: .8 });
  const on = o.on != null ? o.on : (rnd() < .65);
  const paneMat = new T.MeshStandardMaterial({ color: 0x151c26, emissive: new T.Color(on ? 0xff9a40 : 0x0), emissiveIntensity: 0, roughness: .8, metalness: 0, envMapIntensity: .2 });
  const pane = new T.Mesh(new T.PlaneBufferGeometry(w, h), paneMat); pane.position.z = .05; g.add(pane);
  // mullions and lead lines
  const cols = o.cols || 3, rows = o.rows || Math.max(3, Math.round(h / .38));
  for (let i = 1; i < cols; i++) { const b = new T.Mesh(new T.BoxBufferGeometry(.03, h, .05), frame); b.position.set(-w / 2 + w * i / cols, 0, .07); g.add(b); }
  for (let j = 1; j < rows; j++) { const b = new T.Mesh(new T.BoxBufferGeometry(w, .016, .04), frame); b.position.set(0, -h / 2 + h * j / rows, .07); g.add(b); }
  const t = .12;
  for (const [bx, by, bw, bh] of [[0, h / 2 + t / 2, w + t * 2, t], [0, -h / 2 - t / 2, w + t * 2 + .1, t * 1.2], [-w / 2 - t / 2, 0, t, h], [w / 2 + t / 2, 0, t, h]]) {
    const b = new T.Mesh(new T.BoxBufferGeometry(bw, bh, .22), stone); b.position.set(bx, by, .08); b.castShadow = true; b.receiveShadow = true; g.add(b); }
  parent.add(g);
  W.onFrame((dt, tt) => { paneMat.emissiveIntensity = on ? (.04 + W.cur.lamp * 1.0) : 0; });
  return g;
};

// ---------------------------------------------------------------- treeline: layered spruce silhouettes on a ring, fading into the fog
P.treeline = function (parent, cx, cz, radius, height, color, seedShift) {
  const tex = K.canvasTex(2048, 256, (g, w, h) => {
    g.clearRect(0, 0, w, h); g.fillStyle = '#fff';
    const n = 70; for (let i = 0; i < n; i++) { const x = (i + rnd() * .8) / n * w, th = rr(.45, 1) * h * .95, tw = th * rr(.2, .3), tiers = 9;
      for (let t = 0; t < tiers; t++) { const f = t / tiers, y = h - th * f * .9, ww = tw * (1 - f * .9) * (1 + (t % 2 ? .12 : 0)); g.beginPath(); g.moveTo(x - ww, y); g.lineTo(x, y - th * .26 * (1 - f * .3)); g.lineTo(x + ww, y); g.closePath(); g.fill(); }
      g.fillRect(x - 2, h - 8, 4, 8); }
    g.fillRect(0, h - 14, w, 14);
  }, { repeat: [3, 1] });
  tex.wrapS = T.RepeatWrapping; tex.encoding = T.LinearEncoding;
  const m = new T.Mesh(new T.CylinderBufferGeometry(radius, radius, height, 64, 1, true), new T.MeshBasicMaterial({ color, alphaMap: tex, transparent: true, alphaTest: .35, side: T.BackSide, fog: true, depthWrite: false }));
  m.position.set(cx, height / 2 - 1.5, cz); m.rotation.y = seedShift || 0; m.renderOrder = -5; parent.add(m); return m;
};

K.props = P;
})(window);
