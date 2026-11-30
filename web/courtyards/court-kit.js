// Wrenhaven court kit: everything the two outdoor courtyards share.
// A classic script (no modules) so the pages open straight from a folder or a static server.
//
//   const world = CourtKit.create({ id: 'fountain', title: 'The Fountain Court', ... });
//   world.scene / world.camera / world.addCollider... / world.addInteract(...) / world.onFrame(fn)
//
// Provides: renderer, sky dome (sun, moon, stars, drifting clouds), time of day, rain levels, fog, lightning,
// wet-surface response, rain streaks, puddles/water shader, PBR texture loading with fallbacks,
// walking + touch controls with collision, "E" interactions, journal, notes, sound (shared Ambience module).
(function (global) {
'use strict';
const T = global.THREE;
const K = {};
K.T = T;

// ---------------------------------------------------------------- small helpers
let seed = 20261128;
const rnd = () => { seed |= 0; seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed);
  t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const lerp = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
const $ = id => document.getElementById(id);
K.rnd = rnd; K.rr = rr; K.clamp = clamp; K.lerp = lerp; K.smooth = smooth;
K.reseed = s => { seed = s; };
K.query = new URLSearchParams(location.search);

// base for repository assets, relative to the page (web/<court>/index.html -> repo root)
K.ASSETS = K.query.get('assets') || global.COURT_ASSETS || '../../assets/';

function canvasTex(w, h, draw, opts) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  draw(c.getContext('2d'), w, h);
  const t = new T.CanvasTexture(c); t.encoding = T.sRGBEncoding; t.anisotropy = 4;
  if (opts && opts.repeat) { t.wrapS = t.wrapT = T.RepeatWrapping; t.repeat.set(opts.repeat[0], opts.repeat[1]); }
  if (opts && opts.linear) t.encoding = T.LinearEncoding;
  return t;
}
K.canvasTex = canvasTex;

// height canvas -> normal map canvas texture (Sobel)
function normalFromHeight(canvas, strength) {
  const w = canvas.width, h = canvas.height, src = canvas.getContext('2d').getImageData(0, 0, w, h).data;
  const out = document.createElement('canvas'); out.width = w; out.height = h;
  const g = out.getContext('2d'), img = g.createImageData(w, h), d = img.data;
  const H = (x, y) => src[(((y + h) % h) * w + ((x + w) % w)) * 4] / 255;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const dx = (H(x + 1, y - 1) + 2 * H(x + 1, y) + H(x + 1, y + 1)) - (H(x - 1, y - 1) + 2 * H(x - 1, y) + H(x - 1, y + 1));
    const dy = (H(x - 1, y + 1) + 2 * H(x, y + 1) + H(x + 1, y + 1)) - (H(x - 1, y - 1) + 2 * H(x, y - 1) + H(x + 1, y - 1));
    let nx = -dx * strength, ny = dy * strength, nz = 1; const l = Math.hypot(nx, ny, nz);
    const i = (y * w + x) * 4; d[i] = (nx / l * .5 + .5) * 255; d[i + 1] = (ny / l * .5 + .5) * 255; d[i + 2] = (nz / l * .5 + .5) * 255; d[i + 3] = 255;
  }
  g.putImageData(img, 0, 0);
  const t = new T.CanvasTexture(out); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = 4;
  return t;
}
K.normalFromHeight = normalFromHeight;

// world-space UVs, so one material (repeat 1) tiles correctly on any size of box, lathe or extrusion
K.worldUV = function (geo, tile) {
  tile = tile || 1;
  const pos = geo.attributes.position, nor = geo.attributes.normal, uv = new Float32Array(pos.count * 2);
  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i), y = pos.getY(i), z = pos.getZ(i), ax = Math.abs(nor.getX(i)), ay = Math.abs(nor.getY(i)), az = Math.abs(nor.getZ(i));
    let u, v;
    if (ay >= ax && ay >= az) { u = x; v = z; } else if (ax >= az) { u = z; v = y; } else { u = x; v = y; }
    uv[i * 2] = u / tile; uv[i * 2 + 1] = v / tile;
  }
  geo.setAttribute('uv', new T.BufferAttribute(uv, 2));
  return geo;
};

// ---------------------------------------------------------------- materials: PBR with procedural fallback
const texLoader = new T.TextureLoader();
function desaturate(tex, amount) {
  const im = tex.image, c = document.createElement('canvas'); c.width = im.width; c.height = im.height;
  const g = c.getContext('2d'); g.drawImage(im, 0, 0); const d = g.getImageData(0, 0, c.width, c.height), a = d.data;
  for (let i = 0; i < a.length; i += 4) { const l = a[i] * .3 + a[i + 1] * .59 + a[i + 2] * .11; a[i] += (l - a[i]) * amount; a[i + 1] += (l - a[i + 1]) * amount; a[i + 2] += (l - a[i + 2]) * amount; }
  g.putImageData(d, 0, 0); const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = tex.anisotropy; t.encoding = T.sRGBEncoding; return t;
}
const wetMats = [];                     // materials that darken and gloss up in rain
K.wetMats = wetMats;
K.maxAniso = 8;
K.pbr = function (name, o) {
  o = o || {};
  const m = new T.MeshStandardMaterial({ color: o.color != null ? o.color : 0xffffff, roughness: o.rough != null ? o.rough : 1, metalness: o.metal || 0,
    envMapIntensity: o.env != null ? o.env : 0.8, side: o.side || T.FrontSide });
  if (o.fallback) { m.map = o.fallback; }
  else m.color.multiplyScalar(0.55);       // mid-grey stand-in until the photo maps arrive
  const base = K.ASSETS + 'textures/' + name + '/';
  const load = (file, slot, srgb) => texLoader.load(base + file, t0 => { let t = t0;
    t.wrapS = t.wrapT = T.RepeatWrapping; t.anisotropy = K.maxAniso; if (srgb) t.encoding = T.sRGBEncoding;
    if (o.repeat) t.repeat.set(o.repeat[0], o.repeat[1]);
    if (slot === 'map' && o.desat) t = desaturate(t, o.desat);
    m[slot] = t; if (slot === 'map' && !o.fallback) m.color.set(o.color != null ? o.color : 0xffffff); m.needsUpdate = true;
  }, undefined, () => {});
  load('albedo.jpg', 'map', true); load('normal.jpg', 'normalMap'); load('rough.jpg', 'roughnessMap');
  m.normalScale = new T.Vector2(o.normal != null ? o.normal : 1, o.normal != null ? o.normal : 1);
  if (o.wet !== false) { m.userData.baseRough = m.roughness; m.userData.baseColor = m.color.clone(); wetMats.push(m); }
  return m;
};
K.std = function (color, o) {
  o = Object.assign({}, o); const wet = o.wet; delete o.wet;
  const m = new T.MeshStandardMaterial(Object.assign({ color, roughness: 0.85, metalness: 0, envMapIntensity: 0.7 }, o));
  if (wet) { m.userData.baseRough = m.roughness; m.userData.baseColor = m.color.clone(); wetMats.push(m); }
  return m;
};

