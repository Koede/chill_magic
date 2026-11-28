// render-kit.js: one shared way to make every Wrenhaven page look good cheaply.
//
//   import { createKit } from '../shared/render-kit.js';
//   const kit = await createKit({ canvas, scene, camera, preset: 'photoreal-hero', quality: 'auto',
//                                 hdri: '../../assets/hdri/fireplace_1k.hdr' });
//   renderer.setAnimationLoop(() => kit.render());     // instead of renderer.render(scene, camera)
//
// Presets:   'photoreal-hero'  bedroom, library: image based light, AgX/ACES tone, AO, bloom, grade.
//            'painterly'       every other room: Kuwahara paint, paper grain, warm grade, ink edges.
// Qualities: 'low' | 'medium' | 'high' | 'ultra' | 'auto' (auto steps up and down on its own).
// Read web/shared/RENDER-KIT.md for what each effect costs and why it is on or off.

import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { GTAOPass } from 'three/addons/postprocessing/GTAOPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';
import { SMAAPass } from 'three/addons/postprocessing/SMAAPass.js';
import { RGBELoader } from 'three/addons/loaders/RGBELoader.js';
import { DecalGeometry } from 'three/addons/geometries/DecalGeometry.js';

// ---------------------------------------------------------------------------------------------
// Presets. Every field can be overridden by createKit({ settings: {...} }) or kit.set(name, value).

export const PRESETS = {
  'photoreal-hero': {
    tone: 'aces', exposure: 1.2,
    env: true, envIntensity: 0.5,
    ao: true, aoRadius: 0.35, aoStrength: 1.0,
    bloom: true, bloomStrength: 0.14, bloomRadius: 0.55, bloomThreshold: 1.0,
    grade: true, vignette: 0.45, grain: 0.03, saturation: 1.08, contrast: 1.1,
    shadowTint: [0.93, 0.97, 1.04], highlightTint: [1.05, 1.0, 0.93], chroma: 0.0012,
    tiltShift: 0.0, painterly: false,
    shadowRadius: 4, shadowBlurSamples: 12,
  },
  painterly: {
    tone: 'neutral', exposure: 1.35,
    env: true, envIntensity: 0.7,
    ao: false, aoRadius: 0.3, aoStrength: 0.8,
    bloom: true, bloomStrength: 0.16, bloomRadius: 0.8, bloomThreshold: 1.0,
    grade: true, vignette: 0.4, grain: 0.0, saturation: 1.0, contrast: 1.0,
    shadowTint: [0.9, 0.93, 1.06], highlightTint: [1.08, 1.0, 0.9], chroma: 0.0,
    tiltShift: 0.0, painterly: true, paintRadius: 3, paintWobble: 1.0, paintPaper: 0.5, paintInk: 0.35,
    shadowRadius: 6, shadowBlurSamples: 8,
  },
};

// What each quality tier is allowed to do. 'low' skips the composer completely: a plain render with
// tone mapping and shadows, which is what a weak phone can afford.
export const QUALITY = {
  low:    { pixelRatio: 1,   composer: false, msaa: 0, ao: false, bloom: false, grade: false, painterly: false, shadowMap: 1024, aoSamples: 0 },
  medium: { pixelRatio: 1,   composer: true,  msaa: 0, ao: false, bloom: true,  grade: true,  painterly: true,  shadowMap: 1024, aoSamples: 0,  smaa: true },
  high:   { pixelRatio: 1.5, composer: true,  msaa: 4, ao: true,  bloom: true,  grade: true,  painterly: true,  shadowMap: 2048, aoSamples: 8 },
  ultra:  { pixelRatio: 2,   composer: true,  msaa: 4, ao: true,  bloom: true,  grade: true,  painterly: true,  shadowMap: 4096, aoSamples: 16 },
};
const TIER_ORDER = ['low', 'medium', 'high', 'ultra'];

const TONE = {
  none: THREE.NoToneMapping, linear: THREE.LinearToneMapping, aces: THREE.ACESFilmicToneMapping,
  agx: THREE.AgXToneMapping, neutral: THREE.NeutralToneMapping, cineon: THREE.CineonToneMapping,
};

// ---------------------------------------------------------------------------------------------
// Screen shaders. All run after OutputPass, so they work in display (sRGB) space.

const VERT = /* glsl */`varying vec2 vUv; void main(){ vUv = uv; gl_Position = vec4(position.xy, 0., 1.); }`;

