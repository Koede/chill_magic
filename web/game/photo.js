/* Wrenhaven photo mode: a free camera and a shutter.
 * Open it from the pause menu or with F. The room keeps running (the rain, the fire, the people), your hands are taken
 * off the room, and the camera comes loose. Controls: W A S D fly, Q down, E up, Shift faster, drag or right stick to
 * turn, wheel or the slider for the lens (field of view), H shows or hides the room's own buttons, Enter, Space or C takes the
 * picture (saved as a PNG), Esc or B comes back. Gamepad and touch buttons do the same.
 * The free camera needs a room that shows its camera (today the circle room does). Other rooms get a still-camera: the
 * room's buttons hide and the shutter works, but the view stays where you stand. */
(function () {
  'use strict';
  var W = window.Wrenhaven = window.Wrenhaven || {}, I = W.input;
  var root = document.getElementById('photo'), el = W.menu && W.menu.el; if (!root || !el) return;
  var st = null;                                       // active session
  var held = {}, DEG = Math.PI / 180;

  function bigCanvas(w) { var best = null, a = 0; Array.prototype.forEach.call(w.document.querySelectorAll('canvas'), function (c) { var s = c.width * c.height; if (s > a) { a = s; best = c; } }); return best; }
  function hideHud(s, on) {
    var b = s.w.document.body; if (!b) return;
    Array.prototype.forEach.call(b.children, function (c) {
      if (c.tagName === 'SCRIPT' || c.tagName === 'STYLE' || c.contains(s.canvas)) return;
      if (on) { if (!c.__phVis) c.__phVis = [c.style.visibility]; c.style.visibility = 'hidden'; }
      else if (c.__phVis) { c.style.visibility = c.__phVis[0]; delete c.__phVis; }
    });
    s.hud = !on;
  }

  function enter() {
    if (st) return;
    var w = I.win(); if (!w) return;
    try { if (w.document.pointerLockElement) w.document.exitPointerLock(); } catch (e) {}
    var room = w.__room, cam = room && room.cam && room.cam.position && room.cam.rotation ? room.cam : null, canvas = bigCanvas(w);
    st = { w: w, cam: cam, canvas: canvas, hud: true, fov0: cam && cam.fov, last: performance.now(), shot: 0 };
    if (cam) {
      var T = Object.getPrototypeOf(cam.position), E = Object.getPrototypeOf(cam.rotation);
      st.p = { x: cam.position.x, y: cam.position.y, z: cam.position.z }; st.yaw = cam.rotation.y; st.pitch = cam.rotation.x; st.fov = cam.fov;
      st.posCopy = T.copy; st.rotSet = E.set;
      cam.position.copy = function () { return st ? T.set.call(this, st.p.x, st.p.y, st.p.z) : T.copy.apply(this, arguments); };   // the room asks for its own place every frame: answer with ours
      cam.rotation.set = function (x, y, z) { return st ? E.set.call(this, st.pitch, st.yaw, 0) : E.set.call(this, x, y, z); };
    }
    root.hidden = false; root.classList.toggle('free', !!cam); render(); hideHud(st, true);
    document.body.classList.add('photo');
    root.focus(); st.raf = requestAnimationFrame(tick);
  }
  function exit() {
    if (!st) return; var s = st; st = null; cancelAnimationFrame(s.raf);
    try {
      if (s.cam) { delete s.cam.position.copy; delete s.cam.rotation.set; s.cam.fov = s.fov0; s.cam.updateProjectionMatrix(); }
      hideHud(s, false);
    } catch (e) { console.warn('[photo] exit', e); }
    for (var k in held) held[k] = false; pad.fw = pad.sd = pad.up = pad.rx = pad.ry = 0; pad.fast = false;
    root.hidden = true; document.body.classList.remove('photo'); root.innerHTML = '';
    try { s.w.focus(); } catch (e) {}
  }

  function render() {
    root.innerHTML = '';
    var free = root.classList.contains('free'), bar = el('div', { class: 'bar' });
    var shut = el('button', { class: 'shutter', type: 'button', 'aria-label': 'Take picture', title: 'Take picture (Enter)' }), hud = el('button', { class: 'btn', type: 'button', text: 'Buttons' }), out = el('button', { class: 'btn', type: 'button', text: 'Done' });
    shut.addEventListener('click', shoot); hud.addEventListener('click', function () { hideHud(st, st.hud); }); out.addEventListener('click', exit);
    bar.appendChild(hud);
    if (free) {
      var lens = el('input', { type: 'range', min: 25, max: 100, step: 1, 'aria-label': 'Lens (field of view)' }); lens.value = st.fov;
      lens.addEventListener('input', function () { st.fov = +lens.value; applyFov(); });
      bar.appendChild(el('label', { text: 'Lens ' }, [lens]));
    }
    bar.appendChild(shut); bar.appendChild(out); root.appendChild(bar);
    root.appendChild(el('p', { class: 'tip', text: free ? 'W A S D fly · Q down · E up · drag to look · wheel for the lens · Enter takes it · Esc is done' : 'This room’s camera is fixed. The buttons are hidden and the shutter works. Enter takes it · Esc is done.' }));
    if (free && (/[?&]touch=1/.test(location.search) || matchMedia('(pointer: coarse)').matches)) {
      var pad = el('div', { class: 'dpad' });
      [['W', '▲'], ['S', '▼'], ['A', '◀'], ['D', '▶'], ['KeyE', '⤒'], ['KeyQ', '⤓']].forEach(function (b) {
        var code = b[0].length === 1 ? 'Key' + b[0] : b[0], x = el('button', { type: 'button', text: b[1], 'aria-label': code });
        x.addEventListener('pointerdown', function (e) { e.preventDefault(); held[code] = true; x.setPointerCapture(e.pointerId); });
        ['pointerup', 'pointercancel'].forEach(function (t) { x.addEventListener(t, function () { held[code] = false; }); }); pad.appendChild(x); });
      root.appendChild(pad);
    }
  }
  function applyFov() { if (st && st.cam) { st.cam.fov = st.fov; st.cam.updateProjectionMatrix(); } }

  /* Getting the picture to the player. On the published page (a claude.ai artifact) a page may not start a download itself:
   * it has to ask the viewer's `downloads` capability, which the publish step declares (docs/publishing.md). Anywhere else
   * there is no such thing and an ordinary download link does it. */
  // The game may sit in a frame of the published page (publish/index.html), so look up the same-origin frame chain for it.
  var cl = (function () { var w = window; for (var i = 0; i < 4 && w; i++) { try { if (w.claude && w.claude.use) return w.claude; } catch (e) { return null; } if (w === w.parent) break; w = w.parent; } return null; })();
  var host = cl ? cl.use('downloads').catch(function () { return null; }) : null;
  function link(url, name) { var a = document.createElement('a'); a.href = url; a.download = name; document.body.appendChild(a); a.click(); a.remove(); }
  function tell(text) { var t = root.querySelector('.tip'); if (t) t.textContent = text; }
  function save(url, name) {
    if (!host) return link(url, name);
    host.then(function (d) {
      if (!d) return link(url, name);
      var raw = atob(url.slice(url.indexOf(',') + 1)), bytes = new Uint8Array(raw.length); for (var i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
      return d.save({ filename: name, data: new Blob([bytes], { type: 'image/png' }) });
    }).catch(function (e) { console.warn('[photo] save', e && e.code, e && e.message); tell(e && e.code === 'declined' ? 'The picture was not saved.' : 'The picture could not be saved just now. Try again in a moment.'); });
  }

  function shoot() {
    if (!st || !st.canvas) return; var s = st, c = s.canvas;
    s.w.requestAnimationFrame(function () {                         // after the room has drawn this frame, while its picture is still on the canvas
      var url; try { url = c.toDataURL('image/png'); } catch (e) { console.warn('[photo] capture', e); return; }
      var d = new Date(), z = function (n) { return (n < 10 ? '0' : '') + n; };
      save(url, 'wrenhaven-' + d.getFullYear() + z(d.getMonth() + 1) + z(d.getDate()) + '-' + z(d.getHours()) + z(d.getMinutes()) + z(d.getSeconds()) + '.png'); s.shot++;
      var f = el('div', { class: 'flash' }); root.appendChild(f); setTimeout(function () { f.remove(); }, 400);
      document.dispatchEvent(new CustomEvent('wrenhaven:photo', { detail: { n: s.shot } }));
    });
  }

  function turn(dx, dy) { if (!st || !st.cam) return; var s = W.settings ? W.settings.get() : { sens: 1, invertY: false }; st.yaw -= dx * 0.0035 * s.sens; st.pitch = Math.max(-1.5, Math.min(1.5, st.pitch - dy * 0.0035 * s.sens * (s.invertY ? -1 : 1))); }
  function move(fw, sd, up, dt, fast) {
    if (!st || !st.cam) return; var sp = (fast ? 4.5 : 1.6) * dt, cy = Math.cos(st.yaw), sy = Math.sin(st.yaw), cp = Math.cos(st.pitch), sp2 = Math.sin(st.pitch);
    st.p.x += (-sy * cp * fw + cy * sd) * sp; st.p.y += (sp2 * fw + up) * sp; st.p.z += (-cy * cp * fw - sy * sd) * sp;
  }
  var pad = { fw: 0, sd: 0, up: 0, fast: false, rx: 0, ry: 0 };
  function tick(now) {
    if (!st) return; st.raf = requestAnimationFrame(tick);
    var dt = Math.min(0.1, (now - st.last) / 1000); st.last = now;
    var fw = (held.KeyW ? 1 : 0) - (held.KeyS ? 1 : 0) + pad.fw, sd = (held.KeyD ? 1 : 0) - (held.KeyA ? 1 : 0) + pad.sd, up = (held.KeyE ? 1 : 0) - (held.KeyQ ? 1 : 0) + pad.up;
    move(fw, sd, up, dt, held.ShiftLeft || held.ShiftRight || pad.fast);
    if (pad.rx || pad.ry) turn(pad.rx * 650 * dt, pad.ry * 650 * dt);
  }

  root.setAttribute('tabindex', '-1');
  root.addEventListener('keydown', function (e) {
    e.stopPropagation(); if (e.ctrlKey || e.metaKey || e.altKey) return;
    if (e.code === 'Escape') { e.preventDefault(); exit(); return; }
    if (e.code === 'Enter' || e.code === 'Space' || e.code === 'KeyC') { if (!/^(BUTTON|INPUT)$/.test(e.target.tagName) || e.code === 'KeyC') { e.preventDefault(); if (!e.repeat) shoot(); } return; }
    if (e.code === 'KeyH') { if (!e.repeat) hideHud(st, st.hud); return; }
    if (/^(Key[WASDEQ]|Shift(Left|Right))$/.test(e.code)) { held[e.code] = true; e.preventDefault(); }
  });
  root.addEventListener('keyup', function (e) { held[e.code] = false; });
  root.addEventListener('blur', function () { for (var k in held) held[k] = false; });
  var drag = null;
  root.addEventListener('pointerdown', function (e) { if (e.target !== root) return; drag = { id: e.pointerId, x: e.clientX, y: e.clientY }; root.setPointerCapture(e.pointerId); root.focus(); });
  root.addEventListener('pointermove', function (e) { if (!drag || e.pointerId !== drag.id) return; turn(e.clientX - drag.x, e.clientY - drag.y); drag.x = e.clientX; drag.y = e.clientY; });
  ['pointerup', 'pointercancel'].forEach(function (t) { root.addEventListener(t, function () { drag = null; }); });
  root.addEventListener('wheel', function (e) { if (!st || !st.cam) return; e.preventDefault(); st.fov = Math.max(25, Math.min(100, st.fov + e.deltaY * 0.03)); applyFov(); var r = root.querySelector('input[type=range]'); if (r) r.value = st.fov; }, { passive: false });

  W.photo = {
    get active() { return !!st; }, enter: enter, exit: exit, toggle: function () { st ? exit() : enter(); }, shoot: shoot,
    axes: function (lx, ly, rx, ry, vertical, fast) { pad.sd = lx; pad.fw = -ly; pad.rx = rx; pad.ry = ry; pad.up = vertical; pad.fast = fast; }
  };
  W.menu.pauseItems = W.menu.pauseItems || [];
  W.menu.pauseItems.push({ label: 'Photo mode', run: function () { W.menu.close(); enter(); } });
})();
