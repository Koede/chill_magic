// Loads three.js (as modules), the shared render kit and soundscape kit, then the engine and the room script named in
// <script type="module" src="../halls/boot.js" data-room="room.js">.
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { createKit } from '../shared/render-kit.js';
import { Soundscape } from '../shared/soundscape.js';

// The room scripts were tuned against r128's legacy light units; modern three wants candela, which is pi times dimmer for the same number.
const HK_AMB = +(new URLSearchParams(location.search).get('hk') || 4), PI = +(new URLSearchParams(location.search).get("lk") || 1.6), T2 = Object.assign({}, THREE, { GLTFLoader });
for (const k of ['PointLight', 'SpotLight', 'DirectionalLight', 'HemisphereLight', 'AmbientLight']) {
  const Base = THREE[k];
  T2[k] = class extends Base {
    constructor(...a) { super(...a); let v = this.intensity; delete this.intensity; Object.defineProperty(this, 'intensity', { get: () => v * (k === 'HemisphereLight' || k === 'AmbientLight' ? HK_AMB : PI), set: x => { v = x; }, configurable: true, enumerable: true }); }
  };
}
window.THREE = T2;
window.HALLS_KIT = { createKit, Soundscape };
const room = document.querySelector('script[data-room]').dataset.room;
await import('./common.js');
await import(new URL(room, location.href).href);