const NOISE = /* glsl */`
float h21(vec2 p){ p = fract(p*vec2(123.34, 456.21)); p += dot(p, p+45.32); return fract(p.x*p.y); }
float vnoise(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
  return mix(mix(h21(i),h21(i+vec2(1,0)),f.x), mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x), f.y); }
float fbm(vec2 p){ float a=.5, s=0.; for(int i=0;i<4;i++){ s+=a*vnoise(p); p*=2.03; a*=.5; } return s; }
`;

// Colour grade: split-toning, contrast, saturation, vignette, film grain, a touch of lens colour fringe.
const GradeShader = {
  uniforms: {
    tDiffuse: { value: null }, time: { value: 0 }, resolution: { value: new THREE.Vector2(1, 1) },
    vignette: { value: 0.4 }, grain: { value: 0.03 }, saturation: { value: 1 }, contrast: { value: 1 },
    shadowTint: { value: new THREE.Vector3(1, 1, 1) }, highlightTint: { value: new THREE.Vector3(1, 1, 1) },
    chroma: { value: 0 },
  },
  vertexShader: VERT,
  fragmentShader: /* glsl */`
    uniform sampler2D tDiffuse; uniform float time, vignette, grain, saturation, contrast, chroma;
    uniform vec2 resolution; uniform vec3 shadowTint, highlightTint; varying vec2 vUv;
    ${NOISE}
    void main(){
      vec2 c = vUv - .5; float r2 = dot(c, c);
      vec2 off = c * chroma * r2 * 8.;
      vec3 col = vec3(texture2D(tDiffuse, vUv + off).r, texture2D(tDiffuse, vUv).g, texture2D(tDiffuse, vUv - off).b);
      float l = dot(col, vec3(.2126, .7152, .0722));
      col = mix(col * shadowTint, col * highlightTint, smoothstep(.15, .85, l));          // split tone
      col = mix(vec3(l), col, saturation);
      col = (col - .5) * contrast + .5;
      col *= 1. - vignette * smoothstep(.25, .95, r2 * 2.2);                             // vignette
      float g = h21(gl_FragCoord.xy + fract(time) * 91.7) - .5;                           // grain, strongest in mid tones
      col += g * grain * (1.2 - abs(l - .5) * 1.4);
      gl_FragColor = vec4(max(col, 0.), 1.);
    }`,
};

// Cheap depth-less tilt shift: blur grows away from a focus band. Lets a hero shot feel like a lens, not a webcam.
const TiltShiftShader = {
  uniforms: { tDiffuse: { value: null }, amount: { value: 0 }, focus: { value: 0.5 }, band: { value: 0.22 }, resolution: { value: new THREE.Vector2(1, 1) } },
  vertexShader: VERT,
  fragmentShader: /* glsl */`
    uniform sampler2D tDiffuse; uniform float amount, focus, band; uniform vec2 resolution; varying vec2 vUv;
    void main(){
      float d = smoothstep(band, band + .35, abs(vUv.y - focus));
      float rad = amount * d * 6.; vec3 acc = texture2D(tDiffuse, vUv).rgb; float w = 1.;
      if (rad > .05) for (int i = 1; i < 14; i++) {
        float a = float(i) * 2.39996, rr = sqrt(float(i) / 14.) * rad;
        vec3 s = texture2D(tDiffuse, vUv + vec2(cos(a), sin(a)) * rr / resolution).rgb;
        float k = .6 + dot(s, vec3(.33)); acc += s * k; w += k;                           // bright bits bloom a little
      }
      gl_FragColor = vec4(acc / w, 1.);
    }`,
};