// ---------------------------------------------------------------- GLSL shared by sky and water
const GLSL_COMMON = `
float h21(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float vn(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
  return mix(mix(h21(i),h21(i+vec2(1.,0.)),f.x),mix(h21(i+vec2(0.,1.)),h21(i+vec2(1.,1.)),f.x),f.y); }
float fbm(vec2 p){ float a=.5,s=0.; for(int i=0;i<5;i++){ s+=a*vn(p); p=p*2.03+17.1; a*=.5; } return s; }
`;
const GLSL_SKY = `
uniform vec3 uTop, uHor, uGnd, uSunDir, uSunCol, uMoonDir, uCloudLit, uCloudDark;
uniform float uStars, uCloud, uTime, uMoon, uFlash, uMist;
vec3 skyColor(vec3 d){
  float h = d.y;
  vec3 col = mix(uHor, uTop, pow(clamp(h,0.,1.), .45));
  col = mix(col, uGnd, smoothstep(0., -.35, h));
  float s = max(dot(d,uSunDir),0.);
  col += uSunCol*(pow(s,900.)*6. + pow(s,16.)*.30 + pow(s,3.)*.10);
  float m = dot(d,uMoonDir);
  col += vec3(.80,.88,1.)*uMoon*(smoothstep(.99935,.99965,m)*1.6 + pow(max(m,0.),50.)*.10 + pow(max(m,0.),6.)*.02);
  if (h > 0.) {
    vec2 sp = vec2(atan(d.x,d.z), asin(clamp(d.y,-1.,1.)))*vec2(150.,150.);
    vec2 cell = floor(sp); float r = h21(cell);
    vec2 f = fract(sp)-.5; float star = step(.985,r)*smoothstep(.22,.0,length(f))*(.5+.5*h21(cell+7.));
    col += vec3(.9,.93,1.)*star*uStars*(1.-uCloud*.8)*smoothstep(.02,.2,h);
    vec2 uv = d.xz/(h+.14)*.9 + vec2(uTime*.010, uTime*.004);
    float n = fbm(uv*1.25), n2 = fbm(uv*2.1+9.3+uTime*.01);
    float c = smoothstep(.64-.38*uCloud, .94-.34*uCloud, n);
    float shade = clamp(n2*1.35 + uCloud*.35 - .15, 0., 1.);
    vec3 cc = mix(uCloudLit, uCloudDark, shade);
    cc += uSunCol*pow(s,5.)*.6*(1.-shade);
    col = mix(col, cc, c*smoothstep(.0,.14,h)*(1.-uMist*.3));
    col += vec3(.65,.72,1.)*uFlash*(.35+c*1.4);
  }
  col = mix(col, uHor*.95+vec3(.04), uMist*smoothstep(.55,.0,h)*.85);
  return col;
}
`;
const skyUniforms = () => ({
  uTop: { value: new T.Vector3() }, uHor: { value: new T.Vector3() }, uGnd: { value: new T.Vector3() },
  uSunDir: { value: new T.Vector3(0, 1, 0) }, uSunCol: { value: new T.Vector3() }, uMoonDir: { value: new T.Vector3(0, -1, 0) },
  uCloudLit: { value: new T.Vector3() }, uCloudDark: { value: new T.Vector3() },
  uStars: { value: 0 }, uCloud: { value: .4 }, uTime: { value: 0 }, uMoon: { value: 0 }, uFlash: { value: 0 }, uMist: { value: 0 }
});
K.skyUniforms = skyUniforms();   // one set shared by the dome, the water shader and the environment probe

// ---------------------------------------------------------------- time of day and weather
const P = (o) => o;
K.TIMES = {
  dawn:   P({ top: [.20,.30,.52], hor: [1.0,.60,.48], gnd: [.12,.10,.12], sunEl: 20,  sunAz: 98,  sunCol: [1.0,.60,.38], sunI: 6, moonEl: -20, moonAz: 250, moonCol: [.5,.6,.9], moonI: 0, moonVis: 0,
              hemiS: [.62,.68,.86], hemiG: [.30,.24,.22], hemiI: .95, fogC: [.78,.66,.62], fogD: .012, stars: .08, cloud: .5, lamp: .55, exp: 1.15 }),
  day:    P({ top: [.16,.40,.80], hor: [.66,.80,.95], gnd: [.20,.22,.20], sunEl: 60, sunAz: 168, sunCol: [1.0,.95,.84], sunI: 8, moonEl: -20, moonAz: 250, moonCol: [.5,.6,.9], moonI: 0, moonVis: 0,
              hemiS: [.62,.76,1.0], hemiG: [.36,.32,.26], hemiI: 1.9, fogC: [.70,.80,.90], fogD: .005, stars: 0, cloud: .45, lamp: 0, exp: 1.0 }),
  golden: P({ top: [.22,.34,.66], hor: [1.0,.66,.34], gnd: [.20,.14,.10], sunEl: 34, sunAz: 232, sunCol: [1.0,.60,.26], sunI: 11, moonEl: -20, moonAz: 100, moonCol: [.5,.6,.9], moonI: 0, moonVis: 0,
              hemiS: [.74,.62,.58], hemiG: [.36,.26,.18], hemiI: 1.15, fogC: [.92,.68,.44], fogD: .010, stars: 0, cloud: .55, lamp: .3, exp: 1.05 }),
  night:  P({ top: [.012,.025,.07], hor: [.05,.08,.17], gnd: [.01,.01,.02], sunEl: -30, sunAz: 250, sunCol: [0,0,0], sunI: 0, moonEl: 34, moonAz: 215, moonCol: [.50,.62,1.0], moonI: .42, moonVis: .18,
              hemiS: [.20,.26,.46], hemiG: [.07,.07,.09], hemiI: .42, fogC: [.04,.06,.11], fogD: .016, stars: 1, cloud: .35, lamp: 1, exp: 1.0 }),
  moon:   P({ top: [.02,.05,.14], hor: [.10,.16,.30], gnd: [.02,.02,.04], sunEl: -30, sunAz: 250, sunCol: [0,0,0], sunI: 0, moonEl: 56, moonAz: 205, moonCol: [.62,.74,1.0], moonI: 1.15, moonVis: 1,
              hemiS: [.30,.38,.62], hemiG: [.10,.10,.14], hemiI: .72, fogC: [.07,.10,.18], fogD: .012, stars: .85, cloud: .22, lamp: 1, exp: 1.0 })
};
K.RAIN = { off: 0, drizzle: .34, steady: .7, storm: 1, fog: 0 };
const GREY = [.40, .42, .46];
const mix3 = (a, b, t) => [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];
function dirFrom(el, az) { const e = el * Math.PI / 180, a = az * Math.PI / 180; return [Math.cos(e) * Math.sin(a), Math.sin(e), -Math.cos(e) * Math.cos(a)]; }
K.targetFor = function (time, rainName) {
  const p = K.TIMES[time], r = K.RAIN[rainName] || 0, mist = rainName === 'fog' ? 1 : 0, o = {};
  const lum = c => (c[0] + c[1] + c[2]) / 3;
  const dull = (c, t) => mix3(c, [GREY[0] * lum(c) * 1.6 + .02, GREY[1] * lum(c) * 1.6 + .02, GREY[2] * lum(c) * 1.6 + .03], t);
  const w = Math.max(r * .8, mist * .55);
  o.top = dull(p.top, w); o.hor = dull(p.hor, w * .85); o.gnd = p.gnd;
  o.sunEl = p.sunEl; o.sunAz = p.sunAz; o.sunCol = p.sunCol; o.sunI = p.sunI * (1 - .82 * r) * (1 - .75 * mist);
  o.moonEl = p.moonEl; o.moonAz = p.moonAz; o.moonCol = p.moonCol; o.moonI = p.moonI * (1 - .55 * r); o.moonVis = p.moonVis * (1 - .85 * r - .8 * mist);
  o.hemiS = dull(p.hemiS, w * .6); o.hemiG = p.hemiG; o.hemiI = p.hemiI * (1 - .3 * r) * (1 + .1 * mist);
  o.fogC = dull(p.fogC, w * .5); o.fogD = p.fogD * (1 + 1.4 * r + 7 * mist);
  o.stars = p.stars * (1 - r) * (1 - mist); o.cloud = clamp(p.cloud + r * .9, 0, 1); o.lamp = clamp(p.lamp + r * .22 + mist * .15, 0, 1); o.exp = p.exp * (1 - .2 * r);
  o.wet = r; o.mist = mist; o.rain = r; o.flashRate = r > .9 ? 1 : 0;
  return o;
};
function blendInto(cur, tgt, k) {
  for (const key in tgt) {
    const t = tgt[key], c = cur[key];
    if (Array.isArray(t)) { if (!c) cur[key] = t.slice(); else for (let i = 0; i < t.length; i++) c[i] += (t[i] - c[i]) * k; }
    else if (typeof t === 'number') cur[key] = c === undefined ? t : c + (t - c) * k;
  }
}

