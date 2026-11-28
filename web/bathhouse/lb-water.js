// Lantern Bath module WATER: the water surface, caustics, pours (lion, basins, vessels), ripples, splashes, droplets, foam on the
// water and on you, air bubbles that wobble and pop, steam.
// SKELETON STUB: a flat translucent surface, a straight lion stream, steam particles; everything else is bookkeeping only.
(function () { 'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
LB.modules.water = function (LB) {
  const E = LB.E, T = LB.T, PI = Math.PI, G = LB.groups.water;
  LB.ownDeep(G);
  const Y = LB.waterY !== undefined ? LB.waterY : -0.12;
  const open = (LB.tub && LB.tub.open) || [[2.00, 1.80], [2.80, 1.80], [2.80, 1.30], [3.60, 1.30], [3.60, 1.80], [4.40, 1.80], [4.40, 4.50], [2.00, 4.50]];
  const sh = new T.Shape(); open.forEach(([x, z], i) => i ? sh.lineTo(x, -z) : sh.moveTo(x, -z));
  const mat = new T.MeshStandardMaterial({ color: 0x63a6a0, roughness: 0.04, transparent: true, opacity: 0.8, depthWrite: false, envMapIntensity: 1.6 });
  const surf = new T.Mesh(new T.ShapeGeometry(sh, 8).rotateX(-PI / 2), mat); surf.position.y = Y; surf.renderOrder = 3; G.add(surf); LB.probeHide.push(surf);
  // the lion's stream: a straight placeholder from mouth to impact
  const streamM = new T.MeshStandardMaterial({ color: 0xcfe6f2, roughness: 0.05, transparent: true, opacity: 0.6, depthWrite: false });
  const stream = new T.Mesh(new T.CylinderGeometry(0.018, 0.022, 1, 8, 1, true), streamM); stream.visible = false; stream.renderOrder = 4; G.add(stream); LB.probeHide.push(stream);
  { const m = LB.lion ? LB.lion.mouth : new T.Vector3(3.2, 0.28, 4.38), i = LB.lion ? LB.lion.impact : new T.Vector3(3.2, -0.12, 4.16), d = i.clone().sub(m);
    stream.position.copy(m).addScaledVector(d, 0.5); stream.scale.y = d.length(); stream.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), d.normalize()); }
  const steam = E.particles({ count: 60, size: 1.4, opacity: 0.12, region: [2.0, 4.4, -0.10, 2.4, 1.3, 4.5], speed: 0.07 }); steam.pts.renderOrder = 4; LB.probeHide.push(steam.pts);
  let steamLevel = 1, moodSteam = 1;
  const pours = {}, lathered = {};
  const keyOf = from => typeof from === 'string' ? from : (from && from.uuid) || 'vessel';

  LB.water = { y: Y, mesh: surf, foamLevel: 0, popped: 0, bubbles: null, foam: null,
    ripple() {}, float(obj, x, z) { if (obj) obj.position.set(x, Y + 0.01, z); }, unfloat() {}, popNear() { return false; } };
  LB.pour = (on, from, opts) => { const k = keyOf(from); pours[k] = !!on; if (k === 'lion') stream.visible = !!on;
    const pos = from === 'lion' ? (LB.lion && LB.lion.mouth) : (from && from.isObject3D ? from.getWorldPosition(new T.Vector3()) : null);
    LB.snd.pour(k, !!on, (opts && opts.rate !== undefined) ? opts.rate : 0.5, pos || undefined); };
  LB.lather = (part, on, amount) => { lathered[part] = on ? (amount === undefined ? 1 : amount) : 0; };
  LB.blow = () => {};
  LB.splash = (x, z, size) => { LB.water.ripple(x, z, 0.5); LB.snd.splash(0.3 * (size || 1), undefined, (size || 1) > 1.2); };
  LB.steam = level => { steamLevel = LB.clamp(level, 0, 2); };

  return {
    update(dt) {
      const w = LB.water; w.foamLevel = Math.max(0, w.foamLevel - 0.01 * dt);
      steam.amount = moodSteam * steamLevel;
    },
    onMood(name, mood) { moodSteam = mood && mood.steam !== undefined ? mood.steam : 1; },
    dispose() { if (steam.pts.parent) steam.pts.parent.remove(steam.pts); steam.pts.geometry.dispose(); steam.m.dispose(); },
  };
};
})();