// Painterly: wobbled sampling (hand-drawn edges), 4-sector Kuwahara (flat brushed colour that keeps edges),
// ink darkening on strong edges, soft gouache colour, paper grain.
const PainterlyShader = {
  defines: { RADIUS: 3 },
  uniforms: {
    tDiffuse: { value: null }, resolution: { value: new THREE.Vector2(1, 1) }, wobble: { value: 1 },
    paper: { value: 0.5 }, ink: { value: 0.5 }, time: { value: 0 },
  },
  vertexShader: VERT,
  fragmentShader: /* glsl */`
    uniform sampler2D tDiffuse; uniform vec2 resolution; uniform float wobble, paper, ink, time; varying vec2 vUv;
    ${NOISE}
    vec3 tap(vec2 uv){ return texture2D(tDiffuse, uv).rgb; }
    void main(){
      vec2 px = 1. / resolution;
      vec2 w = (vec2(fbm(vUv * 9.), fbm(vUv * 9. + 7.3)) - .5) * 2. * wobble * px * 6.;   // hand wobble
      vec2 uv = vUv + w;
      vec3 m0=vec3(0),m1=vec3(0),m2=vec3(0),m3=vec3(0), s0=vec3(0),s1=vec3(0),s2=vec3(0),s3=vec3(0);
      for (int j = -RADIUS; j <= 0; j++) for (int i = -RADIUS; i <= 0; i++) {
        vec3 c;
        c = tap(uv + vec2(i, j) * px);   m0 += c; s0 += c*c;
        c = tap(uv + vec2(-i, j) * px);  m1 += c; s1 += c*c;
        c = tap(uv + vec2(i, -j) * px);  m2 += c; s2 += c*c;
        c = tap(uv + vec2(-i, -j) * px); m3 += c; s3 += c*c;
      }
      float n = float((RADIUS + 1) * (RADIUS + 1)); float best = 1e9; vec3 col = vec3(0);
      m0/=n; s0=abs(s0/n-m0*m0); float v0=s0.r+s0.g+s0.b; if(v0<best){best=v0;col=m0;}
      m1/=n; s1=abs(s1/n-m1*m1); float v1=s1.r+s1.g+s1.b; if(v1<best){best=v1;col=m1;}
      m2/=n; s2=abs(s2/n-m2*m2); float v2=s2.r+s2.g+s2.b; if(v2<best){best=v2;col=m2;}
      m3/=n; s3=abs(s3/n-m3*m3); float v3=s3.r+s3.g+s3.b; if(v3<best){best=v3;col=m3;}
      // ink: luminance gradient of the painted result, drawn as a warm dark line
      float l = dot(col, vec3(.3,.59,.11));
      float lx = dot(tap(uv + vec2(2.,0.)*px) - tap(uv - vec2(2.,0.)*px), vec3(.3,.59,.11));
      float ly = dot(tap(uv + vec2(0.,2.)*px) - tap(uv - vec2(0.,2.)*px), vec3(.3,.59,.11));
      float e = smoothstep(.06, .30, length(vec2(lx, ly)));
      col = mix(col, col * vec3(.55, .42, .38), e * ink);
      // gouache: lift the shadows toward warm violet, slightly chalky highlights
      col = mix(col, col * 0.8 + vec3(.11,.085,.12) * (1. - l), .6);
      // paper
      float p = fbm(gl_FragCoord.xy * .7) * .6 + vnoise(gl_FragCoord.xy * 2.1) * .4;
      float fibre = vnoise(vec2(gl_FragCoord.x * .04, gl_FragCoord.y * 1.3));
      col *= 1. - paper * .16 * (1. - p) - paper * .04 * fibre;
      col += paper * .035 * (p - .5);
      gl_FragColor = vec4(col, 1.);
    }`,
};

// ---------------------------------------------------------------------------------------------

export async function createKit(opts) {
  const { scene, camera } = opts;
  const canvas = opts.canvas;
  const renderer = opts.renderer || new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
  const kit = new RenderKit(renderer, scene, camera, opts);
  await kit.init();
  return kit;
}

class RenderKit {
  constructor(renderer, scene, camera, opts) {
    this.renderer = renderer; this.scene = scene; this.camera = camera; this.opts = opts;
    this.presetName = opts.preset || 'photoreal-hero';
    this.s = { ...PRESETS[this.presetName], ...(opts.settings || {}) };
    this.off = new Set(opts.disable || []);               // effects switched off by hand (demo toggles)
    this.autoQuality = (opts.quality || 'auto') === 'auto';
    this.tier = this.autoQuality ? (opts.startTier || 'high') : opts.quality;
    this.time = 0; this._last = performance.now(); this._ema = 16; this._hold = 0;
    this.shafts = []; this.dust = []; this.onTier = opts.onTier || null;
    this.envTexture = null; this.probeTexture = null; this.envScale = opts.envScale ?? 1;   // dim the room's image-based light at night
  }

  async init() {
    const r = this.renderer;
    r.shadowMap.enabled = true;
    r.shadowMap.type = THREE.PCFSoftShadowMap;
    this.maxAniso = Math.min(8, r.capabilities.getMaxAnisotropy());
    if (this.opts.hdri) await this.loadHDRI(this.opts.hdri);
    this.rebuild();
  }

  async loadHDRI(url) {
    const tex = await new RGBELoader().loadAsync(url);
    tex.mapping = THREE.EquirectangularReflectionMapping;
    const pm = new THREE.PMREMGenerator(this.renderer);
    this.envTexture = pm.fromEquirectangular(tex).texture;     // prefiltered once, lighting costs nothing per frame
    tex.dispose(); pm.dispose();
    this._applyEnv();
  }