// ---------------------------------------------------------------- water / puddle shader
K.makeWaterMaterial = function (o) {
  o = o || {};
  const uniforms = T.UniformsUtils.merge([T.UniformsLib.fog, {
    uTimeW: { value: 0 }, uDeep: { value: new T.Color(o.deep || 0x1b3a3a) }, uGlow: { value: 0 }, uGlowCol: { value: new T.Color(o.glowCol || 0x5fe0d2) },
    uRainR: { value: 0 }, uAlpha: { value: o.alpha != null ? o.alpha : .88 }, uFlow: { value: o.flow != null ? o.flow : 0.05 }, uRipple: { value: o.ripple != null ? o.ripple : 1 },
    uSrc: { value: [new T.Vector3(0, 0, 0), new T.Vector3(0, 0, 0), new T.Vector3(0, 0, 0), new T.Vector3(0, 0, 0)] }, uSrcN: { value: 0 },
    uScale: { value: o.scale || 1 }, uEdge: { value: o.edge ? 1 : 0 }
  }]);
  Object.assign(uniforms, K.skyUniforms);
  const m = new T.ShaderMaterial({ uniforms, transparent: true, fog: true, depthWrite: !!o.depthWrite,
    vertexShader: `
      varying vec3 vW; varying vec2 vUv;
      #include <fog_pars_vertex>
      void main(){ vUv = uv; vec4 wp = modelMatrix*vec4(position,1.); vW = wp.xyz; vec4 mvPosition = viewMatrix*wp; gl_Position = projectionMatrix*mvPosition;
        #include <fog_vertex>
      }`,
    fragmentShader: `
      varying vec3 vW; varying vec2 vUv; uniform float uTimeW, uGlow, uRainR, uAlpha, uFlow, uRipple, uScale, uEdge; uniform vec3 uDeep, uGlowCol; uniform vec3 uSrc[4]; uniform float uSrcN;
      ${GLSL_COMMON}
      ${GLSL_SKY}
      #include <fog_pars_fragment>
      vec2 ringGrad(vec2 p, vec2 c, float t, float amp){ vec2 d = p-c; float r = length(d)+1e-4; float rad = t; float w = .045; float x = (r-rad)/w;
        float h = exp(-x*x)*sin(x*3.)*amp*(1.-smoothstep(0.,.9,rad)); return d/r*h; }
      void main(){
        vec2 p = vW.xz*uScale;
        vec2 g = vec2(0.);
        float t = uTimeW;
        g += (vec2(vn(p*5.+vec2(t*uFlow*8.,0.)), vn(p*5.+7.7+vec2(0.,-t*uFlow*8.)))-.5)*.10;
        g += (vec2(vn(p*13.-t*.25), vn(p*13.+3.3+t*.2))-.5)*.05;
        // rain rings
        if (uRainR > .01) {
          for (int k=0;k<2;k++) {
            float sc = 2.4 + float(k)*1.3; vec2 q = p*sc; vec2 id = floor(q); vec2 f = fract(q);
            float rs = h21(id+float(k)*13.1); float ph = fract(t*(.55+.3*rs)+rs*7.);
            vec2 c = vec2(h21(id+3.3), h21(id+8.1))*.7+.15;
            float on = step(rs, uRainR*.9);
            g += ringGrad(f, c, ph*.5, .55)*on*uRipple;
          }
        }
        for (int i=0;i<4;i++) { if (float(i) < uSrcN) {
          vec2 c = uSrc[i].xy; float amp = uSrc[i].z;
          float ph = fract(t*.55 + float(i)*.27);
          g += ringGrad(p, c*uScale, ph*.9, amp*.7)*uRipple;
          g += ringGrad(p, c*uScale, fract(ph+.5)*.9, amp*.7)*uRipple;
        } }
        vec3 n = normalize(vec3(-g.x, 1., -g.y));
        vec3 V = normalize(cameraPosition - vW);
        vec3 R = reflect(-V, n); R.y = abs(R.y);
        float fres = .03 + .97*pow(1.-clamp(dot(V,n),0.,1.), 5.);
        vec3 col = mix(uDeep, skyColor(R), clamp(fres*1.15,0.,1.));
        col += uGlowCol*uGlow*(.35+.65*(1.-fres))*(.8+.4*vn(p*3.+t*.2));
        float a = mix(uAlpha, 1., fres*.6);
        if (uEdge > .5) a *= smoothstep(1., .55, length(vUv-.5)*2.);
        gl_FragColor = vec4(col, a);
        #include <tonemapping_fragment>
        #include <encodings_fragment>
        #include <fog_fragment>
      }`
  });
  m.userData.isWater = true;
  return m;
};

