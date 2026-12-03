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
    'kitchen': {}, 'study': {}, 'elenwes-room': {},   // cozy core: wired through A.go in shared/cozy-core.js (see game/WIRING.md)
    'bathhouse': {},  // the Lantern Bath: self-contained, unloaded with its frame (LB.dispose on pagehide)
    'greenhouse': {},   // the pantry's magic door, both ways
    'dining-hall': {}, 'entrance-hall': {}, 'headmaster': {}, 'observatory': {},   // kitchen arch -> halls -> office -> Star Tower stair
    'fountain-court': {}, 'tree-court': {}, 'garden': {}   // entrance hall -> Fountain Court -> arch -> Tree Court -> garden; also dining hall north door -> Tree Court
  };
  var $ = function (id) { return document.getElementById(id); };
  var home = $('home'), visit = $('visit'), fade = $('fade'), say = $('say');

  var state = { v: 1, area: 'bedroom', visited: ['bedroom'], doors: 0 };
  try { var s = JSON.parse(localStorage.getItem(KEY) || 'null'); if (s && s.v === 1) { state.visited = s.visited || state.visited; state.doors = s.doors || 0; } } catch (e) {}
  function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (e) {} }

  /* Loading screen. A frame cannot tell us how many bytes are left, so progress is honest stages (document found,
   * parsed, loaded, room settled) with a slow creep between them, and it never goes backwards. */
  var TIPS = ['Rain on the roof first, then everything else.', 'The kettle is always nearly ready.', 'Nothing here is a quest. Wander.', 'Press P any time to pause.', 'Doors remember who opened them.', 'Elenwë says mind the third stair.'];
  var NAMES = { bedroom: 'Your room', attic: 'The attic', library: 'The library', 'library-balcony': 'The top balcony', 'library-restricted': 'The restricted section', bathhouse: 'The Lantern Bath', kitchen: 'The kitchen', study: 'The study', 'elenwes-room': 'Elenwë’s room', greenhouse: 'The greenhouse', 'dining-hall': 'The dining hall', 'entrance-hall': 'The entrance hall', headmaster: 'The headmaster’s office', observatory: 'The observatory', 'fountain-court': 'The fountain court', 'tree-court': 'The tree court', garden: 'The overgrown garden' };
  var ld = $('loading'), ldBar = ld.querySelector('i'), tipN = 0, ldT = 0, ldP = 0;
  function ldSet(p) { ldP = Math.max(ldP, Math.min(1, p)); ldBar.style.width = (ldP * 100).toFixed(0) + '%'; ld.setAttribute('aria-valuenow', (ldP * 100).toFixed(0)); }
  function ldStart(frame, area) {
    clearInterval(ldT); ldP = 0; ldSet(0); $('loadname').textContent = NAMES[area] || 'Opening the door'; $('loadtip').textContent = TIPS[tipN++ % TIPS.length];
    ld.hidden = false; ld.classList.remove('out'); var t0 = performance.now();
    ldT = setInterval(function () {
      var rs = 'loading'; try { rs = frame.contentDocument.readyState; } catch (e) {}
      var floor = rs === 'complete' ? 0.85 : rs === 'interactive' ? 0.6 : 0.15, creep = 0.9 * (1 - Math.exp(-(performance.now() - t0) / 4000));
      ldSet(Math.max(floor, Math.min(creep, floor + 0.2)));
    }, 120);
  }
  function ldDone() { clearInterval(ldT); ldSet(1); setTimeout(function () { ld.classList.add('out'); setTimeout(function () { if (ld.classList.contains('out')) ld.hidden = true; }, 520); }, 250); }

  var busy = false, sayT = 0;
  [home, visit].forEach(function (f) { f.addEventListener('load', function () { if (window.Wrenhaven.bridge) window.Wrenhaven.bridge.attach(f); }); });
  function note(t) { say.textContent = t; say.classList.add('on'); clearTimeout(sayT); sayT = setTimeout(function () { say.classList.remove('on'); }, 3200); }
  function areaOf(href) { var seg = new URL(href).pathname.split('/').filter(Boolean); if (seg.length && /\./.test(seg[seg.length - 1])) seg.pop(); return seg.pop(); }   // the room folder, whether or not served under /web/
  function wait(ms) { return new Promise(function (r) { setTimeout(r, ms); }); }
  function loaded(frame) { return new Promise(function (r) { frame.addEventListener('load', function f() { frame.removeEventListener('load', f); r(); }); }); }

  async function toVisitor(url, area) {
    ldStart(visit, area); var l = loaded(visit); visit.src = url; await l; await wait(250);
    home.hidden = true;                // a hidden frame stops drawing, so only one room runs at a time
    visit.hidden = false; visit.contentWindow.focus();
  }
  async function toHome() {
    visit.hidden = true; visit.src = 'about:blank';          // unload: the visitor's WebGL context and listeners go with it
    home.hidden = false;
    try { home.contentWindow.dispatchEvent(new Event('wrenhaven:resume')); home.contentWindow.focus(); } catch (e) {}
  }

  function can(url, from) { try { var a = areaOf(new URL(url, (from || window).location.href).href); return !!(a && AREAS[a]); } catch (e) { return false; } }
  /* go(url, fromWindow): true if the shell took the door, false if that place is not part of the game (yet). */
  function go(url, from) {
    var abs; try { abs = new URL(url, (from || window).location.href).href; } catch (e) { return false; }
    var area = areaOf(abs);
    if (!area || !AREAS[area] || busy) return false;
    busy = true; fade.classList.add('on');
    wait(FADE).then(function () { return AREAS[area].home ? toHome() : toVisitor(abs, area); }).then(function () {
      state.area = area; state.doors++; if (state.visited.indexOf(area) < 0) state.visited.push(area); save(); document.dispatchEvent(new Event('wrenhaven:door'));
      fade.classList.remove('on'); busy = false; ldDone();
    }).catch(function (e) { console.error('[game] door failed', e); busy = false; fade.classList.remove('on'); ldDone(); });
    return true;
  }

  window.__rainyShell = { go: go, can: can, state: state, areas: AREAS };
  window.Wrenhaven = window.Wrenhaven || {};
  window.Wrenhaven.shell = window.__rainyShell;

  // Boot: the circle room.
  var q = location.search;
  ldStart(home, 'bedroom'); var l = loaded(home);
  home.src = AREAS.bedroom.page + q;
  l.then(function () { return wait(500); }).then(function () { home.contentWindow.focus(); fade.classList.remove('on'); save(); ldDone(); });
})();