  // Bake a local reflection and ambient probe from the room itself (one bounce of "GI" for the price of one render).
  // Call once after the room is built and lit. Colour from the warm walls and wood then bleeds into every material.
  bakeProbe(position, { size = 256, mix = 1 } = {}) {
    const r = this.renderer, scene = this.scene;
    const rt = new THREE.WebGLCubeRenderTarget(size, { type: THREE.HalfFloatType, generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter });
    const cam = new THREE.CubeCamera(0.05, 60, rt); cam.position.copy(position); scene.add(cam);
    const hidden = []; scene.traverse(o => { if ((o.userData.noProbe || o.isPoints) && o.visible) { o.visible = false; hidden.push(o); } });
    const tm = r.toneMapping; r.toneMapping = THREE.NoToneMapping;
    cam.update(r, scene);
    r.toneMapping = tm; hidden.forEach(o => (o.visible = true)); scene.remove(cam);
    const pm = new THREE.PMREMGenerator(r);
    if (this.probeTexture) this.probeTexture.dispose();
    this.probeTexture = pm.fromCubemap(rt.texture).texture; pm.dispose(); rt.dispose();
    this.probeMix = mix; this._applyEnv();
  }

  _applyEnv() {
    const on = this.s.env && !this.off.has('env') && this._cfg().composer !== undefined;
    const use = this.probeTexture && !this.off.has('probe') ? this.probeTexture : this.envTexture;
    this.scene.environment = on ? use : null;
    this.scene.environmentIntensity = this.s.envIntensity * this.envScale;
  }

  _cfg() { return QUALITY[this.tier]; }
  enabled(name) { return !!this.s[name] && !this.off.has(name) && (this._cfg()[name] !== false); }

  set(name, value) { this.s[name] = value; this.rebuild(); }
  toggle(name, on) { if (on) this.off.delete(name); else this.off.add(name); this.rebuild(); }
  setPreset(name) { this.presetName = name; this.s = { ...PRESETS[name], ...(this.opts.settings || {}) }; this.rebuild(); }
  setQuality(q) {
    this.autoQuality = q === 'auto';
    if (!this.autoQuality) this.tier = q;
    this.rebuild();
  }
  setTone(name) { this.s.tone = name; this.rebuild(); }

  // (Re)configure renderer + composer from preset, quality tier and manual toggles.
  rebuild() {
    const r = this.renderer, cfg = this._cfg(), s = this.s;
    const tone = this.off.has('tone') ? 'none' : s.tone;
    r.toneMapping = TONE[tone] ?? THREE.NoToneMapping;
    r.toneMappingExposure = s.exposure;
    r.outputColorSpace = THREE.SRGBColorSpace;
    this.pixelRatio = Math.min(cfg.pixelRatio, window.devicePixelRatio || 1) * (this._prScale || 1);
    r.setPixelRatio(this.pixelRatio);
    this._applyEnv();
    this._applyShadows();

    // dispose the old composer
    if (this.composer) { this.composer.dispose?.(); this.composer = null; }
    this.passes = {};
    const wantPost = cfg.composer && (this.enabled('ao') || this.enabled('bloom') || this.enabled('grade') || this.enabled('painterly') || s.tone !== 'none');
    this.usePost = wantPost;
    const size = r.getSize(new THREE.Vector2());
    if (!this.usePost) { this.resize(size.x, size.y, true); return; }

    const rt = new THREE.WebGLRenderTarget(size.x * this.pixelRatio, size.y * this.pixelRatio, { type: THREE.HalfFloatType, samples: cfg.msaa });
    const c = this.composer = new EffectComposer(r, rt);
    c.setPixelRatio(this.pixelRatio);
    c.addPass(new RenderPass(this.scene, this.camera));

    if (this.enabled('ao')) {
      const p = this.passes.ao = new GTAOPass(this.scene, this.camera, size.x, size.y);
      p.updateGtaoMaterial({ radius: s.aoRadius, samples: cfg.aoSamples || 8, distanceExponent: 1.5, thickness: 1.2, scale: 1.0 });
      p.updatePdMaterial({ lumaPhi: 10, depthPhi: 2, normalPhi: 3, radius: 6, rings: 2, samples: 12 });
      p.blendIntensity = s.aoStrength;
      const orig = p.overrideVisibility.bind(p);                 // keep shafts, glass and glow quads out of the AO buffer
      p.overrideVisibility = () => { orig(); this.scene.traverse(o => { if (o.userData.noAO && o.visible) { p._visibilityCache.set(o, true); o.visible = false; } }); };
      c.addPass(p);
    }
    if (this.enabled('bloom')) {
      const p = this.passes.bloom = new UnrealBloomPass(new THREE.Vector2(size.x / 2, size.y / 2), s.bloomStrength, s.bloomRadius, s.bloomThreshold);
      c.addPass(p);
    }
    c.addPass(new OutputPass());
    if (cfg.smaa && !cfg.msaa) c.addPass(new SMAAPass(size.x * this.pixelRatio, size.y * this.pixelRatio));
    if (s.tiltShift > 0 && !this.off.has('tiltShift')) {
      const p = this.passes.tilt = new ShaderPass(TiltShiftShader); p.uniforms.amount.value = s.tiltShift; c.addPass(p);
    }
    if (this.enabled('painterly')) {
      const p = this.passes.paint = new ShaderPass(PainterlyShader);
      p.material.defines.RADIUS = cfg.pixelRatio >= 1.5 ? Math.max(3, s.paintRadius | 0) : (s.paintRadius | 0) || 3;
      p.uniforms.wobble.value = s.paintWobble; p.uniforms.paper.value = s.paintPaper; p.uniforms.ink.value = s.paintInk;
      c.addPass(p);
    }
    if (this.enabled('grade')) {
      const p = this.passes.grade = new ShaderPass(GradeShader);
      const u = p.uniforms; u.vignette.value = s.vignette; u.grain.value = s.grain; u.saturation.value = s.saturation;
      u.contrast.value = s.contrast; u.chroma.value = s.chroma;
      u.shadowTint.value.set(...s.shadowTint); u.highlightTint.value.set(...s.highlightTint);
      c.addPass(p);
    }
    this.resize(size.x, size.y, true);
  }

