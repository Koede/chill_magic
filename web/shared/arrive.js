/* Arrival helper: runs first in <head>. When a door sends you here with ?from=<room>, it carries the weather
 * (and the time of day, for the halls) from the room you just left and puts you at the matching door.
 * It only rewrites the address once (adds w=1), before the room has loaded anything heavy.
 * Weather is saved by shared/polish.js in localStorage "wrenhaven.world". */
(function () {
  try {
    var q = new URLSearchParams(location.search);
    if (!q.has('from') || q.has('w') || q.has('nopolish')) return;
    var id = (location.pathname.match(/\/web\/([^/]+)\//) || [])[1];
    var from = q.get('from'), w = {};
    try { w = JSON.parse(localStorage.getItem('wrenhaven.world') || '{}') || {}; } catch (e) {}
    var fresh = w.t && Date.now() - w.t < 20 * 60 * 1000;
    var weather = fresh ? (w.weather === 'clear' ? 'off' : w.weather) : null;   // off | drizzle | rain | storm
    var WING = { herbology: 1, charms: 1, baths: 1, headmaster: 1 }, COZY = { study: 1, kitchen: 1, 'elenwes-room': 1 }, HALLS = { 'entrance-hall': 1, 'dining-hall': 1 };
    if (weather) {
      if (WING[id] && !q.has('weather')) q.set('weather', weather === 'off' ? 'drizzle' : weather);
      if (COZY[id] && !q.has('rain')) q.set('rain', weather === 'rain' ? 'steady' : weather);
      if (HALLS[id] && !q.has('rain')) q.set('rain', { drizzle: 1, off: 1, rain: 2, storm: 3 }[weather] || 2);
    }
    if (fresh && w.tod && HALLS[id] && !q.has('tod')) q.set('tod', w.tod);
    // matching door, for rooms with more than one way in (x, z, yaw)
    var AT = { headmaster: { observatory: '5.1,1.05,1.5708,0' }, baths: { greenhouse: '0.9,5.6,-1.5708,0' } };
    if (AT[id] && AT[id][from] && !q.has('at')) q.set('at', AT[id][from]);
    q.set('w', '1');
    location.replace(location.pathname + '?' + q.toString() + location.hash);
  } catch (e) {}
})();
