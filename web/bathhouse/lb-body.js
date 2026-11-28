// Lantern Bath module BODY: the player's own arms, legs and linen bathing wrap (LB.you), first-person hands, the towels you wear,
// and what you hold. LB.you.joints are world points updated every frame for WATER and SCENE.
// SKELETON STUB: joints follow the pose tables (no smoothing), a plain wrap and two knees stand in for the instanced body.
(function () { 'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
LB.modules.body = function (LB) {
  const E = LB.E, T = LB.T, PI = Math.PI, you = LB.you, P = LB.P, sc = LB.sc;
  LB.ownDeep(you); LB.probeHide.push(you);
  const inner = new T.Group(); you.add(inner);      // the 'hidden' pose hides this; you.visible stays for the pipe ritual's toggle
  const NAMES = ['head', 'chest', 'shoulderL', 'shoulderR', 'elbowL', 'elbowR', 'wristL', 'wristR', 'handL', 'handR', 'hipL', 'hipR', 'kneeL', 'kneeR', 'ankleL', 'ankleR', 'toeL', 'toeR'];
  you.joints = {}; for (const n of NAMES) you.joints[n] = new T.Vector3();
  you.radius = { arm: 0.035, shin: 0.045, foot: 0.05 }; you.wet = 0; you.pose = 'tubRest';
  // local joint targets: [x for the left side (s = +1), y, z]; the right side mirrors x
  const L = (x, y, z) => [x, y, z];
  const TORSO = { shoulder: L(0.19, 0.58, -0.02), hip: L(0.10, 0.08, 0.02), chest: L(0, 0.42, 0), head: L(0, 0.86, -0.02) };
  const POSES = {
    tubRest: { elbow: L(.25, .34, .08), wrist: L(.16, .19, .30), knee: L(.12, .06, .42), ankle: L(.13, -.37, .50), toe: L(.14, -.43, .68) },
    stand: { elbow: L(.22, 1.10, 0), wrist: L(.24, .85, .05), knee: L(.10, .48, .04), ankle: L(.11, .07, 0), toe: L(.12, .02, .18) },
    settee: { elbow: L(.22, .34, .10), wrist: L(.10, .14, .28), knee: L(.11, .10, .40), ankle: L(.12, -.35, .44), toe: L(.13, -.40, .60) },
  };
  for (const k of ['tubArmL', 'tubArmR', 'tubArms', 'tubLean', 'tubFeet', 'tubKick']) POSES[k] = POSES.tubRest;
  for (const k of ['setteeReach', 'setteeCup']) POSES[k] = POSES.settee;
  const skin = new T.MeshStandardMaterial({ color: 0xd9a98a, roughness: 0.6, emissive: 0x3a1a12, emissiveIntensity: 0.12 });
  const linen = E.mat('rough_linen', { size: 0.5, ao: true, c: 0xefe6d4 });
  const wrap = new T.Mesh(new T.CylinderGeometry(0.17, 0.2, 0.5, 18), linen); wrap.scale.set(1.15, 1, 0.8); wrap.position.set(0, 0.28, 0); wrap.castShadow = false; inner.add(wrap);
  const knees = []; for (const s of [1, -1]) { const k = new T.Mesh(new T.SphereGeometry(0.06, 12, 10), skin); k.castShadow = false; inner.add(k); knees.push([k, s]); }
  const towelM = new T.MeshStandardMaterial({ color: 0x9fb89a, roughness: 1, side: T.DoubleSide });
  const towelW = new T.Mesh(new T.CylinderGeometry(0.22, 0.22, 0.95, 18, 1, true), towelM); towelW.scale.set(1.15, 1, 0.85); towelW.visible = false; you.add(towelW);
  const drapeM = new T.MeshStandardMaterial({ color: 0xe2bcb2, roughness: 1, side: T.DoubleSide });
  const drape = new T.Mesh(new T.CylinderGeometry(0.25, 0.25, 0.15, 18, 1, true), drapeM); drape.visible = false; you.add(drape);
  const hands = { L: null, R: null }, held = { name: null };
  const sv = new T.Vector3();

  LB.bodyPose = (name, dur) => { you.pose = name; inner.visible = name !== 'hidden'; };
  LB.bodyHand = (side, target, opts) => { hands[side === 'L' ? 'L' : 'R'] = target || null; };
  LB.youHold = (name, side) => {
    if (held.name && LB.prop[held.name]) { LB.prop[held.name].holder = null; LB.prop[held.name].hand = null; }
    held.name = name && LB.prop[name] ? name : null;
    if (held.name) { const pr = LB.prop[held.name]; pr.holder = 'you'; pr.hand = side || 'both'; }
  };
  LB.towel = (on, which) => { if ((which || 'wrap') === 'wrap') towelW.visible = !!on; else drape.visible = !!on; };

  return {
    update(dt) {
      const a = LB.anchors && LB.anchors[sc.anchor];
      const seated = sc.on && (sc.anchor === 'tub' || sc.anchor === 'settee') && you.pose !== 'stand' && you.pose !== 'hidden';
      if (seated) you.position.set(sc.seat.x, sc.anchor === 'settee' ? 0.44 : (a ? a.ground : -0.46), sc.seat.z);
      else you.position.set(P.x, P.y, P.z);
      you.rotation.y = (seated ? sc.seat.yaw : P.yaw) - PI;
      you.updateMatrixWorld(true);
      const p = POSES[you.pose] || POSES.tubRest, J = you.joints;
      // local frame: +x the player's left, +z ahead. LB.you faces +z locally because rotation.y = yaw - PI.
      const set = (v, q, s) => you.localToWorld(v.set(q[0] * s, q[1], q[2]));
      set(J.head, TORSO.head, 1); set(J.chest, TORSO.chest, 1);
      for (const [s, k] of [[1, 'L'], [-1, 'R']]) { set(J['shoulder' + k], TORSO.shoulder, s); set(J['hip' + k], TORSO.hip, s); set(J['elbow' + k], p.elbow, s); set(J['wrist' + k], p.wrist, s);
        J['hand' + k].copy(J['wrist' + k]); set(J['knee' + k], p.knee, s); set(J['ankle' + k], p.ankle, s); set(J['toe' + k], p.toe, s); }
      for (const [m, s] of knees) m.position.set(p.knee[0] * s, p.knee[1], p.knee[2]);
      towelW.position.set(0, sc.anchor === 'settee' ? 0.2 : 0.92, 0); drape.position.set(0, 1.37, 0);
      if (held.name) { const pr = LB.prop[held.name]; if (pr && pr.holder === 'you') { pr.obj.visible = true; you.localToWorld(pr.obj.position.set(0, 0.40, 0.32)); } else held.name = null; }
    },
    onMood() {},
    dispose() {},
  };
};
})();