// ---------------------------------------------------------------- rain streaks
function makeRain(N) {
  const g = new T.BufferGeometry(), pos = new Float32Array(N * 12), corner = new Float32Array(N * 8), rnd1 = new Float32Array(N * 4), idx = new Uint32Array(N * 6);
  for (let i = 0; i < N; i++) {
    const x = rnd() * 26, y = rnd() * 16, z = rnd() * 26, r = rnd();
    for (let v = 0; v < 4; v++) { pos[i * 12 + v * 3] = x; pos[i * 12 + v * 3 + 1] = y; pos[i * 12 + v * 3 + 2] = z; rnd1[i * 4 + v] = r; }
    corner.set([-1, 0, 1, 0, -1, 1, 1, 1], i * 8);
    idx.set([i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 1, i * 4 + 3, i * 4 + 2], i * 6);
  }
  g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('aCorner', new T.BufferAttribute(corner, 2));
  g.setAttribute('aRand', new T.BufferAttribute(rnd1, 1)); g.setIndex(new T.BufferAttribute(idx, 1));
  const m = new T.ShaderMaterial({
    transparent: true, depthWrite: false, side: T.DoubleSide,
    uniforms: { uTime: { value: 0 }, uCenter: { value: new T.Vector3() }, uDensity: { value: 0 }, uWind: { value: new T.Vector2(1.2, .4) }, uBox: { value: new T.Vector3(26, 16, 26) },
      uAlpha: { value: .5 }, uCirc: { value: new T.Vector4(0, 0, 0, 0) }, uCircAmt: { value: 0 }, uRingO: { value: new T.Vector4(0, 0, 0, 0) }, uRingI: { value: new T.Vector4(0, 0, 0, 0) }, uRingH: { value: 0 },
      uTint: { value: new T.Vector3(.75, .8, .9) } },
    vertexShader: `
      attribute vec2 aCorner; attribute float aRand;
      uniform float uTime, uDensity, uAlpha, uCircAmt, uRingH; uniform vec3 uCenter, uBox, uTint; uniform vec2 uWind; uniform vec4 uCirc, uRingO, uRingI;
      varying float vA; varying vec2 vC;
      void main(){
        float sp = 9. + fract(aRand*37.7)*4.5;
        vec3 vel = vec3(uWind.x, -sp, uWind.y);
        vec3 p = position + vel*uTime;
        p.y = mod(p.y, uBox.y);
        vec2 rel = mod(p.xz - uCenter.xz + uBox.xz*.5, uBox.xz) - uBox.xz*.5;
        p.xz = uCenter.xz + rel;
        float keep = step(aRand, uDensity);
        // under the great tree canopy: mostly dry
        vec2 dc = p.xz - uCirc.xy; if (length(dc) < uCirc.z && p.y < uCirc.w) keep *= step(fract(aRand*91.3), 1.-uCircAmt);
        // under the cloister roof: dry
        bool inO = p.x>uRingO.x && p.x<uRingO.z && p.z>uRingO.y && p.z<uRingO.w;
        bool inI = p.x>uRingI.x && p.x<uRingI.z && p.z>uRingI.y && p.z<uRingI.w;
        if (inO && !inI && p.y < uRingH) keep = 0.;
        vec3 tail = p - normalize(vel)*(.55+.4*fract(aRand*13.1));
        vec4 v0 = viewMatrix*vec4(p,1.), v1 = viewMatrix*vec4(tail,1.);
        vec2 dir = v1.xy - v0.xy; float dl = length(dir); dir = dl>1e-5 ? dir/dl : vec2(0.,-1.);
        vec2 perp = vec2(-dir.y, dir.x);
        vec4 v = mix(v0, v1, aCorner.y); v.xy += perp*aCorner.x*.010;
        gl_Position = projectionMatrix*v;
        float dist = -v0.z; float fadeIn = smoothstep(.4,1.4,dist) * (1.-smoothstep(10.,13.,dist));
        vA = keep*fadeIn*uAlpha*(1.-.6*aCorner.y); vC = aCorner;
        if (keep < .5) gl_Position = vec4(2.,2.,2.,1.);
      }`,
    fragmentShader: `uniform vec3 uTint; varying float vA; varying vec2 vC; void main(){ float a = vA*(1.-abs(vC.x)*.4); gl_FragColor = vec4(uTint, a); }`
  });
  const mesh = new T.Mesh(g, m); mesh.frustumCulled = false; mesh.renderOrder = 5;
  return mesh;
}

