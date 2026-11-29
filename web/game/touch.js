/* Wrenhaven touch controls: a thumb stick on the left, a look pad on the right and a use button, drawn over any room.
 * Only on touch screens (or with ?touch=1). Uses the same key and mouse messages as the gamepad (see pad.js), so a room
 * needs nothing from it. The middle and the bottom row of the screen stay free for the room's own buttons.
 *   left stick  W A S D (far out = hurry)     right pad  look     round button  use (E)     the gear  pause menu */
(function () {
  'use strict';
  var W = window.Wrenhaven = window.Wrenhaven || {}, I = W.input;
  var on = /[?&]touch=1/.test(location.search) || (window.matchMedia && matchMedia('(pointer: coarse)').matches);
  if (!on || !I) return;
  var root = document.getElementById('touch'); if (!root) return;
  root.hidden = false;
  var stick = root.querySelector('.stick'), knob = root.querySelector('.knob'), lookZone = root.querySelector('.lookzone'), use = root.querySelector('.use');
  var R = 55, DEAD = 0.3;

  function w() { return I.win(); }
  function menuOpen() { return W.menu && W.menu.isOpen; }

  // ---- stick ----
  var sp = null;
  function setKeys(x, y) { var win = w(); if (!win) return; var m = Math.hypot(x, y);
    I.key(win, 'KeyW', y < -DEAD); I.key(win, 'KeyS', y > DEAD); I.key(win, 'KeyA', x < -DEAD); I.key(win, 'KeyD', x > DEAD); I.key(win, 'ShiftLeft', m > 1.15); }
  stick.addEventListener('pointerdown', function (e) { if (sp !== null || menuOpen()) return; sp = { id: e.pointerId, x: e.clientX, y: e.clientY }; stick.setPointerCapture(e.pointerId); stick.classList.add('on');
    stick.style.setProperty('--ox', e.clientX + 'px'); stick.style.setProperty('--oy', e.clientY + 'px'); knob.style.transform = 'translate(0,0)'; e.preventDefault(); });
  stick.addEventListener('pointermove', function (e) { if (!sp || e.pointerId !== sp.id) return; var dx = (e.clientX - sp.x) / R, dy = (e.clientY - sp.y) / R, m = Math.hypot(dx, dy), c = m > 1 ? 1 / m : 1;
    knob.style.transform = 'translate(' + dx * c * R + 'px,' + dy * c * R + 'px)'; setKeys(dx, dy); });
  function stickEnd(e) { if (!sp || e.pointerId !== sp.id) return; sp = null; stick.classList.remove('on'); var win = w(); if (win) { setKeys(0, 0); } }
  stick.addEventListener('pointerup', stickEnd); stick.addEventListener('pointercancel', stickEnd);

  // ---- look ----
  var lp = null;
  lookZone.addEventListener('pointerdown', function (e) { if (lp !== null || menuOpen()) return; lp = { id: e.pointerId, x: e.clientX, y: e.clientY, t: performance.now(), moved: 0 }; lookZone.setPointerCapture(e.pointerId); e.preventDefault(); });
  lookZone.addEventListener('pointermove', function (e) { if (!lp || e.pointerId !== lp.id) return; var s = W.settings ? W.settings.get() : { sens: 1, invertY: false }, win = w(); if (!win) return;
    var dx = e.clientX - lp.x, dy = e.clientY - lp.y; lp.x = e.clientX; lp.y = e.clientY; lp.moved += Math.abs(dx) + Math.abs(dy);
    I.lookBy(win, dx * 1.6 * s.sens, dy * 1.6 * s.sens * (s.invertY ? -1 : 1)); });
  function lookEnd(e) { if (!lp || e.pointerId !== lp.id) return; var win = w(), tap = lp.moved < 10 && performance.now() - lp.t < 350; lp = null; if (win) { I.endLook(win); } }
  lookZone.addEventListener('pointerup', lookEnd); lookZone.addEventListener('pointercancel', lookEnd);

  // ---- use ----
  use.addEventListener('pointerdown', function (e) { e.preventDefault(); if (menuOpen()) return; var win = w(); if (win) I.tap(win, 'KeyE'); });

  // the stick and look pad get out of the way of menus, and let go of keys when one opens
  document.addEventListener('wrenhaven:menuclosed', function () { root.classList.remove('hide'); });
  // the circle room opens on a title card with a text field: keep the pads off it until the room has started
  function waiting() { try { var r = w().__room; return !!(r && r.S && !r.S.started); } catch (e) { return false; } }
  setInterval(function () { root.classList.toggle('hide', !!menuOpen()); root.classList.toggle('idle', waiting()); if (menuOpen() && sp) { sp = null; stick.classList.remove('on'); } }, 200);
})();
