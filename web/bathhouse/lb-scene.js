// Lantern Bath module SCENE: the wash itself. Step table, next() / sit() / standUp() / basin(), say() and look(), the camera while
// seated, ensure() so any step can be jumped to, every E.use1 except the hatch, the line tables, the helper hook, the pipe hook,
// the small discoveries, and window.__bathhouse.
// Choreography: CONTRACT.md section 5. Every step has an Elenwë part and an optional second-attendant part (Wynn by default), so the
// wash runs complete with Elenwë alone. Hard limits (OVERHAUL-BRIEF.md): neutral camera (hands, water, foam, the tub, the room), the
// companions stay at the player's sides, nothing sexual in any line, pose or framing.
(function () { 'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
LB.modules.scene = function (LB) {
  const E = LB.E, T = LB.T, P = LB.P, sc = LB.sc, V = LB.V, PI = Math.PI, G = LB.groups.scene, FOLK = LB.FOLK;
  LB.ownDeep(G);
  const EL = 'elenwe', S = () => LB.role('second');
  const invisible = new T.MeshBasicMaterial({ visible: false }); LB.own(invisible);
  const hitBox = (w, h, d, x, y, z, parent) => { const m = new T.Mesh(new T.BoxGeometry(w, h, d), invisible); m.position.set(x, y, z); (parent || G).add(m); return m; };
  const UPV = new T.Vector3(0, 1, 0), DOWNV = new T.Vector3(0, -1, 0);
  const FB_ANCHORS = { tub: { x: 3.20, z: 1.54, yaw: PI, ground: -0.46, eye: 0.84 }, basin: { x: 0.95, z: 2.85, yaw: PI / 2, ground: 0, eye: 1.62 }, towel: { x: 1.55, z: 3.30, yaw: PI / 2, ground: 0, eye: 1.62 },
    mirror: { x: 0.95, z: 3.50, yaw: PI / 2, ground: 0, eye: 1.62 }, settee: { x: 3.20, z: 5.95, yaw: PI, ground: 0, eye: 1.24 }, stand: { x: 2.35, z: 5.70, yaw: PI / 2, ground: 0, eye: 1.62 }, out: { x: 1.55, z: 3.30, yaw: PI / 2, ground: 0, eye: 1.62 } };
  const A = k => (LB.anchors && LB.anchors[k]) || FB_ANCHORS[k];
  const path = k => (LB.paths && LB.paths[k]) || [];
  const col = k => (LB.colliders && LB.colliders[k]) || { on: true };
  const ground = (x, z) => LB.ground ? LB.ground(x, z) : 0;
  const prop = n => LB.prop[n] || null, lip = n => prop(n) && prop(n).lip;

  // ------------------------------------------------------------ lines (Elenwë's tables; the second attendant's come from LB.secondLines / BATH_SECOND_LINES)
  const EL_LINES = {
    basin: ['Hands and face first, dear. The tub is for soaking, not for whatever you carried up the stairs.', 'Cup your hands. The left tap is warm; the right tap is a liar.', '[soft laugh] You splash like a duckling. Pat, do not scrub.'],
    sit: ['Mind the steps, dear. One, two, three, and sit. The ledge is warm; I checked.', 'Down you go, slowly. The marble is honest but slippery.', '[soft laugh] Into the warm. I shall take the rim, as ever.'],
    warmWashed: ['You washed your hands first. [soft laugh] Somebody read the rules.'],
    warm: ['Lean back, dear. I am waking the lion. He grumbles first, then he pours.', 'Warm water down your shoulders. Tell me if it is too hot, and I shall pretend not to hear.', 'Eyes on the window. Rain out there, warm in here. That is the whole arrangement.'],
    hair: ['Rosemary soap. Hold still, or you will be wearing it as a hat.', '[soft laugh] Too late. It is a hat now. A tall one, very distinguished.', 'There is a quill behind your ear. There is always a quill. I shall put it with the others.'],
    arms: ['Arm on the rim, dear. Ink, candle wax, and is that jam? Do not explain.', 'Wrist to elbow and back. I learned on chandelier chains. You complain far less.', 'Scholar\'s wrists. All quill and no gardening. I approve, mostly.'],
    armsSolo: ['One arm at a time. I have only the two hands, and one of them is holding me up.'],
    back: ['Lean forward. Shoulders down. You carry half the castle up there, and none of it is yours tonight.', 'Long strokes, the way you would brush a horse. A very well-read horse.', '[soft laugh] You sighed. That is the noise I was waiting for.'],
    backSolo: ['[soft laugh] A palmful of foam and one little puff. I learned that before this castle had a roof.'],
    // the closer, playful beats of the scrub (creator: "more intimate and fun", close not sexual)
    hairClose: ['Small circles. Someone did this for me, long ago. Now it is your turn. Hush.', '[hums] Close your eyes. Nobody has ever hurried in this tub, and you shall not be the first.', 'There. You have gone all soft and sleepy. That is the whole point, dear.'],
    playHair: ['[laughs] You blew bubbles at me. I am wearing them now. I hope you are proud.', '[soft laugh] Oh, very mature. Do it again; that one had a rainbow in it.'],
    armsFingers: ['One finger, two, three... all ten present. You may keep them.', 'Your palm says long life and far too much tea. I read hands, you know. Badly.'],
    playArms: ['Oh. [soft laugh] Hello to you too. Now let go; that hand still has jam on it.', '[soft laugh] You squeezed back. I shall pretend that was gratitude and not slippery fingers.'],
    backWrite: ['Hold still. I am writing something on your back with one finger. Guess what it is.', 'Hold still, I am drawing on you. No peeking over your shoulder. Guess.'],
    playBack: ['[soft laugh] Wrong. It was a heart. It is always a heart. You never guess right.', '[laughs] A teapot? It was a heart, you philistine. Hold still, I shall draw another.'],
    backNoGuess: ['You did not even guess. [soft laugh] It was a heart, dear. It is always a heart.'],
    backPat: ['Pat, pat. Done. You may sit up and be a person again.', 'There. Two pats means finished. Three means I am fond of you. [soft laugh] Pat.'],
    playFeet: ['[laughs] Ten little hermits, all waving at me. Hello, hermits. Back in your shells.', '[laughs] Stop wiggling! I cannot brush a moving target, dear.'],
    feetBack: ['[soft laugh] And one back for you. Fair is fair.', '[laughs] There. Now we are both damp and nobody is sorry.'],
    playRinse: ['[gasps] You little... [laughs] That is war, dear. Very small, very warm war.', '[gasps] Right in the ear! [laughs] Oh, you asked for this.'],
    feet: ['Heels on the brass rail. Yes, it tickles. That is the brush, not me.', 'Toes out of the bubbles. They look like ten little hermits.', 'Hold still, you wriggling eel. It tickles because it is working.'],
    feetKick: ['[laughs] You splashed Bartholomew. He will sulk about it all week.', '[laughs] You kicked. I shall take that as a review.'],
    rinse: ['Eyes shut. On three. I never reach three, so brace at two.', 'There goes the foam. And the jam. And whatever that was.', 'Clean as a polished bell, dear.'],
    towel: ['Up the steps, the second one is slippery. Arms in. There: a very clean parcel.', 'Warm off the rail. I checked it with my elbow, the proper way.', 'Do not drip on the good marble, dear. It sulks worse than the lion.'],
    towelSolo: ['And a small one for your shoulders. There. Very scholarly.'],
    mirror: ['Go on, wipe a window in it. Everyone does. The mirror expects it.', 'There you are. Pink, damp, and much improved.', '[soft laugh] A tall blur with tea on her mind. That is me. The towel is you.'],
    tea: ['Feet up. Barley tea and honey. Drink it while it is too hot; that is the rule.', 'You sat, you soaked, you only kicked me once. Very well done.', 'Listen: rain, the lion dripping, the stove ticking. Best sound in the castle.'],
    pipe: ['Your pipe, dear. Moonmint and starflower, the blend that smokes in little lilac rings. Mind the towel.'],
    pipeCough: ['[coughs] ...Every time. [laughs] Do not look at me like that. Take it back, it is yours.'],
    finish: ['Clean, warm, and full of tea. My work in this world is nearly done.', '[soft laugh] There. Pink, sleepy and smelling of rosemary. Same time next week, dear.'],
    early: ['Out already? [soft laugh] The water will keep. So shall I.', 'Running off half-soaped? [soft laugh] Very well. The lion will wait up for you.'],
    chat: ['The lanterns have been lit an hour. I was beginning to think you preferred being dusty.', 'Yes, a bathing costume. Sensible, green, and older than the plumbing.', 'I found this room because the wall hiccupped. I have never told the Headmaster. Neither will you.'],
  };
  const cnt = {};
  const pick = (arr, key) => { if (!arr || !arr.length) return null; const n = cnt[key] || 0; cnt[key] = n + 1; return arr[(LB.visits + n) % arr.length]; };
  const eLine = key => pick(EL_LINES[key], 'e:' + key);
  const linesOf = id => (LB.secondLines && LB.secondLines[id]) || (window.BATH_SECOND_LINES || {})[id] || null;
  const sLineFor = (id, key) => { const tab = id && linesOf(id); return tab ? pick(tab[key], id + ':' + key) : null; };
  const sLine = key => sLineFor(S(), key);
  const nameOf = id => (FOLK[id] && FOLK[id].name) || (LB.names && LB.names[id]) || '';
  function say(id, line, small) {
    if (!line || !LB.alive) return; const nm = nameOf(id);
    E.note((nm ? '<b>' + nm + ':</b> ' : '') + line, small);
    if (FOLK[id]) { const plain = line.replace(/\[[^\]]*\]/g, '').trim(); LB.talk(id, plain.length / 16); LB.face(id, 'smile', 0.9); LB.wait(3.5, () => LB.face(id, 'smile', sc.on ? 0.5 : 0.25)); }
    if (/\[giggl|\[laugh|\[soft laugh/.test(line)) LB.snd.giggle(id);
    if (/\[sigh/.test(line)) LB.snd.sigh(id);
  }
  const angNear = (a, ref) => ref + Math.atan2(Math.sin(a - ref), Math.cos(a - ref));
  // look(yaw, pitch, dur): a newer look cancels the one still running, so two calls never fight over the camera
  let lookTw = null;
  function look(yaw, pitch, dur) {
    if (lookTw) lookTw.cancel();
    const y1 = sc.seat.yaw + (yaw || 0), p1 = pitch || 0; P.yaw = angNear(P.yaw, y1);
    const y0 = P.yaw, p0 = P.pitch;
    // the clamp centre (sc.yaw, sc.pitch) travels with the view, so the free-look clamp never snaps a long turn
    lookTw = LB.tween(dur === undefined ? 1.2 : dur, k => { if (sc.pipeActive) return; const e = LB.smooth(k); sc.yaw = LB.lerp(y0, y1, e); sc.pitch = LB.lerp(p0, p1, e); P.yaw = sc.yaw; P.pitch = sc.pitch; },
      () => { lookTw = null; });
  }

  // ------------------------------------------------------------ the player: anchors, scripted walks, the #fade overlay
  let walking = false;
  const fadeEl = document.getElementById('fade');
  const fade = (op, hold, mid) => { if (!fadeEl) { if (mid) mid(); return; } fadeEl.style.opacity = op; LB.wait(hold, () => { if (mid) mid(); fadeEl.style.opacity = ''; }); };
  function setSeat(key) { const a = A(key); sc.anchor = key; sc.seat = { x: a.x, z: a.z, yaw: a.yaw }; }
  function placePlayer(key) { const a = A(key); setSeat(key); P.x = a.x; P.z = a.z; P.y = ground(a.x, a.z); P.eye = a.eye; P.vx = P.vz = 0; P.yaw = a.yaw; sc.yaw = a.yaw; sc.pitch = key === 'tub' ? -0.3 : 0; P.pitch = sc.pitch; }
  // walk the player along (x, z) points; yaw follows the way, the last leg turns to endYaw; the eye eases to eye1 over the last 30%
  function walkPlayer(pts, dur, endKey, eye1, done) {
    const a = A(endKey), all = [[P.x, P.z]].concat(pts.map(p => [p[0], p[1]]), [[a.x, a.z]]); const segs = []; let L = 0;
    for (let i = 1; i < all.length; i++) { const d = Math.hypot(all[i][0] - all[i - 1][0], all[i][1] - all[i - 1][1]); segs.push(d); L += d; }
    const eye0 = P.eye, yaw0 = P.yaw; walking = true; sc.lock = true; col('rail').on = false;
    LB.tween(Math.max(0.3, dur), k => {
      let s = k * L, i = 0; while (i < segs.length - 1 && s > segs[i]) { s -= segs[i]; i++; }
      const p0 = all[i], p1 = all[i + 1], f = segs[i] > 1e-5 ? LB.clamp(s / segs[i], 0, 1) : 1;
      P.x = LB.lerp(p0[0], p1[0], f); P.z = LB.lerp(p0[1], p1[1], f); P.vx = P.vz = 0;
      const last = i === segs.length - 1, way = Math.atan2(-(p1[0] - p0[0]), -(p1[1] - p0[1]));
      const goal = last ? a.yaw : way; P.yaw = LB.lerp(P.yaw, angNear(goal, P.yaw), last ? Math.min(1, f * 1.5) : 0.15);
      if (k > 0.7) P.eye = LB.lerp(eye0, eye1, (k - 0.7) / 0.3);
    }, () => { walking = false; col('rail').on = true; placePlayer(endKey); P.eye = eye1; if (done) done(); }, t => t);
    return dur;
  }

  // ------------------------------------------------------------ step helpers
  const at = (t, fn) => LB.wait(t, fn);
  const foamTo = (v, dur) => { const w = LB.water, a = w.foamLevel; LB.tween(dur, k => { w.foamLevel = LB.lerp(a, v, k); }); };
  const blowAt = (p, n, dir) => LB.blow(p.x, p.y, p.z, n, dir);
  const restAll = () => { for (const id in FOLK) { LB.hands(id, null, null, 0); } };
  // take a prop only if she is not already holding it (a jump into the middle of the wash skips the step that handed it to her)
  const holdIf = (id, name, hand) => { const p = prop(name); if (!id || (p && p.holder === id)) return 0; return LB.hold(id, name, hand); };
  const clearLooks = () => { for (const id in FOLK) LB.look(id, null); };
  const tipWorld = (name, fb, out) => { const p = prop(name); return p && p.tip ? p.tip.getWorldPosition(out) : out.copy(fb); };
  const handWorld = (id, side, fb, out) => { const f = FOLK[id], b = f && f.bone && f.bone['J_Bip_' + side + '_Hand']; return b ? b.getWorldPosition(out) : out.copy(fb); };
  const SCR = new T.Vector3(), SCR2 = new T.Vector3();
  // the player's towels and suds, for a fresh soak or a jump to a step
  function dress(st) {
    const dry = st && (st.from === 'towel' || st.from === 'mirror' || st.from === 'settee');
    if (dry) { LB.towel(true, 'wrap'); LB.towel(true, 'drape'); }
    else { LB.towel(false, 'wrap'); LB.towel(false, 'drape'); }
  }

  // ------------------------------------------------------------ play: one optional, playful press while a scrub step is playing.
  // offer(from, to, label, fn) puts a second label on the wash prompt between t `from` and t `to` of the step; pressing E runs fn once.
  // The step goes on either way. sc.played[id] records it so later beats can answer it (the back step's guess, for one).
  let play = null; sc.played = {};
  const offer = (from, to, label, fn) => { const h = { label, fn }; at(from, () => { play = h; }); at(to, () => { if (play === h) play = null; }); };
  const usePlay = () => { const p = play; play = null; if (!p) return; sc.played[STEPS[sc.step] ? STEPS[sc.step].id : '?'] = true; try { p.fn(); } catch (e) { console.warn('[LB] play failed', e); } };
  // the second attendant answers a playful moment a beat after Elenwë (silent if her table has no such key)
  // delayed parts of a playful moment run only while its own step is still the current one (a late press must not leak into the next step)
  const atS = (t, fn) => { const k = sc.step; return at(t, () => { if (sc.on && sc.step === k) fn(); }); };
  const sAnswer = (key, dt) => { const s = S(); if (s) atS(dt === undefined ? 2.4 : dt, () => { say(s, sLine(key)); LB.face(s, 'smile', 1); }); };
  const fond = (id, v) => { if (!id || !FOLK[id]) return; LB.face(id, 'smile', 1); LB.face(id, 'blush', v === undefined ? 0.45 : v); LB.look(id, 'player'); at(3.0, () => { LB.face(id, 'blush', id === EL ? 0.25 : 0); LB.look(id, null); }); };
  const surprise = id => { if (!id || !FOLK[id]) return; LB.face(id, 'surprise', 1); at(0.5, () => LB.face(id, 'surprise', 0)); };
  // a point in front of the camera (scratch), for bubbles you blow
  const ahead = (d, out) => out.set(0, -0.02, -d).applyQuaternion(E.camera.quaternion).add(E.camera.position);

  // ------------------------------------------------------------ STEPS (section 5). eAt / sAt are where each figure stands when the step begins (ensure)
  const STEPS = [
    { id: 'warm', label: 'let the lion run the warm water', from: 'tub', anchor: 'tub', dur: 6.5, eAt: 'rim', sAt: 'rim', body: 'tubRest', run() {
      const s = S(); look(0, 0.0); LB.bodyPose('tubRest');
      at(0, () => LB.hands(EL, LB.valve ? LB.valve.pos : V(-1.04, 0.34, -0.21), null, 0, 0, { tilt: -0.15, curlL: 0.6 }));   // no lean: the valve is behind her shoulder
      at(0.3, () => say(EL, sc.washedHands && !cnt.washedSaid ? (cnt.washedSaid = 1, eLine('warmWashed')) : eLine('warm')));
      at(0.4, () => { if (LB.valve) LB.valve.turn(1.6, 1.4); LB.snd.tap('creak'); });
      at(1.0, () => { LB.snd.tap('clank'); for (let i = 0; i < 3; i++) at(i * 0.25, () => LB.snd.voice('bubble', { big: true })); });
      at(1.4, () => { LB.pour(true, 'lion'); LB.steam(1.5); foamTo(0.7, 3); });
      at(1.8, () => LB.hold(EL, 'ewer', 'R'));
      // the ewer is held out beside your left shoulder (its lip turns toward you, so the hand stays about 0.4 m away and the jug never fills
      // the view); the stream falls past the shoulder into the water, framed with her hands at the left of the view (integrator)
      at(3.1, () => LB.hands(EL, null, V(0.40, 0.52, 0.16), 0.2, 0, { tilt: 0.25 }));
      at(3.4, () => { LB.propTilt('ewer', 1.2); LB.pour(true, lip('ewer')); });
      at(3.6, () => look(0.55, -0.30));
      at(5.4, () => { LB.propTilt('ewer', 0); LB.pour(false, lip('ewer')); });
      at(5.8, () => LB.hold(EL, null));
      if (s) { at(0.6, () => LB.hands(s, V(-0.40, 0.30, 0.30), null, 0.1, 0, { tilt: 0.15, palmL: UPV, gaze: V(-0.40, 0.45, 0.30) })); at(3.8, () => say(s, sLine('warm'))); }
    } },
    { id: 'hair', label: 'let them soap your hair', from: 'tub', anchor: 'tub', dur: 9, eAt: 'rim', sAt: 'rim', body: 'tubRest', run() {
      const s = S(); look(0.25, 0.20); at(1.5, () => { sc.wob = 0.6; }); at(0.3, () => say(EL, eLine('hair')));
      at(0, () => LB.hold(EL, 'soap', 'R'));
      at(1.3, () => { LB.hands(EL, null, V(0.10, 0.50, -0.04), 0.15, 1, { tilt: 0.30, palmR: DOWNV, curlR: 0.35 }); LB.lather('hair', true); LB.lather('suds:elenwe', true, 0.5); });
      const bp = V(0.05, 0.55, 0); for (let t = 1.5; t < 6; t += 0.2) at(t, () => blowAt(bp, 1));
      if (!s) at(3.5, () => LB.hands(EL, null, V(-0.02, 0.52, -0.06), 0.25, 1, { tilt: 0.35 }));
      // the scalp rub: she leans in close beside you, both hands slow; you half close your eyes; she says something near your ear
      at(5.6, () => { LB.hold(EL, null); LB.hands(EL, V(0.06, 0.52, 0.02), V(0.12, 0.50, -0.06), 0.35, 0.35, { tilt: 0.35, palmL: DOWNV, palmR: DOWNV, curlL: 0.3, curlR: 0.3, gaze: 'player' });
        sc.wob = 0.25; look(0.30, 0.12, 1.4); fade(0.22, 1.4); say(EL, eLine('hairClose')); LB.face(EL, 'smile', 1); });
      at(8.4, () => { LB.hands(EL, null, null, 0); sc.wob = 0; });
      offer(2.0, 5.4, 'blow the foam off your nose', () => {
        const p = ahead(0.25, SCR); blowAt(p, 14, SCR2.set(0.55, 0.35, 0.1).applyQuaternion(E.camera.quaternion).normalize()); LB.snd.pop(1.2, 0.6); LB.lather('suds:elenwe', true, 1);
        surprise(EL); atS(0.4, () => { say(EL, eLine('playHair')); fond(EL, 0.35); }); sAnswer('playHair'); });
      if (s) { at(1.0, () => LB.hands(s, V(-0.14, 0.50, -0.02), null, 0.3, 0.8, { tilt: 0.35, palmL: DOWNV }));
        at(3.6, () => say(s, sLine('hair'))); at(3.8, () => LB.hands(s, V(-0.30, 0.62, 0.30), null, 0.1));
        at(4.2, () => { const p = handWorld(s, 'L', V(-0.30, 0.62, 0.30, SCR2), SCR); blowAt(p, 12); LB.snd.giggle(s); }); }
    } },
    { id: 'arms', label: 'rest your arm along the rim', from: 'tub', anchor: 'tub', dur: 9, eAt: 'rim', sAt: 'rim', body: 'tubRest', run() {
      const s = S(); look(0.45, -0.85); /* down onto your forearm and her hands; her lap stays above and left of the frame (integrator: 0.75, -0.66 framed her hip) */ sc.wob = 0.2; LB.bodyPose('tubArmL'); at(0.3, () => say(EL, eLine('arms')));
      at(0, () => { LB.place(EL, 'rimArms', { dur: 0.8 }); LB.hold(EL, 'sponge', 'R'); });
      at(1.3, () => { LB.hands(EL, null, V(0.45, 0.10, 0.30), 0.5, 1, { palmR: DOWNV }); LB.lather('armL', true); });
      if (s) at(3.6, () => LB.hands(EL, null, V(0.44, 0.10, 0.20), 0.5, 1, { palmR: DOWNV }));
      else at(3.6, () => { LB.hands(EL, null, V(0.47, 0.10, 0.40), 0.5, 1, { palmR: DOWNV }); LB.lather('handsYou', true); say(EL, eLine('armsSolo')); });
      // finger by finger: the sponge walks along the back of your hand in small dabs, then she counts
      if (!s) for (let k = 0; k < 4; k++) at(5.2 + k * 0.45, () => LB.hands(EL, null, V(0.44 + k * 0.012, 0.11, 0.40 + k * 0.02), 0.5, 0.25, { palmR: DOWNV, gaze: 'hands' }));
      at(s ? 6.6 : 5.4, () => say(EL, eLine('armsFingers')));
      offer(1.6, 6.2, 'give her hand a little squeeze', () => {
        LB.bodyPose('tubArmL', 0.2); LB.snd.splash(0.1); LB.water.ripple(V(0.47, 0, 0.40, SCR).x, SCR.z, 0.12, 0.2);
        LB.hands(EL, null, V(0.47, 0.12, 0.42), 0.5, 0, { palmR: DOWNV, curlR: 0.7, gaze: 'player' });
        atS(0.3, () => { say(EL, eLine('playArms')); fond(EL, 0.6); }); atS(1.6, () => LB.hands(EL, null, V(0.44, 0.10, 0.24), 0.5, 1, { palmR: DOWNV })); sAnswer('playArms'); });
      if (s) { at(3.4, () => { LB.place(s, 'rimArms', { dur: 0.8 }); LB.hold(s, 'sponge2', 'L'); LB.bodyPose('tubArms'); }); at(3.5, () => look(-0.45, -0.85));
        at(3.8, () => say(s, sLine('arms'))); at(4.4, () => { LB.hands(s, V(-0.50, 0.10, 0.26), null, 0.6, 1, { tilt: 0.30, palmL: DOWNV }); LB.lather('armR', true); }); }
    } },
    { id: 'back', label: 'lean forward: shoulders and back', from: 'tub', anchor: 'tub', dur: 9, eAt: 'rimArms', sAt: 'rimArms', body: 'tubRest', run() {
      const s = S(); const l0 = sc.lean; LB.tween(0.8, k => { sc.lean = LB.lerp(l0, 1, k); }); look(0, -0.42); sc.wob = 0.5; LB.bodyPose('tubLean'); at(0.3, () => say(EL, eLine('back')));
      at(0, () => { LB.place(EL, 'rimBack', { dur: 0.8 }); holdIf(EL, 'sponge', 'R'); });
      at(0.9, () => { LB.hands(EL, null, V(0.20, 0.12, -0.08), 0.5, 0.7, { tilt: 0.35 }); LB.lather('shoulderL', true); });
      if (!s) { const sp = V(0.30, 0.45, 0.25); at(4.4, () => LB.hands(EL, null, sp, 0.2)); at(4.6, () => say(EL, eLine('backSolo'))); at(5.0, () => { blowAt(sp, 8); LB.snd.giggle(EL); }); }
      // she draws on your back with one finger and makes you guess (it is always a heart); then two pats, and you sit up
      at(2.2, () => { LB.hold(EL, null); say(EL, eLine('backWrite')); LB.face(EL, 'smile', 1); });
      const HEARTPTS = [[0.14, 0.14], [0.10, 0.18], [0.14, 0.12], [0.18, 0.18], [0.14, 0.14]];
      HEARTPTS.forEach((h, k) => at(2.6 + k * 0.35, () => LB.hands(EL, null, V(h[0] + 0.04, h[1], -0.10), 0.5, 0, { tilt: 0.35, curlR: 0.8 })));
      offer(3.4, 6.2, 'guess what she drew', () => { atS(0.2, () => { say(EL, eLine('playBack')); fond(EL, 0.5); }); sAnswer('playBack'); });
      at(6.6, () => { if (!sc.played.back) say(EL, eLine('backNoGuess')); });
      at(7.4, () => { for (let k = 0; k < 2; k++) at(k * 0.3, () => { LB.hands(EL, null, V(0.20, 0.17, -0.08), 0.5, 0, { tilt: 0.35, flatR: true }); at(0.15, () => LB.hands(EL, null, V(0.20, 0.10, -0.08), 0.5, 0, { tilt: 0.35, flatR: true })); LB.snd.splash(0.08); }); });
      at(8.0, () => { if (!sc.played.back) return; say(EL, eLine('backPat')); });
      at(8.4, () => { const l1 = sc.lean; LB.tween(0.6, k => { sc.lean = LB.lerp(l1, 0, k); }); LB.bodyPose('tubRest'); LB.hands(EL, null, null, 0); });
      if (s) { at(0, () => LB.place(s, 'rimBack')); at(0.9, () => { LB.hands(s, V(-0.24, 0.16, -0.06), null, 0.6, 0.7, { tilt: 0.35 }); LB.lather('shoulderR', true); });   // target 5 cm toward her, on the shoulder top (her arm is shorter)
        at(3.6, () => LB.hold(s, 'wand', 'R')); at(3.8, () => say(s, sLine('back'))); at(4.4, () => LB.hands(s, null, V(-0.55, 0.62, 0.30), 0.1));
        at(4.8, () => { const p = tipWorld('wand', V(-0.55, 0.62, 0.30, SCR2), SCR); blowAt(p, 14, V(0, 0.5, 1.1).sub(p).normalize()); LB.snd.chime(0.04); }); }
    } },
    { id: 'feet', label: 'put your feet up on the rail (it tickles)', from: 'tub', anchor: 'tub', dur: 8.5, eAt: 'rimBack', sAt: 'rimBack', body: 'tubRest', run() {
      const s = S(); look(0.15, -0.40); sc.wob = 0.3; LB.bodyPose('tubFeet'); at(0.3, () => say(EL, eLine('feet')));
      at(1.4, () => { for (const p of ['footL', 'footR', 'shinL', 'shinR']) LB.lather(p, true); });
      // the brush goes to her feet target only once it is in her right hand (put-backs and the pickup queue first), so the tip is aimed
      at(0, () => { LB.place(EL, 'rim'); const d = LB.hold(EL, 'brush', 'R') || 0; at(Math.max(1.4, d + 0.1), () => LB.hands(EL, null, V(0.13, 0.04, 0.80), 0.3, 1)); });
      at(3.4, () => { LB.bodyPose('tubKick', 0.25); const k = V(-0.13, 0, 0.88); LB.splash(k.x, k.z, 1.4); blowAt(V(-0.13, 0.10, 0.85), 6); LB.snd.splash(0.4, k, true); });
      at(3.6, () => say(EL, eLine('feetKick'))); at(3.8, () => LB.bodyPose('tubFeet'));
      // she flicks a little water back at you with her free hand: fair is fair
      at(6.4, () => { const p = V(0.12, 0, 0.42, SCR); LB.splash(p.x, p.z, 0.7); blowAt(V(0.10, 0.30, 0.40), 5); LB.snd.splash(0.2); LB.snd.giggle(EL); say(EL, eLine('feetBack')); fond(EL, 0.3); });
      offer(1.6, 3.2, 'wiggle your toes at her', () => { LB.bodyPose('tubKick', 0.2); atS(0.25, () => LB.bodyPose('tubFeet', 0.2)); LB.snd.splash(0.12); blowAt(V(0, 0.10, 0.86), 4);
        atS(0.2, () => { say(EL, eLine('playFeet')); LB.face(EL, 'smile', 1); }); sAnswer('playFeet', 1.6); });
      if (!s) at(4.2, () => LB.hands(EL, null, V(-0.13, 0.04, 0.80), 0.3, 1));
      // she puts the wand back and takes the jug at the caddy first, then glides down (an arm never trails back to the caddy mid-glide)
      if (s) { at(0.2, () => { LB.hands(s, null, null, 0); const p = prop('jug'), d = p && p.holder === s ? 0 : (LB.hold(s, null), LB.hold(s, 'jug', 'L')); at(d, () => LB.place(s, 'feet', { walk: true })); });
        at(3.4, () => { LB.hands(s, V(-0.13, 0.30, 0.84), null, 0.5); LB.propTilt('jug', 1.1); });
        at(3.8, () => LB.pour(true, lip('jug'), { rate: 0.4 }));
        at(4.6, () => say(s, sLine('feet'))); at(5.4, () => { LB.pour(false, lip('jug')); LB.propTilt('jug', 0); }); }
    } },
    { id: 'rinse', label: 'close your eyes for the rinse', from: 'tub', anchor: 'tub', dur: 7.5, eAt: 'rim', sAt: 'feet', body: 'tubRest', run() {
      const s = S(); look(0, 0.30); sc.wob = 0; LB.bodyPose('tubRest'); at(0.3, () => say(EL, eLine('rinse')));
      at(2.1, () => fade(0.55, 1.0)); at(4.4, () => look(0, -0.15));
      at(0, () => LB.hold(EL, 'ewer', 'R'));
      at(1.4, () => LB.hands(EL, null, V(0.14, 0.74, -0.02), 0.2, 0, { tilt: 0.35 }));   // high over your head, so the tipped ewer does not fill the view
      at(2.0, () => { LB.propTilt('ewer', 1.5); LB.pour(true, lip('ewer')); });
      at(2.2, () => { LB.lather('all', false); LB.lather('suds:elenwe', false); if (S()) LB.lather('suds:' + S(), false); foamTo(0.35, 1.5); for (let i = 0; i < 3; i++) at(i * 0.4, () => LB.snd.splash(0.25)); });
      at(4.0, () => { LB.pour(false, lip('ewer')); LB.propTilt('ewer', 0); });
      at(5.6, () => LB.hold(EL, null));
      // a very small splash war: you flick water at her, she gasps, laughs and flicks some back
      offer(4.6, 6.0, 'splash her, gently', () => { const e = V(0.62, 0, 0.12, SCR); LB.splash(e.x, e.z, 0.8); LB.snd.splash(0.25); surprise(EL);
        atS(0.3, () => say(EL, eLine('playRinse')));
        atS(1.1, () => { LB.hands(EL, null, V(0.32, 0.02, 0.30), 0.4, 0, { palmR: UPV }); const p = V(0.10, 0, 0.36, SCR2); LB.splash(p.x, p.z, 1.0); blowAt(V(0.10, 0.25, 0.36), 8); LB.snd.splash(0.3); fade(0.12, 0.2); LB.snd.giggle(EL); fond(EL, 0.35); });
        atS(1.8, () => LB.hands(EL, null, null, 0)); sAnswer('playRinse', 2.6); });
      if (s) { at(0, () => { LB.hands(s, null, null, 0); LB.place(s, 'rim', { walk: true }); holdIf(s, 'jug', 'L'); }); at(2.6, () => { LB.hands(s, V(-0.24, 0.44, 0.06), null, 0.2, 0, { tilt: 0.3 }); LB.propTilt('jug', 1.2); });   // 6 cm toward her: in reach
        at(3.0, () => LB.pour(true, lip('jug'))); at(3.6, () => say(s, sLine('rinse'))); at(4.6, () => { LB.pour(false, lip('jug')); LB.propTilt('jug', 0); });
        at(5.0, () => { const p = V(-0.35, 0.70, 0.45); LB.hold(s, null); LB.hands(s, p, null); LB.water.popNear(p, 0.3); }); at(6.2, () => LB.hands(s, null, null, 0)); }
    } },
    { id: 'towel', label: 'climb out for a warm towel', from: 'tub', anchor: 'towel', dur: 8, eAt: 'rim', sAt: 'rim', body: 'tubRest', run() {
      const s = S(); LB.pour(false, 'lion'); restAll();
      LB.bodyPose('hidden'); const e0 = P.eye; LB.tween(0.9, k => { P.eye = LB.lerp(e0, 1.62, k); });
      walkPlayer(path('playerOut'), 3.4, 'towel', 1.62, () => { LB.bodyPose('stand'); for (let i = 0; i < 4; i++) at(0.3 + i * 0.4, () => LB.snd.voice('drip')); });
      for (const t of [0.6, 1.1, 1.6]) at(t, () => { LB.splash(P.x, P.z, 0.6); LB.snd.splash(0.25); });
      at(0, () => { LB.hold(EL, null); LB.place(EL, 'towel', { walk: path('elenweRimToTowel'), pickup: { prop: 'towel', hand: 'both', atWaypoint: 5 } }); });
      at(4.0, () => say(EL, eLine('towel')));
      // open yaw = the way she faces (the grips are in her own left/right terms), so her arms never cross
      at(4.8, () => { const sp = LB.spots && LB.spots.elenwe && LB.spots.elenwe.towel; LB.propTo('towel', V(0, 1.15, 0.30), sp ? sp.yaw : sc.seat.yaw + PI, 0.6); });
      at(5.8, () => look(0, 0.18));   // her face over the towel; at 0.5 m a lower look framed her swimsuit top at the bottom edge
      at(6.2, () => { LB.propPark('towel', 'hidden'); LB.hold(EL, null); LB.towel(true, 'wrap'); LB.snd.cloth();
        LB.hands(EL, V(0.20, 1.40, 0.12), V(-0.20, 1.40, 0.12), 0.1, 0, { flatL: true, flatR: true }); at(1.0, () => LB.hands(EL, null, null, 0)); });
      if (!s) at(7.0, () => { LB.towel(true, 'drape'); say(EL, eLine('towelSolo')); });
      if (s) { at(0, () => { LB.hold(s, null); LB.place(s, 'towel', { walk: [[1.62, 2.05]], pickup: { prop: 'towel2', hand: 'both', atWaypoint: 0 } }); });
        at(6.6, () => { LB.propPark('towel2', 'hidden'); LB.hold(s, null); LB.towel(true, 'drape'); LB.snd.cloth(0.35); say(s, sLine('towel')); }); }
    } },
    { id: 'mirror', label: 'wipe the steamed mirror', from: 'towel', anchor: 'mirror', dur: 7, eAt: 'towel', sAt: 'towel', body: 'stand', run() {
      const s = S(); at(0.3, () => say(EL, eLine('mirror')));
      walkPlayer([], 1.0, 'mirror', 1.62, () => look(0, 0.18, 0.6));
      // you lean in over the vanity to reach the glass (sc.lean 2.5: the view 0.25 m nearer), wipe at eye height, then straighten
      at(1.0, () => { const l0 = sc.lean; LB.tween(0.4, k => { sc.lean = LB.lerp(l0, 2.5, k); }); });
      at(1.2, () => { LB.bodyHand('R', wipe.target); wipe.t = 0; wipe.on = true; });
      at(1.4, () => LB.mirror.reveal(1, 1.5));
      at(2.8, () => { LB.bodyHand('R', null); wipe.on = false; const l1 = sc.lean; LB.tween(0.6, k => { sc.lean = LB.lerp(l1, 0, k); }); });
      at(0, () => { LB.place(EL, 'mirror', { walk: true }); LB.look(EL, LB.mirror.worldAt(0.5, 0.5, new T.Vector3())); LB.face(EL, 'smile', 0.8); });
      if (s) { at(0, () => LB.place(s, 'mirror'));
        // she traces a heart in the air toward the glass (hand at 1.75 m, inside her reach; the spec's 2.2 m clamped) (the mirror faces +x); the fog clears along it without her touching it
        at(2.5, () => { const f = FOLK[s], h = f && f.holder ? f.holder.position : null; const p = h ? new T.Vector3(h.x - 0.35, 1.75, h.z) : V(0.2, 1.75, 0.5); LB.hands(s, null, p); LB.mirror.stroke(HEART, 0.03, 1.6); });
        at(4.4, () => LB.hands(s, null, null, 0));
        at(3.6, () => say(s, sLine('mirror'))); }
    } },
    { id: 'tea', label: 'settle on the settee for tea', from: 'mirror', anchor: 'settee', dur: 9.5, eAt: 'mirror', sAt: 'mirror', body: 'stand', run() {
      const s = S(); col('settee').on = false; clearLooks(); LB.face(EL, 'smile', 0.5);
      walkPlayer(path('toSettee'), 3.4, 'settee', A('settee').eye, () => { LB.bodyPose('settee'); });
      at(3.6, () => look(0, -0.15));                                  // the window and the table between the poufs; the two sit at the edges of the view
      at(0, () => LB.place(EL, 'pouf', { walk: path('elenweMirrorToPouf') }));
      at(5.2, () => LB.hold(EL, 'teapot', 'R')); at(5.4, () => say(EL, eLine('tea')));
      // the spout aims at the cup (prop.aim), so the hand stops short of the cup on her side by the spout's reach and stays in reach
      at(5.9, () => { const c = prop('cup'), cp = c && c.park !== 'hidden' ? new T.Vector3(c.park.x, c.park.y, c.park.z) : new T.Vector3(4.38, 0.55, 6.27);
        const t = prop('teapot'), lx = t && t.lip ? t.lip.position.x : 0.2, f = FOLK[EL], from = f && f.holder ? f.holder.position : E.camera.position;
        const dir = cp.clone().sub(from); dir.y = 0; if (dir.lengthSq() < 1e-4) dir.set(0, 0, 1); dir.normalize();
        if (t) t.aim = cp.clone();
        LB.hands(EL, null, cp.clone().addScaledVector(dir, -lx).add(new T.Vector3(0, 0.17, 0))); LB.propTilt('teapot', 0.9); LB.pour(true, lip('teapot'), { rate: 0.3, to: cp.clone().add(new T.Vector3(0, 0.05, 0)) }); LB.snd.file('tea/tea_pour', { volume: 0.4 }); });
      at(7.0, () => { LB.pour(false, lip('teapot')); LB.propTilt('teapot', 0); if (prop('teapot')) prop('teapot').aim = null; LB.hold(EL, 'cup', 'R'); });
      at(8.0, () => { LB.hands(EL, null, V(0.30, 0.80, 0.25), 0.5); LB.bodyPose('setteeReach'); });
      at(8.6, () => { look(-0.05, -0.36); LB.youHold('cup', 'both'); LB.bodyPose('setteeCup'); LB.snd.file('tea/cup_clink_', { variants: 2, volume: 0.5 }); LB.hands(EL, null, null, 0); });
      if (s) { at(0, () => LB.place(s, 'pouf', { walk: true }));
        at(6.0, () => { LB.hands(s, null, null, 0); const t = prop('teapot'); LB.look(s, t && t.obj ? t.obj.getWorldPosition(new T.Vector3()).add(UPV.clone().multiplyScalar(0.12)) : new T.Vector3(4.40, 0.80, 6.10)); });
        at(8.2, () => LB.look(s, 'player')); at(8.8, () => say(s, sLine('tea'))); at(9.4, () => LB.look(s, null)); }
    } },
  ];

  // the mirror wipe: a figure-eight around u 0.5, v 0.55 over 1.4 s (driven in update, scratch target)
  const wipe = { on: false, t: 0, target: new T.Vector3(), scrub: 0 };
  // the basin beat's splash to the face (camera-local hand points, written in update)
  const face = { on: false, t: 0, L: new T.Vector3(), R: new T.Vector3(), lo: new T.Vector3(0.05, -0.06, -0.18), ro: new T.Vector3(-0.05, -0.06, -0.18) };
  const HEART = []; for (let i = 0; i <= 24; i++) { const a = i / 24 * PI * 2, x = 16 * Math.pow(Math.sin(a), 3), y = 13 * Math.cos(a) - 5 * Math.cos(2 * a) - 2 * Math.cos(3 * a) - Math.cos(4 * a); HEART.push(0.84 + x * 0.0035, 0.28 + y * 0.0035 * 1.3); }

  // ------------------------------------------------------------ ensure(): place everyone for step i so any step can be jumped to; returns seconds to wait
  // is a world point inside the current view? (scratch vector; ensure() lets an off-screen figure walk up to 5 m instead of snapping)
  const NDC = new T.Vector3();
  const onScreen = (x, y, z) => { NDC.set(x, y, z).project(E.camera); return NDC.z < 1 && Math.abs(NDC.x) < 1 && Math.abs(NDC.y) < 1; };
  function ensure(i) {
    const st = STEPS[i]; if (!st) return 0; let delay = 0;
    const a = A(st.from);
    if (Math.hypot(P.x - a.x, P.z - a.z) > 0.5) { fade(1, 0.3, () => { placePlayer(st.from); if (st.look) look(st.look[0], st.look[1], 0); }); delay = 0.35; }
    else { setSeat(st.from); P.y = ground(a.x, a.z); P.eye = a.eye; }
    sc.lock = true; col('rail').on = true; col('settee').on = st.from !== 'settee';
    // a jump lands with the right towels, no lean, and nobody staring at something from an earlier step
    sc.lean = 0;
    dress(st); clearLooks();
    if (st.from === 'tub' && i > 0 && LB.water.foamLevel < 0.5) LB.water.foamLevel = 0.6;
    for (const [id, spot] of [[FOLK[EL] ? EL : null, st.eAt], [S(), st.sAt]]) {
      if (!id || !spot) continue; const e = FOLK[id]; if (e.spot === spot && !e.moving) continue;
      const tg = LB.spots && LB.spots[e.role] && LB.spots[e.role][spot]; if (!tg) continue;
      const h = e.holder ? e.holder.position : { x: tg.x, z: tg.z }, d = Math.hypot(h.x - tg.x, h.z - tg.z);
      const walk = d < 2.5 || (d < 5 && !onScreen(h.x, 1.0, h.z));
      LB.hands(id, null, null, 0);                                   // never walk or snap with an arm still reaching for the last step's target
      delay = Math.max(delay, walk ? LB.place(id, spot, { walk: true }) : LB.place(id, spot, { snap: true }));
    }
    if (st.body) LB.bodyPose(st.body);
    return delay;
  }

  // ------------------------------------------------------------ next / sit / standUp / basin / pipe
  let figState = null; LB.figuresReady.then(r => { figState = r; }).catch(() => { figState = { elenwe: false, second: null }; });
  // LB.figuresReady is replaced by FIGURES before SCENE's factory runs; read it again at runtime in case of a late swap
  const ready = () => LB.figuresReady;
  function next() {
    if (sc.busy) return;
    if (sc.quiet) { standUp(); return; }
    if (!sc.on) { sc.on = true; sc.pipe = false; sc.pipeActive = false; sc.lock = true; }      // a jump (sc.step = k; next()) from outside the wash
    if (sc.step < STEPS.length - 1) { runStep(sc.step + 1); return; }
    if (!sc.pipe) { pipe(); return; }
    standUp();
  }
  function runStep(i) {
    sc.step = i; sc.busy = true; const st = STEPS[i]; play = null; sc.played[st.id] = false;
    const delay = ensure(i);
    callHelpers('onStep', i, st);
    LB.wait(delay, () => { let d = st.dur; try { const r = st.run(st); if (typeof r === 'number') d = r; } catch (e) { console.error('[LB] step ' + st.id + ' failed', e); } LB.wait(d, () => { sc.busy = false; }); });
  }
  function enterTub(done) {
    const p0 = path('playerIn')[0] || [1.6, 3.3];
    const go = () => walkPlayer(path('playerIn'), 4.2, 'tub', 0.84, done);
    if (Math.hypot(P.x - p0[0], P.z - p0[1]) > 1.5) { fade(1, 0.3, () => { P.x = p0[0]; P.z = p0[1]; P.y = ground(P.x, P.z); go(); }); } else go();
  }
  function sit() {
    if (sc.on || sc.busy) return;
    // the figures are still loading: hold the wash (busy) until they settle, then sit for real
    if (!figState) { sc.busy = true; ready().then(r => { figState = figState || r; sc.busy = false; sit(); }, () => { figState = { elenwe: false, second: null }; sc.busy = false; sit(); }); return; }
    setSeat('tub'); sc.step = -1; sc.pipe = false; sc.pipeActive = false; sc.lean = 0; sc.wob = 0; sc.held = {};
    dress(null); LB.lather('all', false); clearLooks(); LB.youHold(null);
    if (figState && !figState.elenwe) { quietSoak(); return; }
    sc.on = true; sc.busy = true; sc.lock = true; sc.quiet = false;
    LB.visits++; try { localStorage.setItem('lb.visits', String(LB.visits)); } catch (e) {}
    callHelpers('onSit');
    LB.bodyPose('hidden');
    enterTub(() => { LB.bodyPose('tubRest'); look(0, -0.3, 0.6); });
    for (const t of [1.4, 2.0, 2.6]) at(t, () => { LB.splash(P.x, P.z, 0.6); LB.snd.splash(0.2); });
    if (FOLK[EL]) LB.place(EL, 'rim', { walk: true });
    at(1.8, () => { const s = S(); if (s) LB.place(s, 'rim', { walk: true }); });
    at(0.5, () => say(EL, eLine('sit'))); at(3.4, () => say(S(), sLine('sit')));
    at(4.4, () => { sc.busy = false; });
    at(7.5, () => { if (sc.on && sc.step < 0) E.note('You settle onto the warm ledge.', 'look down: those are your own knees, and a wren in the tiles'); });
  }
  function quietSoak() {
    sc.on = true; sc.quiet = true; sc.busy = true; sc.lock = true; LB.bodyPose('hidden');
    enterTub(() => { LB.bodyPose('tubRest'); sc.busy = false; });
    at(1.0, () => { LB.pour(true, 'lion'); foamTo(0.6, 3); });
    at(4.6, () => E.note('You sink onto the warm ledge. The lion is pouring, but whoever lit the lanterns has stepped out.', 'the figures did not load'));
  }
  function standUp() {
    play = null;
    if (!sc.on) return; sc.busy = true;
    const after = sc.pipe; sc.lean = 0; sc.wob = 0; LB.youHold(null);
    const finish = () => { sc.on = false; sc.busy = false; sc.lock = false; sc.quiet = false; sc.pipeActive = false; col('settee').on = true; col('rail').on = true; callHelpers('onStand'); };
    if (after) {
      fade(1, 0.3, () => { placePlayer('stand'); LB.bodyPose('stand'); finish(); });
      const popped = LB.water.popped || 0;
      at(0.5, () => { if (!E.found('washed')) E.secret('washed', 'Scrubbed, rinsed, towelled and full of tea. You have never been this clean.', 'the Lantern Bath, and ' + popped + ' bubbles popped');
        else E.note('Clean again. ' + (S() ? nameOf(S()) : 'Elenwë') + ' says the bubble count stands at ' + popped + '.', 'the tub is still hot, whenever you like'); });
      at(4.5, () => say(EL, eLine('finish'))); at(8.0, () => say(S(), sLine('finish')));
      return;
    }
    LB.pour(false, 'lion'); LB.lather('all', false);
    for (const id in FOLK) { LB.hands(id, null, null, 0); LB.hold(id, null); LB.place(id, 'idle', { walk: true }); }
    const inTub = sc.anchor === 'tub';
    LB.bodyPose('hidden');
    if (inTub) walkPlayer(path('playerOut'), 3.4, 'out', 1.62, () => { LB.bodyPose('stand'); finish(); });
    else { P.eye = 1.62; LB.bodyPose('stand'); LB.wait(0.3, finish); }
    if (!sc.quiet) { at(0.4, () => say(EL, eLine('early'))); at(3.4, () => say(S(), sLine('early'))); }
  }
  function basin() {
    if (sc.on || sc.busy) return; const s0 = LB.sinks[0]; if (!s0) return;
    sc.busy = true; sc.lock = true; setSeat('basin'); const s = S();
    const a = A('basin'), x0 = P.x, z0 = P.z, y0 = P.yaw; walking = true;
    LB.tween(0.8, k => { P.x = LB.lerp(x0, a.x, k); P.z = LB.lerp(z0, a.z, k); P.yaw = LB.lerp(y0, angNear(a.yaw, y0), k); }, () => { walking = false; placePlayer('basin'); look(0, -0.75, 0.5); });
    at(0.3, () => say(EL, eLine('basin')));
    at(0.2, () => LB.bodyHand('R', s0.handle)); at(0.5, () => s0.tap(true));
    if (s) at(0, () => LB.place(s, 'basin', { walk: true }));
    const cupL = s0.pos.clone().add(new T.Vector3(0, 0, 0.05)), cupR = s0.pos.clone().add(new T.Vector3(0, 0, -0.05));
    at(1.8, () => { LB.bodyHand('L', cupL); LB.bodyHand('R', cupR); LB.water.ripple(s0.pos.x, s0.pos.z, 0.15, 0.3, 0.98); });
    // Wynn stands at your left shoulder (spots.second.basin) and leans in: her inner (right) hand tests the water at the bowl's near edge
    if (s) { at(2.0, () => { LB.hands(s, null, s0.pos.clone().add(new T.Vector3(0.10, 0.12, 0.13)), 0.6, 0, { palmR: DOWNV }); LB.water.ripple(s0.pos.x + 0.10, s0.pos.z + 0.13, 0.1, 0.25, 0.98); }); at(3.4, () => say(s, sLine('basin'))); }
    // the cupped water goes up to your face: both hands ride camera-local points (update), the view dips, a blink of the #fade
    at(2.8, () => { face.on = true; face.t = 0; LB.bodyHand('L', face.L); LB.bodyHand('R', face.R); fade(0.2, 0.3); LB.snd.splash(0.25); LB.mirror.fog(0.95); });
    at(3.6, () => { face.on = false; s0.tap(false); LB.bodyHand('L', null); LB.bodyHand('R', null); if (s) LB.hands(s, null, null, 0); });
    at(6.5, () => { sc.washedHands = true; sc.busy = false; sc.lock = false; if (s) LB.place(s, 'idle', { walk: true }); });
  }
  function pipe() {
    const a = A('settee');
    if (Math.hypot(P.x - a.x, P.z - a.z) > 0.5) placePlayer('settee'); else setSeat('settee');
    col('settee').on = false; LB.bodyPose('settee');
    for (const id in FOLK) { const e = FOLK[id]; if (e.spot !== 'pouf') LB.place(id, 'pouf', { snap: true }); }
    LB.youHold(null);
    sc.pipe = sc.busy = sc.pipeActive = true;
    const R = window.PipeRitual;
    if (R && R.start) {
      try { R.start({ E, FOLK, sc, hands: LB.hands, hold: LB.hold, say, look, V: LB.V, prop: LB.prop, you: LB.you, seat: { x: a.x, z: a.z },
        done() { sc.busy = false; sc.pipeActive = false; }, slots: LB.slots, spots: LB.spots, STEPS, water: LB.water, tray: LB.slots && LB.slots.tray, LB }); return; }
      catch (e) { console.error('[LB] the pipe ritual failed to start; using the short beat', e); }
    }
    look(0.15, -0.3); LB.hands(EL, null, V(0.30, 0.95, 0.35), 0.3);
    say(EL, eLine('pipe'));
    at(5, () => say(EL, eLine('pipeCough')));
    at(8.5, () => { LB.hands(EL, null, null, 0); sc.busy = false; sc.pipeActive = false; });
  }

  // ------------------------------------------------------------ hit boxes (E.use1). The ones on other modules' objects are wired at runtime.
  const stepDown = hitBox(0.9, 0.3, 1.0, 2.15, -0.1, 3.3), bayHit = hitBox(0.8, 0.5, 0.5, 3.2, -0.2, 1.55);
  LB.use1(stepDown, 'step down into the bath', sit, { enabled: () => !sc.on && !sc.busy, range: 3 });
  LB.use1(bayHit, 'step down into the bath', sit, { enabled: () => !sc.on && !sc.busy, range: 3.2 });
  // one prompt for the wash that rides in front of the camera, at camera-local (0, -0.15, -0.9). It is NOT parented to E.camera: ViewStream
  // and the pipe ritual clone the camera, and Object3D.clone deep-copies userData, where E.use1 leaves a cyclic { ix } (stack overflow).
  // Looking up (more than 0.3 above the step's pitch) during tub steps turns it into 'stand up'.
  const prompt = hitBox(1.4, 0.6, 0.05, 0, 0, 0); const PROMPT_AT = new T.Vector3(0, -0.15, -0.9);
  const lookingUp = () => sc.on && !sc.quiet && !sc.pipe && sc.step < 6 && sc.anchor === 'tub' && P.pitch - sc.pitch > 0.3;
  // while a step plays, the same prompt offers that step's playful extra (if any); otherwise it is the next step
  LB.use1(prompt, () => play && sc.busy ? play.label : lookingUp() ? 'stand up' : sc.quiet ? 'stand up' : sc.step < STEPS.length - 1 ? STEPS[sc.step + 1].label : !sc.pipe ? 'ask for your pipe' : 'stand up, clean and warm',
    () => play && sc.busy ? usePlay() : lookingUp() ? standUp() : next(), { enabled: () => sc.on && !sc.pipeActive && (!sc.busy || !!play), range: 3 });
  const wired = new Set();
  const wireOnce = (key, fn) => { if (wired.has(key)) return; const ok = fn(); if (ok) wired.add(key); };
  const aimUV = () => { const c = E.camera, d = new T.Vector3(0, 0, -1).applyQuaternion(c.quaternion), gx = LB.mirror.glass ? LB.mirror.glass.position.x : 0.05;
    if (Math.abs(d.x) < 1e-3) return null; const k = (gx - c.position.x) / d.x; if (k <= 0) return null; const y = c.position.y + d.y * k, z = c.position.z + d.z * k;
    const o = LB.mirror.worldAt(0, 0, new T.Vector3()), o1 = LB.mirror.worldAt(1, 1, new T.Vector3()); return [(z - o.z) / (o1.z - o.z), (y - o.y) / (o1.y - o.y)]; };
  function wireRuntime() {
    wireOnce('sink0', () => { const s = LB.sinks[0]; if (!s || !s.hit) return false; LB.use1(s.hit, 'wash your hands and face at the basin', basin, { enabled: () => !sc.on && !sc.busy, range: 2.0 }); return true; });
    wireOnce('sink1', () => { const s = LB.sinks[1]; if (!s || !s.hit) return false; LB.use1(s.hit, 'turn the tap', () => s.tap(!s.on), { enabled: () => !sc.on && !sc.busy, range: 2.0 }); return true; });
    wireOnce('mirror', () => { if (!LB.mirror.hit) return false; LB.use1(LB.mirror.hit, 'wipe the mirror', () => { const uv = aimUV(); if (uv) { LB.mirror.wipe(uv[0], uv[1], 0.12); LB.snd.scrub(0.06); } }, { enabled: () => !sc.on, range: 2.2 }); return true; });
    wireOnce('duck', () => { if (!LB.duck || !LB.duck.obj) return false; LB.use1(LB.duck.obj, 'put the duck in the water', () => { duckIn = true; LB.water.float(LB.duck.obj, 4.10, 4.20);
      say(EL, '[soft laugh] That is the Headmaster\'s. We do not speak of it.'); LB.wait(4, () => E.secret('duck', 'The duck floats. It has clearly done this before.', 'the Lantern Bath')); }, { enabled: () => !sc.busy && !duckIn, range: 2.4 }); return true; });
    wireOnce('shell', () => { if (!LB.shell || !LB.shell.obj) return false; LB.use1(LB.shell.obj, 'hold the shell to your ear', () => { E.sfx('castle/sea_surf_distant', { volume: 0.5 }); E.note('The sea, or the plumbing. Both are older than you.'); }, { range: 2.4 }); return true; });
    wireOnce('rules', () => { if (!LB.rules || !LB.rules.obj) return false; LB.use1(LB.rules.obj, 'read the House Rules', () => E.page(RULES_HTML), { range: 2.6 }); return true; });
    for (const id in FOLK) wireOnce('talk:' + id, () => { const e = FOLK[id]; if (!e.hit) return false;
      LB.use1(e.hit, () => 'talk to ' + e.name, () => say(id, e.role === 'elenwe' ? eLine('chat') : sLineFor(id, 'chat')), { enabled: () => !sc.on && !!FOLK[id], range: 2.6 }); return true; });
  }
  let duckIn = false;
  const RULES_HTML = '<h2>The Lantern Bath</h2><ol><li>Hands and face first.</li><li>Down the steps slowly; the second one knows.</li><li>Bubbles are not optional.</li><li>Everyone stays decent.</li><li>Tea afterwards. Always.</li></ol><p><i>6. Kindly leave Bartholomew alone. W.</i></p><p><small>in Elenwë\'s hand, with a pencilled addition in very old copperplate</small></p>';

  // ------------------------------------------------------------ helpers (BathHelpers, addHelper) and the second-attendant slot
  const helpers = [];
  function callHelpers(fn, a, b) { for (const h of helpers) { const f = h.inst && h.inst[fn]; if (!f) continue; try { f.call(h.inst, a, b); } catch (e) { if (!h.err[fn]) { h.err[fn] = 1; console.warn('[LB] helper ' + h.id + '.' + fn + ' failed', e); } } } }
  const api = () => ({ E, FOLK, sc, hands: LB.hands, hold: LB.hold, say, look, V: LB.V, prop: LB.prop, seat: sc.seat, scene: G, STEPS, slots: LB.slots, spots: LB.spots, LB });
  function addHelper(h) {
    if (!h || !h.id) return null; if (h.name) LB.names[h.id] = h.name;
    const rec = { id: h.id, inst: null, err: {} };
    try { rec.inst = (h.setup && h.setup(api())) || {}; } catch (e) { console.warn('[LB] helper ' + h.id + ' setup failed', e); rec.inst = {}; }
    helpers.push(rec); return rec.inst;
  }
  function addAttendant(opts) {
    return LB.addAttendant(opts).then(e => { if (e) { const lines = opts.lines || (window.BATH_SECOND_LINES || {})[opts.id]; if (lines) LB.secondLines[opts.id] = lines; } return e; });
  }
  ready().then(() => {
    const list = window.BathHelpers || []; window.BathHelpers = list;
    const take = h => { if (!h || !LB.alive) return; if (h.attendant) addAttendant(h.attendant); if (h.setup) addHelper(h); };
    for (const h of list.splice(0)) take(h);
    // later pushes still work: they are taken at once (the array stays empty)
    list.push = function () { for (const h of arguments) take(h); return 0; };
  });

  window.__bathhouse = { sc, FOLK, next, sit, standUp, basin, play: usePlay, get playLabel() { return play && sc.busy ? play.label : null; }, STEPS, slots: LB.slots, spots: LB.spots, addHelper, addAttendant, ensure, say, look,
    get bubbles() { return LB.water.bubbles; }, get foam() { return LB.water.foam; }, get vs() { return LB.vs || null; }, LB };

  // ------------------------------------------------------------ resting: sit on the settee, a pouf or the tub's rim, just to sit. The eye lowers to a seated height and the view stays free;
  // a step, or the 'stand up' prompt, and you are up again. (The wash itself is the other kind of sitting, above.) Nothing here changes the wash's state.
  const rest = { on: false, seat: null, ret: null, up: 0 };
  const RSEATS = [
    { id: 'settee', label: 'sit on the settee', box: [1.0, 0.5, 0.9, 3.20, 0.62, 5.85], x: 3.20, z: 5.95, y: 0.44, yaw: PI, out: [3.20, 5.10], solid: 'settee' },
    { id: 'poufE', label: 'sit on the pouf', box: [0.5, 0.45, 0.5, 3.95, 0.45, 6.50], x: 3.95, z: 6.50, y: 0.42, yaw: 0, out: [3.95, 6.05] },
    { id: 'poufW', label: 'sit on the pouf', box: [0.5, 0.45, 0.5, 2.45, 0.45, 6.50], x: 2.45, z: 6.50, y: 0.42, yaw: 0, out: [2.45, 6.05] },
    { id: 'rimE', label: 'sit on the edge of the bath', box: [0.9, 0.3, 0.5, 4.10, 0.2, 1.40], x: 4.10, z: 1.40, y: 0.04, yaw: PI / 2, out: [4.10, 1.40] },
    { id: 'rimW', label: 'sit on the edge of the bath', box: [0.9, 0.3, 0.5, 2.30, 0.2, 1.40], x: 2.30, z: 1.40, y: 0.04, yaw: -PI / 2, out: [2.30, 1.40] } ];
  const sitRest = r => { if (rest.on || sc.on || sc.busy) return; rest.on = true; rest.seat = r; rest.up = 0; rest.ret = { eye: P.eye, yaw: P.yaw, pitch: P.pitch };
    if (r.solid) col(r.solid).on = false; P.vx = P.vz = 0; P.x = r.x; P.z = r.z; P.y = r.y; P.yaw = r.yaw; P.pitch = 0; };
  const standRest = () => { if (!rest.on) return; const r = rest.seat; rest.on = false; rest.seat = null; P.x = r.out[0]; P.z = r.out[1]; P.y = ground(P.x, P.z); P.vx = P.vz = 0; P.eye = 1.62;
    if (r.solid) col(r.solid).on = true; };
  for (const r of RSEATS) LB.use1(hitBox(...r.box), r.label, () => sitRest(r), { enabled: () => !rest.on && !sc.on && !sc.busy && !walking, range: 2.4 });
  const restPrompt = hitBox(1.4, 0.6, 0.05, 0, 0, 0);
  LB.use1(restPrompt, 'stand up', standRest, { enabled: () => rest.on, range: 3 });
  const restFrame = dt => { restPrompt.position.copy(PROMPT_AT).applyQuaternion(E.camera.quaternion).add(E.camera.position); restPrompt.quaternion.copy(E.camera.quaternion);
    if (!rest.on) return; const r = rest.seat;
    if (sc.on || sc.busy) { standRest(); return; }
    rest.up += dt; if (rest.up > 0.6 && (Math.abs(P.vx) + Math.abs(P.vz) > 0.15 || Math.hypot(P.x - r.x, P.z - r.z) > 0.06)) { standRest(); return; }      // a step is enough
    P.x = r.x; P.z = r.z; P.y = r.y; P.vx = P.vz = 0; P.eye += (r.y + 0.62 - P.eye) * (1 - Math.exp(-7 * dt)); };

  Object.assign(window.__bathhouse, { rest, sitRest, standRest, RSEATS });

  // ------------------------------------------------------------ per frame: hold the player in the seat, clamp the look, lean and sway, the wipe
  const fwd = new T.Vector3(); let scrubT = 0;
  return {
    update(dt, t) {
      wireRuntime(); restFrame(dt);
      prompt.position.copy(PROMPT_AT).applyQuaternion(E.camera.quaternion).add(E.camera.position); prompt.quaternion.copy(E.camera.quaternion);
      if (sc.on && !walking && !sc.pipeActive) {
        P.x = sc.seat.x; P.z = sc.seat.z; P.vx = P.vz = 0;
        const dy = Math.atan2(Math.sin(P.yaw - sc.yaw), Math.cos(P.yaw - sc.yaw)); P.yaw = sc.yaw + LB.clamp(dy, -0.6, 0.6); P.pitch = LB.clamp(P.pitch, sc.pitch - 0.45, sc.pitch + 0.45);
        if (sc.lean > 0.001 || sc.wob > 0.001) { const c = E.camera; fwd.set(-Math.sin(sc.seat.yaw), 0, -Math.cos(sc.seat.yaw));
          c.position.addScaledVector(fwd, 0.10 * sc.lean); c.position.y -= 0.05 * sc.lean; c.position.x += Math.sin(t * 6.1) * 0.012 * sc.wob; }
      }
      if (face.on) { face.t += dt; const c = E.camera; c.position.y -= 0.05 * Math.min(1, face.t / 0.3);
        face.L.copy(face.lo).applyQuaternion(c.quaternion).add(c.position); face.R.copy(face.ro).applyQuaternion(c.quaternion).add(c.position); }
      if (wipe.on) { wipe.t += dt; const a = (wipe.t / 1.4) * PI * 2, u = 0.5 + Math.sin(a) * 0.15, v = 0.34 + Math.sin(2 * a) * 0.07;
        LB.mirror.worldAt(u, v, wipe.target); LB.mirror.wipe(u, v, 0.10); scrubT -= dt; if (scrubT <= 0) { scrubT = 0.3; LB.snd.scrub(0.05); } }
      if (helpers.length) for (const h of helpers) { const f = h.inst && h.inst.update; if (!f) continue; try { f.call(h.inst, dt, t); } catch (e) { if (!h.err.update) { h.err.update = 1; console.warn('[LB] helper ' + h.id + '.update failed', e); } } }
    },
    onMood() {},
    dispose() {
      if (fadeEl) fadeEl.style.opacity = '';
      const R = window.PipeRitual && window.PipeRitual.hosted; if (R && R.E === E && R.r) try { R.r.dispose(); } catch (e) {}
      if (window.BathHelpers) try { delete window.BathHelpers.push; } catch (e) {}
      callHelpers('dispose'); helpers.length = 0; play = null; face.on = wipe.on = false; if (lookTw) lookTw.cancel();
    },
  };
};
})();