// ---------------------------------------------------------------- the world
K.create = function (cfg) {
  const W = { cfg, state: { time: cfg.time || 'golden', rain: cfg.rain || 'off', sound: true, lamp: 0, wet: 0, flash: 0, sit: null, t: 0 } };
  const q = K.query;
  if (q.get('time') && K.TIMES[q.get('time')]) W.state.time = q.get('time');
  if (q.get('rain') && K.RAIN[q.get('rain')] !== undefined) W.state.rain = q.get('rain');
  K.mountUI(W, cfg);

  // ------- renderer
  const canvas = $('view');
  let renderer;
  try { renderer = new T.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance', preserveDrawingBuffer: q.has('shot') }); }
  catch (e) { $('err').hidden = false; $('err').textContent = 'This browser could not start WebGL, which the courtyards need.'; return null; }
  const coarse = matchMedia('(pointer: coarse)').matches;
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, coarse ? 1.5 : 2));
  renderer.outputEncoding = T.sRGBEncoding;
  renderer.toneMapping = T.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.0;
  renderer.physicallyCorrectLights = true;
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = T.PCFSoftShadowMap;
  K.maxAniso = Math.min(8, renderer.capabilities.getMaxAnisotropy());
  W.renderer = renderer;

  const scene = new T.Scene(); W.scene = scene;
  scene.fog = new T.FogExp2(0x9fb0c0, 0.01);
  const camera = new T.PerspectiveCamera(coarse ? 70 : 64, 1, 0.08, 900); W.camera = camera;
  camera.rotation.order = 'YXZ';
  scene.add(camera);

  // ------- sky dome (+ a twin in its own scene to bake reflections from)
  const skyMat = new T.ShaderMaterial({ uniforms: K.skyUniforms, side: T.BackSide, depthWrite: false, fog: false,
    vertexShader: 'varying vec3 vDir; void main(){ vDir = normalize(position); gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `varying vec3 vDir; ${GLSL_COMMON} ${GLSL_SKY}
      void main(){ vec3 c = skyColor(normalize(vDir)); gl_FragColor = vec4(c,1.);
        #include <tonemapping_fragment>
        #include <encodings_fragment>
      }` });
  const skyGeo = new T.SphereBufferGeometry(1, 40, 24);
  const sky = new T.Mesh(skyGeo, skyMat); sky.scale.setScalar(450); sky.renderOrder = -10; sky.frustumCulled = false; scene.add(sky);
  const skyEnv = new T.Mesh(skyGeo, skyMat); skyEnv.scale.setScalar(50); skyEnv.frustumCulled = false;
  const envScene = new T.Scene(); envScene.add(skyEnv);
  const pmrem = new T.PMREMGenerator(renderer);
  let envRT = null, envAge = 99, envDirty = true;
  function bakeEnv() { if (envRT) envRT.dispose(); envRT = pmrem.fromScene(envScene, 0, 0.1, 100); scene.environment = envRT.texture; envDirty = false; envAge = 0; }

  // ------- lights
  const sun = new T.DirectionalLight(0xffffff, 3); sun.castShadow = true;
  const sh = cfg.shadow || { size: 16, far: 60 };
  const sm = coarse ? 1024 : 2048;
  sun.shadow.mapSize.set(sm, sm); sun.shadow.camera.left = -sh.size; sun.shadow.camera.right = sh.size; sun.shadow.camera.top = sh.size; sun.shadow.camera.bottom = -sh.size;
  sun.shadow.camera.near = 1; sun.shadow.camera.far = sh.far; sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.04;
  scene.add(sun, sun.target);
  const moonL = new T.DirectionalLight(0x9db6ff, 0); moonL.castShadow = true;
  moonL.shadow.mapSize.set(sm, sm); Object.assign(moonL.shadow.camera, { left: -sh.size, right: sh.size, top: sh.size, bottom: -sh.size, near: 1, far: sh.far });
  moonL.shadow.bias = -0.0004; moonL.shadow.normalBias = 0.04;
  scene.add(moonL, moonL.target);
  const hemi = new T.HemisphereLight(0xaabbdd, 0x443322, 1); scene.add(hemi);
  W.sun = sun; W.moonLight = moonL; W.hemi = hemi;
  const center = cfg.center || [7, 7];
  sun.target.position.set(center[0], 0, center[1]); moonL.target.position.set(center[0], 0, center[1]);

  // ------- rain
  const rain = makeRain(coarse ? 4200 : 6800); scene.add(rain); W.rain = rain;
  if (cfg.ringShelter) { const r = cfg.ringShelter; rain.material.uniforms.uRingO.value.set(r.outer[0], r.outer[1], r.outer[2], r.outer[3]); rain.material.uniforms.uRingI.value.set(r.inner[0], r.inner[1], r.inner[2], r.inner[3]); rain.material.uniforms.uRingH.value = r.h; }
  if (cfg.circShelter) { const c = cfg.circShelter; rain.material.uniforms.uCirc.value.set(c.x, c.z, c.r, c.h); }

  // ------- time of day state, with easing
  const cur = K.targetFor(W.state.time, W.state.rain); let tgt = K.targetFor(W.state.time, W.state.rain); W.cur = cur;
  const tmp = new T.Vector3(), tmpC = new T.Color();
  function applyLook(dt) {
    blendInto(cur, tgt, 1 - Math.exp(-1.6 * dt));
    const u = K.skyUniforms;
    u.uTop.value.fromArray(cur.top); u.uHor.value.fromArray(cur.hor); u.uGnd.value.fromArray(cur.gnd);
    const sd = dirFrom(cur.sunEl, cur.sunAz), md = dirFrom(cur.moonEl, cur.moonAz);
    u.uSunDir.value.fromArray(sd); u.uMoonDir.value.fromArray(md);
    const up = clamp(sd[1] * 3 + .2, 0, 1);
    u.uSunCol.value.set(cur.sunCol[0] * up, cur.sunCol[1] * up, cur.sunCol[2] * up);
    u.uMoon.value = cur.moonVis; u.uStars.value = cur.stars; u.uCloud.value = cur.cloud; u.uMist.value = cur.mist; u.uFlash.value = W.state.flash;
    const sunLit = cur.sunI > .05 ? 1 : 0;
    u.uCloudLit.value.set(
      cur.hor[0] * .75 + cur.sunCol[0] * .5 * up + cur.moonCol[0] * cur.moonI * .12, cur.hor[1] * .75 + cur.sunCol[1] * .5 * up + cur.moonCol[1] * cur.moonI * .12, cur.hor[2] * .75 + cur.sunCol[2] * .5 * up + cur.moonCol[2] * cur.moonI * .12);
    u.uCloudDark.value.set(cur.top[0] * .8 + .02, cur.top[1] * .8 + .02, cur.top[2] * .8 + .03).multiplyScalar(.5 + .5 * sunLit);
    sun.position.set(center[0] + sd[0] * 40, sd[1] * 40, center[1] + sd[2] * 40);
    moonL.position.set(center[0] + md[0] * 40, md[1] * 40, center[1] + md[2] * 40);
    sun.color.setRGB(cur.sunCol[0], cur.sunCol[1], cur.sunCol[2]); sun.intensity = cur.sunI * (sd[1] > 0 ? Math.min(1, sd[1] * 6) : 0); sun.visible = sun.intensity > .02;
    moonL.color.setRGB(cur.moonCol[0], cur.moonCol[1], cur.moonCol[2]); moonL.intensity = cur.moonI * (md[1] > 0 ? Math.min(1, md[1] * 5) : 0); moonL.visible = moonL.intensity > .02;
    hemi.color.setRGB(cur.hemiS[0], cur.hemiS[1], cur.hemiS[2]); hemi.groundColor.setRGB(cur.hemiG[0], cur.hemiG[1], cur.hemiG[2]);
    hemi.intensity = cur.hemiI * (1 + W.state.flash * 6);
    scene.fog.color.setRGB(cur.fogC[0], cur.fogC[1], cur.fogC[2]); scene.fog.density = cur.fogD;
    renderer.toneMappingExposure = cur.exp * (cfg.exposure || 1);
    W.state.lamp = cur.lamp; W.state.wet = cur.wet;
    // wet surfaces: darker, glossier
    const wv = cur.wet; for (const m of wetMats) { m.roughness = Math.max(.12, m.userData.baseRough * (1 - .45 * wv)); const b = m.userData.baseColor; m.color.setRGB(b.r * (1 - .3 * wv), b.g * (1 - .3 * wv), b.b * (1 - .28 * wv)); }
    const ru = rain.material.uniforms; ru.uDensity.value = cur.rain * .98; rain.visible = cur.rain > .01;
    ru.uAlpha.value = .42 + .3 * cur.rain; ru.uTint.value.set(.62 + .3 * up + cur.moonI * .1, .68 + .25 * up + cur.moonI * .1, .8 + .1 * up + cur.moonI * .2);
    ru.uWind.value.set(.8 + 2.4 * cur.rain, .3 + .9 * cur.rain); ru.uCircAmt.value = .88;
    if (W.mistParticles) W.mistParticles.visible = cur.mist > .1;
  }
  W.setTime = function (name) { if (!K.TIMES[name]) return; W.state.time = name; tgt = K.targetFor(name, W.state.rain); envDirty = true; syncUI(); if (W.onTime) W.onTime(name); };
  W.setRain = function (name) { if (K.RAIN[name] === undefined) return; W.state.rain = name; tgt = K.targetFor(W.state.time, name); envDirty = true; syncUI(); applyAudioWeather(); if (W.onRain) W.onRain(name); };
  W.snap = function () { Object.assign(cur, K.targetFor(W.state.time, W.state.rain)); applyLook(0); bakeEnv(); };

  // ------- sound
  let amb = null, ambMod = null;
  const roomPreset = cfg.sound || { roof: 'none', windows: 0, fire: 'none', walls: 'thin', sea: .3 };
  W.audio = { amb: null, ctx: null, master: null };
  async function startSound() {
    if (amb) return;
    try {
      ambMod = await import('../shared/ambience.js');
      amb = new ambMod.Ambience({ base: K.ASSETS + 'audio/' });
      await amb.start(); amb.setRoom(roomPreset); amb.setRain(W.state.rain === 'off' || W.state.rain === 'fog' ? 'drizzle' : W.state.rain);
      amb.onLightning = s => W.flash(s);
      W.audio.amb = amb; W.audio.ctx = amb.ctx; W.audio.master = amb.master;
      applyAudioWeather();
      if (W.onAudioStart) W.onAudioStart(amb.ctx, amb.master);
    } catch (e) { console.warn('[court] sound unavailable', e); amb = null; }
  }
  function applyAudioWeather() {
    if (!amb || !amb.started) return;
    const r = W.state.rain;
    amb.setRain(r === 'off' || r === 'fog' ? 'drizzle' : r);
    // 'off' and 'fog' mean no rain: silence the rain layers by muffling the room fully
    const dry = r === 'off' || r === 'fog';
    amb.setRoom(Object.assign({}, roomPreset, { walls: dry ? 'underground' : (W.audioWalls || roomPreset.walls) }));
  }
  W.setAudioWalls = function (w) { if (W.audioWalls !== w) { W.audioWalls = w; applyAudioWeather(); } };
  // 'chime' has no recording: it is the sound kit's moonbell chime, made in code, played through the same output
  W.playOnce = function (name, o) {
    if (!(amb && amb.started && W.state.sound)) return;
    if (name !== 'chime') { amb.play(name, o); return; }
    import('../shared/sfx-synth.js').then(m => m.VOICES.chime({ ctx: amb.ctx, dry: amb.master }, amb.ctx.currentTime + .02, o || {}))
      .catch(e => console.warn('[court] chime unavailable', e));
  };

  // ------- lightning when sound is not running (otherwise Ambience schedules it)
  let flashT = 0, nextFlash = 14;
  W.flash = function (s) { flashT = 1; W._fs = clamp(s || 1, .3, 1.2); };

  // ------- colliders, interactions, per-frame hooks
  const areas = [], circles = [], rects = [], interacts = [], frameFns = [];
  W.addArea = (x0, z0, x1, z1) => areas.push({ x0, z0, x1, z1 });
  W.addCircle = (x, z, r) => circles.push({ x, z, r });
  W.addRect = (x0, z0, x1, z1) => rects.push({ x0, z0, x1, z1 });
  W.removeColliderAt = (x, z) => { for (let i = circles.length - 1; i >= 0; i--) if (Math.hypot(circles[i].x - x, circles[i].z - z) < .05) circles.splice(i, 1); };
  W.addInteract = o => { interacts.push(o); return o; };
  W.onFrame = fn => frameFns.push(fn);
  const PR = 0.28;
  function free(x, z) {
    let ok = false;
    for (const a of areas) if (x > a.x0 + PR && x < a.x1 - PR && z > a.z0 + PR && z < a.z1 - PR) { ok = true; break; }
    if (!ok) return false;
    for (const c of circles) if (Math.hypot(x - c.x, z - c.z) < c.r + PR) return false;
    for (const r of rects) if (x > r.x0 - PR && x < r.x1 + PR && z > r.z0 - PR && z < r.z1 + PR) return false;
    return true;
  }
  W.free = free;

  // ------- player
  const P1 = W.player = { x: cfg.start.x, z: cfg.start.z, yaw: cfg.start.yaw || 0, pitch: cfg.start.pitch || 0, eye: 1.62, bob: 0, vx: 0, vz: 0 };
  W.teleport = (x, z, yaw, pitch) => { P1.x = x; P1.z = z; if (yaw != null) P1.yaw = yaw; if (pitch != null) P1.pitch = pitch; W.state.sit = null; };
  const keys = {};
  let entered = false;
  W.entered = () => entered;
  const mv = { id: null, sx: 0, sy: 0, x: 0, y: 0 }, lk = { id: null, lx: 0, ly: 0 };
  addEventListener('keydown', e => {
    if (e.target && /input|textarea/i.test(e.target.tagName)) return;
    keys[e.code] = true;
    if (!entered) return;
    if (e.code === 'KeyE' || e.code === 'Enter') useNearest();
    else if (e.code === 'KeyJ') toggleJournal();
    else if (e.code === 'KeyM') setSound(!W.state.sound);
    else if (e.code === 'KeyT') { const o = Object.keys(K.TIMES); W.setTime(o[(o.indexOf(W.state.time) + 1) % o.length]); }
    else if (e.code === 'Escape') { if (!$('page').hidden) toggleJournal(false); else if (W.state.sit) W.standUp(); }
    else if (/^Digit[1-5]$/.test(e.code)) W.setRain(['off', 'drizzle', 'steady', 'storm', 'fog'][+e.code.slice(5) - 1]);
    if (/^(Space|Arrow)/.test(e.code)) e.preventDefault();
  });
  addEventListener('keyup', e => { keys[e.code] = false; });
  addEventListener('blur', () => { for (const k in keys) keys[k] = false; });
  canvas.addEventListener('contextmenu', e => e.preventDefault());
  canvas.addEventListener('pointerdown', e => {
    if (!entered) return;
    canvas.setPointerCapture(e.pointerId);
    if (e.pointerType === 'touch') {
      if (e.clientX < innerWidth * .5 && mv.id === null) { mv.id = e.pointerId; mv.sx = e.clientX; mv.sy = e.clientY; mv.x = mv.y = 0; showStick(e.clientX, e.clientY); }
      else if (lk.id === null) { lk.id = e.pointerId; lk.lx = e.clientX; lk.ly = e.clientY; }
    } else { lk.id = e.pointerId; lk.lx = e.clientX; lk.ly = e.clientY; }
  });
  canvas.addEventListener('pointermove', e => {
    if (e.pointerId === mv.id) { mv.x = clamp((e.clientX - mv.sx) / 50, -1, 1); mv.y = clamp((e.clientY - mv.sy) / 50, -1, 1); moveStick(mv.x, mv.y); }
    else if (e.pointerId === lk.id) {
      const k = e.pointerType === 'touch' ? .0052 : .0026;
      P1.yaw -= (e.clientX - lk.lx) * k; P1.pitch = clamp(P1.pitch - (e.clientY - lk.ly) * k, -1.25, 1.25); lk.lx = e.clientX; lk.ly = e.clientY;
    }
  });
  const up = e => { if (e.pointerId === mv.id) { mv.id = null; mv.x = mv.y = 0; hideStick(); } if (e.pointerId === lk.id) lk.id = null; };
  canvas.addEventListener('pointerup', up); canvas.addEventListener('pointercancel', up);
  const stick = $('stick'), nub = $('nub');
  function showStick(x, y) { stick.style.left = x - 40 + 'px'; stick.style.top = y - 40 + 'px'; stick.hidden = false; nub.style.transform = 'translate(0,0)'; }
  function moveStick(x, y) { nub.style.transform = `translate(${x * 24}px,${y * 24}px)`; }
  function hideStick() { stick.hidden = true; }

  // ------- interactions
  let near = null;
  const hint = $('hint');
  function pickNear() {
    near = null; if (W.state.sit || W.state.busy) return;
    const fx = -Math.sin(P1.yaw), fz = -Math.cos(P1.yaw); let best = 1e9;
    for (const it of interacts) {
      if (it.enabled && !it.enabled()) continue;
      const p = it.pos, dx = p.x - P1.x, dz = p.z - P1.z, d = Math.hypot(dx, dz), dy = p.y - (P1.eye);
      if (d > (it.radius || 1.6)) continue;
      const dot = d < .9 ? 1 : (dx * fx + dz * fz) / (d || 1);
      if (dot < (it.cone != null ? it.cone : .45)) continue;
      const score = d - dot * .6; if (score < best) { best = score; near = it; }
    }
    if (near) { const lab = typeof near.label === 'function' ? near.label() : near.label; hint.innerHTML = '<b>E</b>' + lab; hint.classList.add('on'); }
    else hint.classList.remove('on');
  }
  function useNearest() { if (W.state.sit) { W.standUp(); return; } if (near && near.use) { const n = near; n.use(n); } }
  hint.addEventListener('click', useNearest);
  hint.addEventListener('pointerdown', e => e.stopPropagation());

  // ------- notes, journal
  let noteTimer = 0;
  W.say = function (text, sub, ms) {
    const n = $('note'); n.innerHTML = text.replace(/</g, '&lt;') + (sub ? '<small>' + sub.replace(/</g, '&lt;') + '</small>' : ''); n.classList.add('on');
    clearTimeout(noteTimer); noteTimer = setTimeout(() => n.classList.remove('on'), ms || 5200);
  };
  const JKEY = 'wrenhaven.' + cfg.id + '.journal';
  let found = {}; try { found = JSON.parse(localStorage.getItem(JKEY) || '{}'); } catch (e) {}
  W.found = id => !!found[id];
  W.discover = function (id, title, text) {
    if (found[id]) return false; found[id] = { title, text, at: Date.now() };
    try { localStorage.setItem(JKEY, JSON.stringify(found)); } catch (e) {}
    W.say(title, 'Written in your journal'); return true;
  };
  W.forgetAll = () => { found = {}; try { localStorage.removeItem(JKEY); } catch (e) {} };
  function toggleJournal(force) {
    const pg = $('page'); const show = force != null ? force : pg.hidden;
    if (show) {
      const ents = Object.values(found).sort((a, b) => a.at - b.at);
      $('pageBody').innerHTML = '<p class="date">' + cfg.title + '</p>' + (ents.length ? ents.map(e => '<p><b>' + e.title + '.</b> ' + e.text + '</p>').join('') : '<p>Nothing written down yet. The place is quiet and has plenty to say if you wait.</p>') + '<small>Press J or Esc to close.</small>';
    }
    pg.hidden = !show;
  }
  $('page').addEventListener('click', () => toggleJournal(false));
  $('jr').addEventListener('click', () => toggleJournal());

  // ------- fades and seating
  W.fade = function (mid, ms) {
    W.state.busy = true; $('fade').classList.add('on');
    setTimeout(() => { mid(); setTimeout(() => { $('fade').classList.remove('on'); W.state.busy = false; }, 250); }, ms || 700);
  };
  W.sit = function (o) { W.state.sit = Object.assign({ t: 0, from: { x: P1.x, z: P1.z, yaw: P1.yaw, eye: P1.eye, ex: camera.position.x, ey: camera.position.y, ez: camera.position.z } }, o); };
  W.standUp = function () { const s = W.state.sit; if (!s) return; if (s.onExit) s.onExit(); const e = s.exit; if (e) { P1.x = e.x; P1.z = e.z; } W.state.sit = null; P1.eye = 1.3; };

  // ------- UI hooks
  function syncUI() {
    for (const t in K.TIMES) { const b = $('t_' + t); if (b) b.setAttribute('aria-pressed', String(t === W.state.time)); }
    for (const r in K.RAIN) { const b = $('r_' + r); if (b) b.setAttribute('aria-pressed', String(r === W.state.rain)); }
  }
  for (const t in K.TIMES) $('t_' + t).addEventListener('click', () => W.setTime(t));
  for (const r in K.RAIN) $('r_' + r).addEventListener('click', () => W.setRain(r));
  function setSound(on) {
    W.state.sound = on; $('snd').setAttribute('aria-pressed', String(on));
    if (on && !amb) startSound(); else if (amb && amb.master) amb.setVolume(on ? .8 : 0);
  }
  $('snd').addEventListener('click', () => setSound(!W.state.sound));
  W.addCtl = function (label, handler, id) {
    const b = document.createElement('button'); b.type = 'button'; b.textContent = label; if (id) b.id = id; b.addEventListener('click', handler);
    $('extra').appendChild(b); return b;
  };
  function enter() {
    entered = true; $('veil').classList.add('gone'); $('ctl').hidden = false;
    if (q.has('mute')) W.state.sound = false; if (W.state.sound) startSound();
    if (W.onEnter) W.onEnter();
  }
  $('enter').addEventListener('click', enter);
  if (q.has('shot') || q.has('enter')) { setTimeout(enter, 10); }
  if (q.has('still')) { document.body.classList.add('still'); }

  // ------- resize
  function resize() { const w = innerWidth, h = innerHeight; renderer.setSize(w, h, false); camera.aspect = w / h; camera.fov = w / h < .8 ? 78 : (coarse ? 70 : 64); camera.updateProjectionMatrix(); }
  addEventListener('resize', resize); resize();

  // ------- main loop
  let last = performance.now(), simTime = 0;
  W.sim = function (dt) {
    simTime += dt; W.state.t = simTime;
    // flashes
    if (flashT > 0) { flashT = Math.max(0, flashT - dt * 4.2); W.state.flash = flashT * flashT * (W._fs || 1) * .22; } else W.state.flash = 0;
    if (!(amb && amb.started) && cur.flashRate > .5) { nextFlash -= dt; if (nextFlash < 0) { W.flash(rr(.6, 1)); nextFlash = rr(12, 30); } }
    applyLook(dt);
    K.skyUniforms.uTime.value = simTime;
    // movement
    const sit = W.state.sit;
    let ix = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0) + mv.x;
    let iz = (keys.KeyS || keys.ArrowDown ? 1 : 0) - (keys.KeyW || keys.ArrowUp ? 1 : 0) + mv.y;
    const il = Math.hypot(ix, iz); if (il > 1) { ix /= il; iz /= il; }
    const moving = il > .12 && entered && !W.state.busy && $('page').hidden;
    if (sit && moving) W.standUp();
    if (!W.state.sit && entered && !W.state.busy) {
      const speed = (keys.ShiftLeft || keys.ShiftRight ? 3.2 : 1.85) * (moving ? 1 : 0);
      const c = Math.cos(P1.yaw), s = Math.sin(P1.yaw);
      const wx = (ix * c + iz * s) * speed, wz = (-ix * s + iz * c) * speed;
      P1.vx += (wx - P1.vx) * (1 - Math.exp(-9 * dt)); P1.vz += (wz - P1.vz) * (1 - Math.exp(-9 * dt));
      const nx = P1.x + P1.vx * dt, nz = P1.z + P1.vz * dt;
      if (free(nx, nz)) { P1.x = nx; P1.z = nz; } else if (free(nx, P1.z)) P1.x = nx; else if (free(P1.x, nz)) P1.z = nz;
      P1.bob += Math.hypot(P1.vx, P1.vz) * dt * 4.6;
      P1.eye += (1.62 - P1.eye) * (1 - Math.exp(-5 * dt));
    }
    // camera
    const bobY = Math.sin(P1.bob) * .018 * Math.min(1, Math.hypot(P1.vx, P1.vz));
    if (sit) {
      sit.t += dt; const k = smooth(0, 1.1, sit.t);
      const sp = sit.pos(simTime); camera.position.set(lerp(sit.from.ex, sp.x, k), lerp(sit.from.ey, sp.y, k), lerp(sit.from.ez, sp.z, k));
      if (sit.yawLock != null) { const d = ((sit.yawLock - P1.yaw + Math.PI * 3) % (Math.PI * 2)) - Math.PI; P1.yaw = clamp(P1.yaw, sit.yawLock - 1.9, sit.yawLock + 1.9); if (Math.abs(d) > 2.2 && false) P1.yaw = sit.yawLock; }
      if (sit.onUpdate) sit.onUpdate(sit, simTime, dt);
    } else camera.position.set(P1.x, P1.eye + bobY, P1.z);
    camera.rotation.set(P1.pitch + (sit && sit.pitchOff ? sit.pitchOff(simTime) : 0), P1.yaw, sit && sit.roll ? sit.roll(simTime) : 0);
    sky.position.copy(camera.position);
    rain.material.uniforms.uTime.value = simTime; rain.material.uniforms.uCenter.value.copy(camera.position);
    // water shaders
    for (const m of K.waterMats) m.uniforms.uTimeW.value = simTime;
    for (const m of K.waterMats) { m.uniforms.uRainR.value = cur.rain; }
    for (const f of frameFns) f(dt, simTime);
    envAge += dt; if (envDirty && envAge > .7) bakeEnv();
    if (entered) pickNear();
  };
  K.waterMats = [];
  W.water = function (o) { const m = K.makeWaterMaterial(o); K.waterMats.push(m); return m; };
  function frame(now) {
    const dt = Math.min(.05, (now - last) / 1000); last = now;
    W.sim(dt);
    renderer.render(scene, camera);
    requestAnimationFrame(frame);
  }
  W.start = function () { applyLook(0); W.snap(); syncUI(); requestAnimationFrame(frame); };
  // debug / stills: ?cam=x,z,yaw,pitch (yaw/pitch in degrees)
  if (q.get('cam')) { const c = q.get('cam').split(',').map(Number); W.teleport(c[0], c[1], (c[2] || 0) * Math.PI / 180, (c[3] || 0) * Math.PI / 180); }
  global.__court = W;
  return W;
};

// ---------------------------------------------------------------- UI
K.mountUI = function (W, cfg) {
  const css = document.createElement('style');
  css.textContent = `
:root { color-scheme: dark; --night:#0b0d12; --ink:#2a1d14; --paper:#e9dcc0; --paper-edge:#c9b48a; --candle:#f2b765; --mist:#c9d3d6;
  --serif:"Iowan Old Style","Palatino Linotype",Palatino,"Book Antiqua",Georgia,serif; --hand:"Segoe Script","Bradley Hand","Snell Roundhand","Apple Chancery",cursive; }
[hidden]{display:none!important}
html,body{height:100%}
body{margin:0;background:var(--night);color:var(--mist);font-family:var(--serif);overflow:hidden;-webkit-user-select:none;user-select:none;touch-action:none}
#view{position:fixed;inset:0;width:100%;height:100%;display:block}
#shade{position:fixed;inset:0;pointer-events:none;background:radial-gradient(ellipse at 50% 55%,transparent 52%,rgba(4,5,8,.5) 100%)}
#fade{position:fixed;inset:0;background:var(--night);opacity:0;pointer-events:none;transition:opacity .7s ease}
#fade.on{opacity:1}
#veil{position:fixed;inset:0;display:flex;flex-direction:column;align-items:flex-start;justify-content:flex-end;gap:14px;padding-block:8vh;
  padding-left:max(7vw,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));
  background:linear-gradient(180deg,rgba(11,13,18,.25),rgba(11,13,18,.88));transition:opacity 1.2s ease}