  _applyShadows() {
    const cfg = this._cfg(), s = this.s;
    this.scene.traverse(o => {
      if (o.isLight && o.shadow && o.castShadow) {
        const m = Math.min(cfg.shadowMap, o.userData.shadowMax || cfg.shadowMap);
        if (o.shadow.mapSize.x !== m) { o.shadow.mapSize.set(m, m); o.shadow.map?.dispose(); o.shadow.map = null; }
        o.shadow.radius = s.shadowRadius; o.shadow.blurSamples = s.shadowBlurSamples;
      }
    });
  }

  resize(w, h, internal) {
    if (!internal) this.renderer.setSize(w, h, false);
    const size = this.renderer.getSize(new THREE.Vector2());
    this.size = size;
    if (this.composer) {
      this.composer.setPixelRatio(this.pixelRatio);
      this.composer.setSize(size.x, size.y);
      const px = this.pixelRatio;
      for (const k of ['grade', 'tilt', 'paint']) this.passes[k]?.uniforms.resolution?.value.set(size.x * px, size.y * px);
    }
  }

  render() {
    const now = performance.now(), dt = Math.min(0.1, (now - this._last) / 1000); this._last = now;
    this.time += dt;
    for (const sh of this.shafts) sh.material.uniforms.time.value = this.time;
    for (const d of this.dust) d.material.uniforms.time.value = this.time;
    const t = this.time;
    if (this.passes.grade) this.passes.grade.uniforms.time.value = t;
    if (this.passes.paint) this.passes.paint.uniforms.time.value = t;
    if (this.usePost) this.composer.render(dt); else this.renderer.render(this.scene, this.camera);
    if (this.autoQuality) this._adapt(dt * 1000);
  }

  // Adaptive quality: first shrink the pixel ratio, then drop a tier. Climbs back up after a long calm spell.
  _adapt(ms) {
    this._ema += (ms - this._ema) * 0.08;
    this._hold += ms;
    if (this._hold < 1500) return;
    const i = TIER_ORDER.indexOf(this.tier);
    if (this._ema > 26) {
      this._hold = 0;
      if ((this._prScale || 1) > 0.7) { this._prScale = (this._prScale || 1) * 0.85; this.rebuild(); }
      else if (i > 0) { this.tier = TIER_ORDER[i - 1]; this._prScale = 1; this.rebuild(); this.onTier?.(this.tier); }
    } else if (this._ema < 11 && this._hold > 8000 && i < TIER_ORDER.length - 2) {  // never auto-climb to ultra
      this._hold = 0;
      if ((this._prScale || 1) < 1) { this._prScale = Math.min(1, (this._prScale || 1) / 0.85); this.rebuild(); }
      else { this.tier = TIER_ORDER[i + 1]; this.rebuild(); this.onTier?.(this.tier); }
    }
  }

  // --- Materials -----------------------------------------------------------------------------

