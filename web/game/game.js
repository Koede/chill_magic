/* Wrenhaven game shell: one page, circle room as home, neighbouring areas loaded and unloaded around it.
 * Public hooks (read by rooms through shared/door.js):  window.__rainyShell = { go(url, fromWindow) -> bool, state }. */
(function () {
  'use strict';
  var KEY = 'wrenhaven.game', FADE = 450;
  // Areas the shell can reach today. Anything else is refused and the room shows its own "stuck" line.
  // No tower landings, no lone tower: the only exterior is the window view inside the circle room.
  var AREAS = {
    'bedroom': { home: true, page: '../bedroom/playable.html' },
    'attic': {}, 'library-balcony': {}, 'library': {}, 'library-restricted': {},
    'bathhouse': {}   // the Lantern Bath: self-contained, unloaded with its frame (LB.dispose on pagehide)
  };
  var $ = function (id) { return document.getElementById(id); };
  var home = $('home'), visit = $('visit'), fade = $('fade'), say = $('say');

  var state = { v: 1, area: 'bedroom', visited: ['bedroom'], doors: 0 };
  try { var s = JSON.parse(localStorage.getItem(KEY) || 'null'); if (s && s.v === 1) { state.visited = s.visited || state.visited; state.doors = s.doors || 0; } } catch (e) {}
  function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (e) {} }

  var busy = false, sayT = 0;
  [home, visit].forEach(function (f) { f.addEventListener('load', function () { if (window.Wrenhaven.bridge) window.Wrenhaven.bridge.attach(f); }); });
  function note(t) { say.textContent = t; say.classList.add('on'); clearTimeout(sayT); sayT = setTimeout(function () { say.classList.remove('on'); }, 3200); }
  function areaOf(href) { var seg = new URL(href).pathname.split('/').filter(Boolean); if (seg.length && /\./.test(seg[seg.length - 1])) seg.pop(); return seg.pop(); }   // the room folder, whether or not served under /web/
  function wait(ms) { return new Promise(function (r) { setTimeout(r, ms); }); }
  function loaded(frame) { return new Promise(function (r) { frame.addEventListener('load', function f() { frame.removeEventListener('load', f); r(); }); }); }

  async function toVisitor(url, area) {
    var l = loaded(visit); visit.src = url; await l; await wait(250);
    home.hidden = true;                // a hidden frame stops drawing, so only one room runs at a time
    visit.hidden = false; visit.contentWindow.focus();
  }
  async function toHome() {
    visit.hidden = true; visit.src = 'about:blank';          // unload: the visitor's WebGL context and listeners go with it
    home.hidden = false;
    try { home.contentWindow.dispatchEvent(new Event('wrenhaven:resume')); home.contentWindow.focus(); } catch (e) {}
  }

  /* go(url, fromWindow): true if the shell took the door, false if that place is not part of the game (yet). */
  function go(url, from) {
    var abs; try { abs = new URL(url, (from || window).location.href).href; } catch (e) { return false; }
    var area = areaOf(abs);
    if (!area || !AREAS[area] || busy) return false;
    busy = true; fade.classList.add('on');
    wait(FADE).then(function () { return AREAS[area].home ? toHome() : toVisitor(abs, area); }).then(function () {
      state.area = area; state.doors++; if (state.visited.indexOf(area) < 0) state.visited.push(area); save(); document.dispatchEvent(new Event('wrenhaven:door'));
      fade.classList.remove('on'); busy = false;
    }).catch(function (e) { console.error('[game] door failed', e); busy = false; fade.classList.remove('on'); });
    return true;
  }

  window.__rainyShell = { go: go, state: state, areas: AREAS };
  window.Wrenhaven = window.Wrenhaven || {};
  window.Wrenhaven.shell = window.__rainyShell;

  // Boot: the circle room.
  var q = location.search;
  var l = loaded(home);
  home.src = AREAS.bedroom.page + q;
  l.then(function () { home.contentWindow.focus(); fade.classList.remove('on'); save(); });
})();
