/* Wrenhaven gamepad. Reads a standard-layout controller and speaks to the room the way a keyboard and mouse would,
 * so every room works without knowing about it:
 *   left stick  W A S D          right stick  look (turns the view)     L3 / LT  hurry (Shift)
 *   A  use (E)    B  back (Escape)    X  sound (M)    Y  hour (T)    D-pad up/down  menu choices (arrows)
 *   Start  pause menu
 * While a menu is open the pad drives it: D-pad or stick to move, left/right to change a slider, A to press, B to close. */
(function () {
  'use strict';
  var W = window.Wrenhaven = window.Wrenhaven || {}, held = {}, prev = [], lookDrag = null, mTime = 0;
  var DEAD = 0.3, LOOKDEAD = 0.15;

  function frameWin() { var v = document.getElementById('visit'), h = document.getElementById('home'); try { return (v.hidden ? h : v).contentWindow; } catch (e) { return null; } }
  function pads(w) { var out = []; [w, window].forEach(function (x) { try { var l = x && x.navigator.getGamepads && x.navigator.getGamepads(); for (var i = 0; l && i < l.length; i++) if (l[i] && l[i].connected && !out.some(function (o) { return o.index === l[i].index; })) out.push(l[i]); } catch (e) {} }); return out; }
  function key(w, code, down) {
    if (!!held[code] === down) return; held[code] = down;
    try { w.dispatchEvent(new w.KeyboardEvent(down ? 'keydown' : 'keyup', { code: code, key: code === 'Escape' ? 'Escape' : code.replace('Key', '').toLowerCase(), bubbles: true, cancelable: true })); } catch (e) {}
  }
  function tap(w, code) { key(w, code, true); key(w, code, false); }
  function releaseAll(w) { Object.keys(held).forEach(function (c) { if (held[c]) key(w, c, false); }); if (lookDrag) endLook(w); }

  function startLook(w) {
    var c = w.document.querySelector('canvas'); if (!c) return false;
    var r = c.getBoundingClientRect(); lookDrag = { c: c, x: r.left + r.width / 2, y: r.top + r.height / 2 };
    c.dispatchEvent(new w.MouseEvent('mousedown', { clientX: lookDrag.x, clientY: lookDrag.y, bubbles: true }));
    return true;
  }
  function endLook(w) { var d = lookDrag; lookDrag = null; if (d) try { w.dispatchEvent(new w.MouseEvent('mouseup', { clientX: d.x, clientY: d.y, bubbles: true })); } catch (e) {} }
  function lookBy(w, dx, dy) {                     // dx, dy in room "mouse pixels", already scaled by the player's settings
    if (w.document.pointerLockElement) { var s0 = W.settings ? W.settings.get() : { sens: 1 }; w.dispatchEvent(new w.MouseEvent('mousemove', { movementX: dx / s0.sens, movementY: dy / s0.sens, bubbles: true })); return; }   // the bridge scales these again
    if (!lookDrag && !startLook(w)) return;
    lookDrag.x += dx; lookDrag.y += dy; w.dispatchEvent(new w.MouseEvent('mousemove', { clientX: lookDrag.x, clientY: lookDrag.y, bubbles: true }));
  }
  function look(w, ax, ay, dt) {
    var s = W.settings ? W.settings.get() : { sens: 1, invertY: false }, k = 900 * dt * s.sens;
    lookBy(w, ax * Math.abs(ax) * k, ay * Math.abs(ay) * k * (s.invertY ? -1 : 1));
  }

  /* ---- menus ---- */
  function menuStep(g, edge) {
    var menu = document.getElementById('menu'), act = document.activeElement;
    var items = Array.prototype.slice.call(menu.querySelectorAll('button, input, select')), i = items.indexOf(act);
    if (edge(13) || edge(12) || edge('v', -1) || edge('v', 1)) {
      var dir = (edge(13) || edge('v', 1)) ? 1 : -1; if (i < 0) i = 0; else i = (i + dir + items.length) % items.length; items[i].focus();
    }
    var h = edge('h', -1) ? -1 : edge('h', 1) ? 1 : edge(14) ? -1 : edge(15) ? 1 : 0;
    if (h && act) {
      if (act.type === 'range') { h > 0 ? act.stepUp() : act.stepDown(); act.dispatchEvent(new Event('input', { bubbles: true })); }
      else if (act.tagName === 'SELECT') { var n = Math.max(0, Math.min(act.options.length - 1, act.selectedIndex + h)); act.selectedIndex = n; act.dispatchEvent(new Event('change', { bubbles: true })); }
    }
    if (edge(0) && act) act.click();
    if (edge(1) || edge(9)) W.menu.close();
  }

  var last = performance.now();
  function frame(now) {
    requestAnimationFrame(frame);
    var dt = Math.min(0.1, (now - last) / 1000); last = now;
    var w = frameWin(), list = pads(w), g = list[0];
    if (!g) { if (prev.length) { prev = []; if (w) releaseAll(w); } return; }
    var b = function (i) { return !!(g.buttons[i] && g.buttons[i].pressed); }, lx = g.axes[0] || 0, ly = g.axes[1] || 0, rx = g.axes[2] || 0, ry = g.axes[3] || 0;
    var was = prev[g.index] || { b: [], lx: 0, ly: 0 };
    var edge = function (i, dir) {
      if (i === 'h') return dir < 0 ? (lx < -0.6 && was.lx >= -0.6) : (lx > 0.6 && was.lx <= 0.6);
      if (i === 'v') return dir < 0 ? (ly < -0.6 && was.ly >= -0.6) : (ly > 0.6 && was.ly <= 0.6);
      return b(i) && !was.b[i];
    };
    if (W.photo && W.photo.active) {
      if (w) releaseAll(w);
      W.photo.axes(Math.abs(lx) > DEAD ? lx : 0, Math.abs(ly) > DEAD ? ly : 0, Math.abs(rx) > LOOKDEAD ? rx : 0, Math.abs(ry) > LOOKDEAD ? ry : 0, (b(7) ? 1 : 0) - (b(6) ? 1 : 0), b(10));
      if (edge(0) || edge(5)) W.photo.shoot(); if (edge(1) || edge(9)) W.photo.exit(); if (edge(3)) { var h = document.querySelector('#photo .bar .btn'); if (h) h.click(); }
    }
    else if (W.menu && W.menu.isOpen) { if (w) releaseAll(w); menuStep(g, edge); }
    else if (w) {
      if (edge(9)) { releaseAll(w); W.menu && W.menu.open('pause'); }
      else {
        key(w, 'KeyW', ly < -DEAD); key(w, 'KeyS', ly > DEAD); key(w, 'KeyA', lx < -DEAD); key(w, 'KeyD', lx > DEAD);
        key(w, 'ShiftLeft', b(10) || b(6) || Math.hypot(lx, ly) > 0.92);
        if (edge(0)) tap(w, 'KeyE'); if (edge(1)) tap(w, 'Escape'); if (edge(2)) tap(w, 'KeyM'); if (edge(3)) tap(w, 'KeyT');
        if (edge(12)) tap(w, 'ArrowUp'); if (edge(13)) tap(w, 'ArrowDown');
        if (Math.hypot(rx, ry) > LOOKDEAD) look(w, rx, ry, dt); else if (lookDrag) endLook(w);
      }
    }
    prev[g.index] = { b: g.buttons.map(function (x) { return x.pressed; }), lx: lx, ly: ly };
  }
  requestAnimationFrame(frame);
  window.addEventListener('gamepadconnected', function () { if (W.say) W.say('Controller connected'); });
  W.pad = { held: held };
  W.input = { win: frameWin, key: key, tap: tap, lookBy: lookBy, endLook: endLook, releaseAll: releaseAll };   // also used by touch.js
})();