#veil.gone{opacity:0;pointer-events:none}
#veil h1{margin:0;font-weight:400;font-size:clamp(34px,6vw,68px);letter-spacing:.01em;color:#efe6d2;text-wrap:balance}
#veil p{margin:0;max-width:46ch;font-size:16px;line-height:1.55;color:var(--mist)}
#veil .keys{font-size:14px;opacity:.8}
#enter{font:inherit;font-size:18px;color:var(--night);background:var(--candle);border:0;padding:12px 22px;border-radius:2px;cursor:pointer;margin-top:6px}
#enter:focus-visible,.ctl button:focus-visible,#hint:focus-visible{outline:2px solid var(--candle);outline-offset:3px}
#hint{position:fixed;left:50%;bottom:calc(9vh + env(safe-area-inset-bottom,0px));transform:translateX(-50%);font:italic 18px/1.3 var(--serif);color:#f3ead6;
  text-shadow:0 1px 8px #000,0 0 2px #000;background:none;border:0;padding:10px 16px;opacity:0;transition:opacity .35s ease;cursor:pointer;white-space:nowrap;pointer-events:none;max-width:94vw}
#hint.on{opacity:1;pointer-events:auto}
#hint b{font-style:normal;font-weight:400;color:var(--candle);margin-right:.5em;border:1px solid rgba(242,183,101,.5);border-radius:3px;padding:0 .4em}
#note{position:fixed;right:max(16px,env(safe-area-inset-right,0px));top:calc(16px + env(safe-area-inset-top,0px));max-width:min(22em,calc(100vw - 32px));font:17px/1.4 var(--hand);
  color:#f3ead6;text-shadow:0 1px 6px #000;opacity:0;transform:translateY(-6px);transition:opacity .8s ease,transform .8s ease;pointer-events:none;text-align:right}