  /** Full PBR from a folder with albedo/normal/rough(/ao).jpg. See MATERIAL_HINTS for sheen, clearcoat, metal. */
  loadPBR(base, name, o = {}) {
    this._texCache ||= new Map();
    const hint = { ...(MATERIAL_HINTS[name] || {}), ...o };
    const L = this._loader ||= new THREE.TextureLoader();
    const get = (file, srgb, onError) => {
      const key = `${base}${name}/${file}|${hint.repeat || 1}`;
      if (!this._texCache.has(key)) {
        const t = L.load(`${base}${name}/${file}`, undefined, undefined, onError);
        t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = this.maxAniso;
        t.colorSpace = srgb ? THREE.SRGBColorSpace : THREE.NoColorSpace;
        this._texCache.set(key, t);
      }
      const t = this._texCache.get(key); const rep = hint.repeat || [1, 1];
      Array.isArray(rep) ? t.repeat.set(rep[0], rep[1]) : t.repeat.set(rep, rep);
      return t;
    };
    const params = {
      map: get('albedo.jpg', true), normalMap: get('normal.jpg'), roughnessMap: get('rough.jpg'),
      roughness: hint.roughness ?? 1, metalness: hint.metalness ?? 0,
      normalScale: new THREE.Vector2(hint.normal ?? 1, hint.normal ?? 1), color: new THREE.Color(hint.tint ?? 0xffffff),
    };
    let m;
    // not every set ships an ao.jpg: if the file is missing, drop the aoMap instead of rendering black
    if (hint.hasAO !== false) params.aoMap = get('ao.jpg', false, () => { if (m) { m.aoMap = null; m.needsUpdate = true; } }), params.aoMapIntensity = hint.aoIntensity ?? 1;
    m = new THREE.MeshPhysicalMaterial(params);
    if (hint.sheen) { m.sheen = hint.sheen; m.sheenRoughness = hint.sheenRoughness ?? 0.5; m.sheenColor = new THREE.Color(hint.sheenColor ?? 0xffffff); }
    if (hint.clearcoat) { m.clearcoat = hint.clearcoat; m.clearcoatRoughness = hint.clearcoatRoughness ?? 0.15; }
    if (hint.anisotropy) m.anisotropy = hint.anisotropy;
    if (hint.antiTile !== false) antiTile(m, hint.antiTileScale ?? 0.35, hint.antiTileAmount ?? 0.18);
    return m;
  }

  /** Make an imported glTF look right: shadows, uv1 for baked AO, sharp filtering, env light instead of per-material hacks. */
  enhance(root, { cast = true, receive = true } = {}) {
    root.traverse(o => {
      if (!o.isMesh) return;
      o.castShadow = cast; o.receiveShadow = receive;
      ensureUV1(o.geometry);
      const mats = Array.isArray(o.material) ? o.material : [o.material];
      for (const m of mats) {
        for (const k of ['map', 'normalMap', 'roughnessMap', 'metalnessMap', 'aoMap', 'emissiveMap']) if (m[k]) m[k].anisotropy = this.maxAniso;
        if (m.aoMap && !o.geometry.attributes.uv1) o.geometry.setAttribute('uv1', o.geometry.attributes.uv);
        m.envMapIntensity = 1;
      }
    });
    return root;
  }

  // --- Cheap volumetrics ---------------------------------------------------------------------

