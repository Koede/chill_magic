/* Puts three 0.170 behind the r128-style engine: window.THREE shim, then the classic scripts in order. */
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
const T = Object.assign({}, THREE, { GLTFLoader, sRGBEncoding: 3001, LinearEncoding: 3000 });
// old code sets texture.encoding = sRGBEncoding; map it to colorSpace
Object.defineProperty(THREE.Texture.prototype, 'encoding', { configurable: true, get() { return this.colorSpace === 'srgb' ? 3001 : 3000; }, set(v) { this.colorSpace = v === 3001 ? 'srgb' : ''; } });
window.THREE = T;
const room = new URL(import.meta.url).searchParams.get('room');
const load = src => new Promise((res, rej) => { const s = document.createElement('script'); s.src = src; s.onload = res; s.onerror = () => rej(new Error('load ' + src)); document.body.appendChild(s); });
for (const f of ['../shared/cozy-core.js', '../shared/cozy-props.js', room]) await load(new URL(f, location.href.replace(/[?#].*/, '')).href);
