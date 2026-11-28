// Lantern Bath module SOUND: small synthesised voices (pops, pours, giggles, sighs) on the kit's own audio context, recorded
// one-shots through E.sfx, and the room's loops (surface, auto-scrub, foam fizz, Wynn's drift).
// SKELETON STUB: every LB.snd function exists and is guarded; the recorded ones play, the synthesised ones are silent.
(function () { 'use strict';
const LB = window.LB = window.LB || { modules: {} }; LB.modules = LB.modules || {};
LB.modules.sound = function (LB) {
  const E = LB.E;
  const A = () => (E.amb && E.amb.started && E.amb.sfx) ? E.amb : null;
  const nop = () => {};
  LB.snd = {
    pop: nop, scrub: nop, pour: nop, splash: nop, giggle: nop, sigh: nop, chime: nop, tap: nop,
    cloth(level) { E.sfx('foley/cloth_blanket_', { variants: 2, volume: level === undefined ? 0.5 : level }); },
    voice(name, opts) { const a = A(); if (a) try { a.sfx(name, opts); } catch (e) {} },
    file(path, opts) { E.sfx(path, opts); },
    ready: () => !!A(),
  };
  return { update() {}, onMood() {}, dispose() {} };
};
})();