  /**
   * A light shaft: an open pyramid from a window rectangle to a patch on the floor, additive, soft at the edges
   * and along its length, with slow drifting haze. One draw call, no ray marching.
   * from: Vector3 centre of the window, to: Vector3 centre of the sun patch, size: [w,h] of the window.
   */
  addShaft({ from, to, size = [1, 1.4], endScale = 1.1, color = 0xffd9a0, intensity = 0.35 }) {
    const [w, h] = size, dir = new THREE.Vector3().subVectors(to, from);
    const g = new THREE.BufferGeometry();
    const C = [[-1, -1], [1, -1], [1, 1], [-1, 1]];
    const pos = [], along = [], across = [], idx = [];
    for (let f = 0; f < 4; f++) {                         // four side faces; "across" fades each face to nothing at its edges
      const [ax, ay] = C[f], [bx, by] = C[(f + 1) % 4], base = pos.length / 3;
      for (const [z, sc] of [[0, 1], [1, endScale]]) for (const [x, y, u] of [[ax, ay, 0], [bx, by, 1]]) {
        pos.push(x * w / 2 * sc, y * h / 2 * sc, z); along.push(z); across.push(u);
      }
      idx.push(base, base + 1, base + 3, base, base + 3, base + 2);
    }
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('along', new THREE.Float32BufferAttribute(along, 1));
    g.setAttribute('across', new THREE.Float32BufferAttribute(across, 1)); g.setIndex(idx);
    const mat = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
      uniforms: { time: { value: 0 }, color: { value: new THREE.Color(color) }, intensity: { value: intensity } },
      vertexShader: /* glsl */`attribute float along; attribute float across; varying float vA; varying float vX; varying vec3 vW;
        void main(){ vA = along; vX = across; vec4 w = modelMatrix * vec4(position, 1.); vW = w.xyz; gl_Position = projectionMatrix * viewMatrix * w; }`,
      fragmentShader: /* glsl */`uniform vec3 color; uniform float time, intensity; varying float vA; varying float vX; varying vec3 vW;
        ${NOISE}
        void main(){
          float len = smoothstep(0., .08, vA) * (1. - smoothstep(.35, .85, vA));
          vec3 dx = dFdx(vW), dy = dFdy(vW); vec3 n = normalize(cross(dx, dy));
          float face = abs(dot(n, normalize(cameraPosition - vW)));
          float soft = pow(sin(3.14159 * clamp(vX, 0., 1.)), 1.3);
          float haze = .6 + .6 * fbm(vW.xz * 1.3 + vW.y * .8 + time * .05);
          gl_FragColor = vec4(color * intensity * len * haze * soft * (.35 + .65 * pow(face, 2.)), 1.);
        }`,
    });
    const m = new THREE.Mesh(g, mat); m.userData.noAO = true; m.userData.noProbe = true; m.renderOrder = 5; m.frustumCulled = false;
    m.position.copy(from); m.lookAt(to); m.scale.z = dir.length();
    this.scene.add(m); this.shafts.push(m); return m;
  }

  /** Drifting dust motes that glow when they cross a shaft. axis = {from,to,radius}. */
  addDust({ box, count = 500, axis, color = 0xffe2b0, size = 2.2 }) {
    const g = new THREE.BufferGeometry(), p = new Float32Array(count * 3), s = new Float32Array(count * 2);
    for (let i = 0; i < count; i++) {
      p[i * 3] = box.min.x + Math.random() * (box.max.x - box.min.x); p[i * 3 + 1] = box.min.y + Math.random() * (box.max.y - box.min.y);
      p[i * 3 + 2] = box.min.z + Math.random() * (box.max.z - box.min.z); s[i * 2] = Math.random() * 6.28; s[i * 2 + 1] = .5 + Math.random();
    }
    g.setAttribute('position', new THREE.BufferAttribute(p, 3)); g.setAttribute('seed', new THREE.BufferAttribute(s, 2));
    const mat = new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
      uniforms: { time: { value: 0 }, color: { value: new THREE.Color(color) }, size: { value: size }, a: { value: axis.from }, b: { value: axis.to }, rad: { value: axis.radius || 0.8 }, scale: { value: 700 } },
      vertexShader: /* glsl */`attribute vec2 seed; uniform float time, size, rad, scale; uniform vec3 a, b; varying float vL;
        void main(){ vec3 p = position + vec3(sin(time*.15+seed.x), sin(time*.11+seed.x*1.7)*.6 - time*.01*seed.y, cos(time*.13+seed.x*.7))*.35;
          vec3 ab = b - a; float t = clamp(dot(p - a, ab) / dot(ab, ab), 0., 1.); float d = length(p - (a + ab * t));
          vL = exp(-d*d / (rad*rad)) * (.25 + .75 * smoothstep(0.,.1,t)*(1.-smoothstep(.6,1.,t))) + .03;
          vec4 mv = modelViewMatrix * vec4(p, 1.); gl_PointSize = size * seed.y * scale / -mv.z; gl_Position = projectionMatrix * mv; }`,
      fragmentShader: /* glsl */`uniform vec3 color; varying float vL; void main(){ float d = length(gl_PointCoord - .5); float a = smoothstep(.5, 0., d); gl_FragColor = vec4(color * vL * a, 1.); }`,
    });
    const pts = new THREE.Points(g, mat); pts.frustumCulled = false; this.scene.add(pts); this.dust.push(pts);
    const upd = () => { mat.uniforms.scale.value = this.renderer.domElement.height / (2 * Math.tan(THREE.MathUtils.degToRad(this.camera.fov) / 2)) / 500; };
    upd(); pts.onBeforeRender = upd; return pts;
  }

  /** Wear and stains: project a texture onto a surface. Cheap, one draw call each, reads as lived-in. */
  addDecal(mesh, texture, { position, normal = new THREE.Vector3(0, 1, 0), size = 0.5, opacity = 0.6, color = 0xffffff, angle = 0 }) {
    const o = new THREE.Euler().setFromQuaternion(new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 0, 1), normal));
    o.z = angle;
    const geo = new DecalGeometry(mesh, position, o, new THREE.Vector3(size, size, size));
    const mat = new THREE.MeshStandardMaterial({ map: texture, transparent: true, opacity, color, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4, roughness: 1 });
    const d = new THREE.Mesh(geo, mat); d.receiveShadow = true; d.renderOrder = 2; this.scene.add(d); return d;
  }

  /** Soft candle or lamp light with a believable flicker. Returns update(t). Keep the light count under ~6. */
  flicker(light, { base = light.intensity, amount = 0.25, speed = 7 } = {}) {
    const seed = Math.random() * 100;
    return (t = this.time) => { light.intensity = base * (1 + amount * (Math.sin(t * speed + seed) * .5 + Math.sin(t * speed * 2.3 + seed * 3.1) * .3 + Math.sin(t * speed * .37 + seed) * .2)); };
  }

  dispose() { this.composer?.dispose?.(); }
}

