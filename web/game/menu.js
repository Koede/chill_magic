/* Wrenhaven shell menus. One overlay, several views. Views register with Wrenhaven.menu.view(name, build(card, api)).
 * open(name) shows a view and lets go of the mouse; close() gives the room back its keyboard.
 * Settings (this file) write to Wrenhaven.settings, which game/bridge.js applies to the room that is showing. */
(function () {
  'use strict';
  var W = window.Wrenhaven = window.Wrenhaven || {}, S = W.settings;
  var root = document.getElementById('menu'), views = {}, cur = null;
  function el(tag, attrs, kids) { var e = document.createElement(tag); for (var k in (attrs || {})) { if (k === 'text') e.textContent = attrs[k]; else e.setAttribute(k, attrs[k]); } (kids || []).forEach(function (c) { e.appendChild(c); }); return e; }
  function frameWin() { var v = document.getElementById('visit'), h = document.getElementById('home'); try { return (v.hidden ? h : v).contentWindow; } catch (e) { return null; } }
  function release() { try { var w = frameWin(); if (w && w.document.pointerLockElement) w.document.exitPointerLock(); if (document.pointerLockElement) document.exitPointerLock(); } catch (e) {} }

  var api = {
    el: el,
    view: function (name, build) { views[name] = build; },
    get isOpen() { return !root.hidden; }, get current() { return cur; },
    open: function (name) {
      if (!views[name]) return false;
      release(); if (name === 'pause' && W.bridge) W.bridge.pause(true); cur = name; root.innerHTML = ''; var card = el('div', { class: 'card', role: 'dialog', 'aria-modal': 'true', 'aria-label': name, tabindex: '-1' });
      root.appendChild(card); views[name](card, api); root.hidden = false;
      var f = card.querySelector('button.primary, button, input, select'); (f || card).focus();
      return true;
    },
    close: function () {
      if (root.hidden) return; if (W.bridge) W.bridge.pause(false); root.hidden = true; root.innerHTML = ''; cur = null;
      var w = frameWin(); try { if (w) w.focus(); } catch (e) {}
      document.dispatchEvent(new Event('wrenhaven:menuclosed'));
    }
  };
  W.menu = api;
  root.addEventListener('keydown', function (e) { e.stopPropagation(); if (e.key === 'Escape') { e.preventDefault(); api.close(); } });
  root.addEventListener('pointerdown', function (e) { if (e.target === root) api.close(); });

  /* ---------------- settings ---------------- */
  function slider(label, key, min, max, step, fmt, hint) {
    var id = 'set-' + key, out = el('output', { for: id }), inp = el('input', { type: 'range', id: id, min: min, max: max, step: step });
    function show() { out.textContent = fmt(+inp.value); }
    inp.value = S.get()[key]; show();
    inp.addEventListener('input', function () { var p = {}; p[key] = +inp.value; S.set(p); show(); });
    var l = el('label', { for: id, text: label }); if (hint) l.appendChild(el('small', { text: hint }));
    return el('div', { class: 'row' }, [l, inp, out]);
  }
  api.view('settings', function (card) {
    var cur = S.get(), pct = function (v) { return Math.round(v * 100) + '%'; };
    card.appendChild(el('h2', { text: 'Settings' }));
    var q = el('select', { id: 'set-quality' }); [['low', 'Low (soft, light on the machine)'], ['medium', 'Medium'], ['high', 'High (sharpest, most film)']].forEach(function (o) { var op = el('option', { value: o[0], text: o[1] }); if (o[0] === cur.quality) op.selected = true; q.appendChild(op); });
    q.addEventListener('change', function () { S.set({ quality: q.value }); });
    var ql = el('label', { for: 'set-quality', text: 'Picture quality' }); ql.appendChild(el('small', { text: 'Sharpness and the circle room’s film look.' }));
    card.appendChild(el('div', { class: 'row' }, [ql, q]));
    card.appendChild(slider('Volume', 'master', 0, 1, 0.05, pct, 'Everything you hear. 80% is the room’s own mix.'));
    var mu = el('input', { type: 'checkbox', id: 'set-muted' }); mu.checked = cur.muted; mu.addEventListener('change', function () { S.set({ muted: mu.checked }); });
    card.appendChild(el('div', { class: 'row' }, [el('label', { for: 'set-muted', text: 'Mute' }), mu]));
    card.appendChild(slider('Mouse look speed', 'sens', 0.25, 2.5, 0.05, function (v) { return v.toFixed(2) + '×'; }, 'How far the view turns when you move the mouse.'));
    var iv = el('input', { type: 'checkbox', id: 'set-invertY' }); iv.checked = cur.invertY; iv.addEventListener('change', function () { S.set({ invertY: iv.checked }); });
    card.appendChild(el('div', { class: 'row' }, [el('label', { for: 'set-invertY', text: 'Invert vertical look' }), iv]));
    var reset = el('button', { class: 'btn', type: 'button', text: 'Reset' }), done = el('button', { class: 'btn primary', type: 'button', text: 'Done' });
    reset.addEventListener('click', function () { S.reset(); api.open('settings'); }); done.addEventListener('click', api.close);
    card.appendChild(el('div', { class: 'btns' }, [reset, done]));
  });

  /* ---------------- pause and controls ---------------- */
  api.view('pause', function (card) {
    card.appendChild(el('h2', { text: 'Paused' }));
    card.appendChild(el('p', { text: 'The rain keeps for you. Nothing here is lost.', style: 'opacity:.7;margin:0 0 6px' }));
    var col = el('div', { style: 'display:grid;gap:10px;margin-top:10px' });
    [['Resume', api.close, 1], ['Settings', function () { api.open('settings'); }], ['Controls', function () { api.open('controls'); }]].forEach(function (b) {
      var x = el('button', { class: 'btn' + (b[2] ? ' primary' : ''), type: 'button', text: b[0] }); x.addEventListener('click', b[1]); col.appendChild(x); });
    (api.pauseItems || []).forEach(function (b) { var x = el('button', { class: 'btn', type: 'button', text: b.label }); x.addEventListener('click', b.run); col.appendChild(x); });
    card.appendChild(col);
  });
  var CONTROLS = [
    ['Move', 'W A S D · left stick · drag the left side of the screen'], ['Hurry', 'Shift · press the left stick · left trigger'],
    ['Look', 'Mouse (click the room to hold it) · right stick · drag the right side of the screen'],
    ['Use, talk, go on', 'E, Enter or a click · A button · tap'], ['Choices', 'Number keys, or W/S then E · Esc backs out'],
    ['Weather', '1 drizzle · 2 rain · 3 storm'], ['Hour', 'T · Y button'], ['Sound on/off', 'M · X button'],['Back out', 'Esc · B button'],['Menu choices', 'Arrows or W/S · D-pad up and down'],
    ['Photo mode', 'F, or the pause menu · Enter or A takes the picture · Esc or B comes back'], ['Pause menu', 'P, or Esc while the mouse is held · Start button · the gear'], ['Settings', 'Pause menu, or the gear']
  ];
  api.view('controls', function (card) {
    card.appendChild(el('h2', { text: 'Controls' }));
    var t = el('table', { style: 'width:100%;border-collapse:collapse;font-size:15px' });
    CONTROLS.forEach(function (r) { t.appendChild(el('tr', {}, [el('th', { text: r[0], style: 'text-align:left;vertical-align:top;padding:6px 12px 6px 0;font-weight:normal;opacity:.7;white-space:nowrap' }), el('td', { text: r[1], style: 'padding:6px 0' })])); });
    card.appendChild(t);
    var back = el('button', { class: 'btn primary', type: 'button', text: 'Back' }); back.addEventListener('click', function () { api.open('pause'); });
    card.appendChild(el('div', { class: 'btns' }, [back]));
  });

  var gear = document.getElementById('gear');
  if (gear) gear.addEventListener('click', function () { api.open('pause'); });
})();
