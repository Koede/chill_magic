/* Door shim. When a room runs inside the game shell (web/game/) Wrenhaven.go(url) asks the shell to swap areas
 * without a page load and returns true; it returns false when the shell does not take the door (or there is no shell),
 * and the room then falls back to location.href exactly as before. */
(function () {
  try {
    var sh = window.parent !== window && window.parent.__rainyShell;
    window.Wrenhaven = window.Wrenhaven || {};
    window.Wrenhaven.go = function (url) { return !!(sh && sh.go(url, window)); };
    window.Wrenhaven.can = function (url) { return !!(sh && sh.can && sh.can(url, window)); };   // is this door part of the game yet?
    window.Wrenhaven.embedded = !!sh;
  } catch (e) { window.Wrenhaven = window.Wrenhaven || { go: function () { return false; } }; }
})();
/* Arrival helper: runs first in <head> of every room.
 * - Time of day follows the player's real clock (night, dawn, day, golden), unless ?clock= or the last room set it.
 * - With ?from=<room> (a door) it carries the weather you left behind and puts you at the matching door.
 * It rewrites the address once (adds w=1) before the room has loaded anything heavy.
 * Weather and time are saved by shared/polish.js in localStorage "wrenhaven.world". */
(function () {
  try {
    var q = new URLSearchParams(location.search);
    if (q.has('w') || q.has('nopolish')) return;
    var id = (location.pathname.match(/\/web\/([^/]+)\//) || [])[1];
    if (!id) return;
    var from = q.get('from'), w = {};
    try { w = JSON.parse(localStorage.getItem('wrenhaven.world') || '{}') || {}; } catch (e) {}
    var fresh = w.t && Date.now() - w.t < 20 * 60 * 1000;
    var weather = fresh ? (w.weather === 'clear' ? 'off' : w.weather) : null;   // off | drizzle | rain | storm
    var h = new Date().getHours();
    var clock = q.get('clock') || (fresh && w.tod) || (h >= 21 || h < 5 ? 'night' : h < 8 ? 'dawn' : h < 17 ? 'day' : 'gold');
    var night = clock === 'night';
    var set = function (k, v) { if (!q.has(k)) q.set(k, v); };
    var WING = { herbology: 'late', charms: 'night', baths: 'hot', headmaster: 'tea' };
    var COZY = { study: 'fire', kitchen: 'night', 'elenwes-room': 'lamplight' };
    var HALLS = { 'entrance-hall': 1, 'dining-hall': 1 }, COURT = { 'fountain-court': 1, 'tree-court': 1 };
    var TOWER = { greenhouse: 'storm', observatory: 'night', 'potion-lab': 'brewing' };
    if (WING[id]) { if (weather) set('weather', weather === 'off' ? 'drizzle' : weather); if (night) set('mood', WING[id]); }
    if (COZY[id]) { if (weather) set('rain', weather === 'rain' ? 'steady' : weather); if (night) set('mode', COZY[id]); }
    if (HALLS[id]) { if (weather) set('rain', { drizzle: 1, off: 1, rain: 2, storm: 3 }[weather] || 2); set('tod', clock); }
    if (COURT[id]) { if (weather) set('rain', weather === 'rain' ? 'steady' : weather); set('time', { night: 'moon', gold: 'golden', dawn: 'dawn', day: 'day' }[clock]); }
    if (TOWER[id] && night) set('mood', TOWER[id]);
    // matching door, for rooms with more than one way in (x, z, yaw)
    // (the wing rooms read yaw in radians, the tower rooms in degrees)
    var AT = { headmaster: { observatory: '5.1,1.05,1.5708,0' }, baths: { greenhouse: '0.9,5.6,-1.5708,0', bathhouse: '1.6,6.1,0,0' }, greenhouse: { kitchen: '-2.45,3.03,-39,-4' } };
    if (from && AT[id] && AT[id][from]) set('at', AT[id][from]);
    if (q.toString() === '') return;
    q.set('w', '1');
    location.replace(location.pathname + '?' + q.toString() + location.hash);
  } catch (e) {}
})();
