/* Trial loader: runs the classic tower rooms on three r170 so the shared render kit can be tried.
 * Page: <script type="importmap">{three, three/addons/}</script><script type="module" src="../towers/three170.js" data-room="observatory" data-preset="painterly">
 * Compat shims: encoding -> colorSpace, legacy light units (x PI), module namespace copied so it can be extended. */
import * as M from 'three';
const T = { ...M };
T.sRGBEncoding = M.SRGBColorSpace; T.LinearEncoding = M.LinearSRGBColorSpace;
Object.defineProperty(M.Texture.prototype, 'encoding', { configurable: true, get() { return this.colorSpace; }, set(v) { this.colorSpace = v === M.SRGBColorSpace || v === 3001 ? M.SRGBColorSpace : M.NoColorSpace; } });
const PI = Math.PI;
// lights: legacy intensity units, so every room's numbers keep their meaning
['DirectionalLight', 'HemisphereLight', 'PointLight', 'SpotLight', 'AmbientLight'].forEach(n => {
  const O = M[n];
  T[n] = class extends O { constructor(...a) { super(...a); let v = this.intensity * PI; Object.defineProperty(this, 'intensity', { configurable: true, enumerable: true, get: () => v, set: x => { v = x * PI; } }); if ((n === 'PointLight' || n === 'SpotLight') && a[3] === undefined) this.decay = 1; } };
});
window.THREE = T;
const sc = document.querySelector('script[data-room]');
const room = sc.dataset.room, preset = sc.dataset.preset || 'none';
const load = src => new Promise((ok, no) => { const s = document.createElement('script'); s.src = src; s.onload = ok; s.onerror = no; document.body.appendChild(s); });
await load('../towers/kit.js');
await load('../towers/' + room + '.js');
if (preset !== 'none') {
  const { createKit } = await import('../shared/render-kit.js');
  const ctx = window.__room.ctx, g = ctx;
  const kit = await createKit({ renderer: g.renderer, scene: g.scene, camera: g.camera, preset, quality: 'medium' });
  ctx.rk = kit; window.__rk = kit; kit.resize(innerWidth, innerHeight);
}