#note.on{opacity:1;transform:none}
#note small{display:block;font:italic 13px var(--serif);opacity:.7;margin-top:2px}
.ctl{position:fixed;left:max(16px,env(safe-area-inset-left,0px));bottom:calc(14px + env(safe-area-inset-bottom,0px));display:flex;flex-wrap:wrap;gap:2px 12px;font-size:13px;opacity:.6;transition:opacity .3s;max-width:calc(100vw - 32px)}
.ctl:hover,.ctl:focus-within{opacity:1}
.ctl button{font:inherit;color:var(--mist);background:none;border:0;padding:8px 2px;cursor:pointer;min-height:32px}
.ctl button[aria-pressed="true"]{color:var(--candle)}
.ctl span{align-self:center;opacity:.5}
#extra{display:contents}
#page{position:fixed;inset:0;display:flex;align-items:center;justify-content:center;padding-inline:max(16px,env(safe-area-inset-left,0px));background:rgba(6,7,10,.6)}
#page article{max-width:30em;max-height:82vh;overflow:auto;padding:34px 38px;color:var(--ink);background:linear-gradient(170deg,var(--paper),var(--paper-edge));box-shadow:0 18px 60px rgba(0,0,0,.6);font:19px/1.6 var(--hand);transform:rotate(-.6deg);-webkit-user-select:text;user-select:text}
#page article p{margin:0 0 .9em}
#page article .date{font:italic 14px var(--serif);opacity:.7}
#page small{display:block;margin-top:1.4em;font:italic 13px var(--serif);opacity:.6}
#err{position:fixed;inset:auto 16px 16px;color:#ffb4a8;font:14px var(--serif)}
#stick{position:fixed;width:80px;height:80px;border:1px solid rgba(255,255,255,.25);border-radius:50%;pointer-events:none}
#nub{position:absolute;left:28px;top:28px;width:24px;height:24px;border-radius:50%;background:rgba(255,255,255,.28)}
body.still .ctl,body.still #hint,body.still #note{display:none}
@media (max-width:520px){#page article{padding:24px 22px;font-size:17px}.ctl{font-size:12.5px;gap:0 10px}}
@media (prefers-reduced-motion:reduce){#fade,#veil,#hint,#note{transition:none}}`;
  document.head.appendChild(css);
  const timeBtns = [['dawn', 'dawn'], ['day', 'day'], ['golden', 'golden hour'], ['night', 'night'], ['moon', 'full moon']].map(([k, l]) => `<button type="button" id="t_${k}" aria-pressed="false">${l}</button>`).join('');
  const rainBtns = [['off', 'clear'], ['drizzle', 'drizzle'], ['steady', 'rain'], ['storm', 'storm'], ['fog', 'fog']].map(([k, l]) => `<button type="button" id="r_${k}" aria-pressed="false">${l}</button>`).join('');
  document.body.insertAdjacentHTML('afterbegin', `
<canvas id="view" aria-label="${cfg.aria || cfg.title}"></canvas><div id="shade"></div><div id="fade"></div>
<button id="hint" type="button" tabindex="-1"></button><div id="note" aria-live="polite"></div>
<div id="stick" hidden><div id="nub"></div></div>
<div class="ctl" id="ctl" hidden>${timeBtns}<span>·</span>${rainBtns}<span>·</span><span id="extra"></span><button type="button" id="jr">journal</button><span>·</span><button type="button" id="snd" aria-pressed="true">sound</button></div>
<div id="page" hidden><article id="pageBody"></article></div>
<div id="veil"><h1>${cfg.title}</h1>${cfg.intro.map(p => '<p>' + p + '</p>').join('')}
<p class="keys">Walk with W A S D, hold Shift to hurry. Drag to look. E does whatever your hands would do. J opens your journal, T changes the hour, 1 to 5 change the weather, M mutes. On a phone, drag the left side to walk and the right side to look, and tap the words at the bottom to use things.</p>
<button id="enter" type="button">${cfg.enter || 'Step outside'}</button></div><div id="err" hidden></div>`);
};

global.CourtKit = K;
})(window);