// Per-material extras the pre-made photo sets want (applied by name in loadPBR).
export const MATERIAL_HINTS = {
  cedar_rafter: { hasAO: false }, oak: { hasAO: false },
  linen: { sheen: 1, sheenRoughness: 0.6, sheenColor: 0xfff2e0, hasAO: false },
  rough_linen: { sheen: 1, sheenRoughness: 0.6, sheenColor: 0xfff2e0 },
  moss_velvet: { sheen: 1, sheenRoughness: 0.35, sheenColor: 0xb8d8a0 },
  rose_damask: { sheen: 0.7, sheenRoughness: 0.5, sheenColor: 0xffc0c8 },
  lacquered_cherry_wood: { clearcoat: 0.8, clearcoatRoughness: 0.12 },
  rosewood_veneer1: { clearcoat: 0.5, clearcoatRoughness: 0.2 },
  walnut_veneer: { clearcoat: 0.4, clearcoatRoughness: 0.25 },
  brass_aged: { metalness: 1, roughness: 0.8, anisotropy: 0.6 },
  copper_hammered: { metalness: 1, roughness: 0.8 },
  cast_iron: { metalness: 1, roughness: 0.9 },
  leather_red_02: { clearcoat: 0.25, clearcoatRoughness: 0.4 },
  brown_leather: { clearcoat: 0.2, clearcoatRoughness: 0.45 },
};

function ensureUV1(geometry) {
  if (geometry.attributes.uv && !geometry.attributes.uv1) geometry.setAttribute('uv1', geometry.attributes.uv);
}
export { ensureUV1 };

// Break up visible tiling: low-frequency world-space noise nudges albedo and roughness so a 1024px texture
// repeated ten times stops looking like wallpaper. Costs a few ALU ops, no extra textures.
export function antiTile(material, scale = 0.35, amount = 0.18) {
  material.onBeforeCompile = shader => {
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', '#include <common>\nvarying vec3 vKitW;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\n{ vec4 kw = vec4(transformed, 1.);\n#ifdef USE_INSTANCING\nkw = instanceMatrix * kw;\n#endif\nvKitW = (modelMatrix * kw).xyz; }');
    shader.fragmentShader = shader.fragmentShader
      .replace('#include <common>', `#include <common>\nvarying vec3 vKitW;\nfloat kh(vec3 p){ p = fract(p*0.3183099+.1); p*=17.; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
        float kn(vec3 x){ vec3 i=floor(x), f=fract(x); f=f*f*(3.-2.*f);
          return mix(mix(mix(kh(i),kh(i+vec3(1,0,0)),f.x),mix(kh(i+vec3(0,1,0)),kh(i+vec3(1,1,0)),f.x),f.y),
                     mix(mix(kh(i+vec3(0,0,1)),kh(i+vec3(1,0,1)),f.x),mix(kh(i+vec3(0,1,1)),kh(i+vec3(1,1,1)),f.x),f.y),f.z); }`)
      .replace('#include <map_fragment>', `#include <map_fragment>\n{ float kv = kn(vKitW * ${scale.toFixed(3)} * 3.) * .65 + kn(vKitW * ${scale.toFixed(3)} * 9.) * .35;
        diffuseColor.rgb *= 1. + (kv - .5) * ${(amount * 2).toFixed(3)}; }`)
      .replace('#include <roughnessmap_fragment>', `#include <roughnessmap_fragment>\nroughnessFactor = clamp(roughnessFactor + (kn(vKitW * ${scale.toFixed(3)} * 5. + 3.) - .5) * ${(amount * 1.4).toFixed(3)}, .05, 1.);`);
  };
  material.customProgramCacheKey = () => `antitile${scale}_${amount}`;
  return material;
}
