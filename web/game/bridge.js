/* Wrenhaven game bridge: applies the shared settings (quality, volume, mouse look) to whichever room is showing.
 * Rooms are separate pages in same-origin frames, built on different engines, so the shell reaches in once per load
 * and wraps three browser hooks instead of asking every room to cooperate:
 *   volume   every AudioContext made in the frame sends its output through one master gain
 *   quality  the frame sees a capped devicePixelRatio (low 1, medium 1.5, high as the screen has it), and the
 *            circle room is also told its own look (light, clear, film)
 *   mouse    movementX/Y read by the frame are scaled by the look speed, and flipped for inverted Y
 * Needs hub/settings.js first. Public: Wrenhaven.bridge.attach(frame) and .refresh(). */
(function () {
  'use strict';
  var S = window.Wrenhaven && window.Wrenhaven.settings;
  if (!S) return;
  var DPR_CAP = { low: 1, medium: 1.5, high: 99 };
  var LOOK = { low: 1, medium: 2, high: 3 };            // the circle room's looks: 0 plain, 1 light, 2 clear, 3 film
  var frames = [];                                      // { win, gains: [GainNode] }

  function volume(cur) { return cur.muted ? 0 : Math.min(1.25, cur.master / S.defaults.master); }

  function hook(rec) {
    var w = rec.win, cur = S.get();
    rec.cur = cur;
    try {
      var BAC = w.BaseAudioContext || w.AudioContext;
      if (BAC && !w.__whBridge) {
        var d = Object.getOwnPropertyDescriptor(BAC.prototype, 'destination');
        if (d && d.get) Object.defineProperty(BAC.prototype, 'destination', { configurable: true, get: function () {
          var real = d.get.call(this);
          if (w.OfflineAudioContext && this instanceof w.OfflineAudioContext) return real;
          if (!this.__whMaster) { var g = this.createGain(); g.gain.value = volume(rec.cur); g.connect(real); this.__whMaster = g; rec.gains.push(g); }
          return this.__whMaster;
        } });
      }
      if (!w.__whBridge) {
        ['movementX', 'movementY'].forEach(function (k) {
          var md = Object.getOwnPropertyDescriptor(w.MouseEvent.prototype, k);
          if (md && md.get) Object.defineProperty(w.MouseEvent.prototype, k, { configurable: true, get: function () {
            var v = md.get.call(this) * rec.cur.sens; return k === 'movementY' && rec.cur.invertY ? -v : v; } });
        });
        w.__whBridge = true;
      }
    } catch (e) { console.warn('[bridge] hook failed', e); }
  }

  function apply(rec) {
    var w = rec.win, cur = rec.cur = S.get();
    try {
      rec.gains.forEach(function (g) { try { g.gain.setTargetAtTime(volume(cur), g.context.currentTime, 0.05); } catch (e) {} });
      var cap = DPR_CAP[cur.quality] || 1.5, real = rec.dpr || (rec.dpr = w.devicePixelRatio || 1), want = Math.min(real, cap);
      if (rec.lastDpr !== want) {
        Object.defineProperty(w, 'devicePixelRatio', { configurable: true, get: function () { return want; } });
        var first = rec.lastDpr === undefined; rec.lastDpr = want;
        if (!first) w.dispatchEvent(new w.Event('resize'));
      }
      var de = w.document.documentElement; de.dataset.quality = cur.quality;
      var room = w.__room; if (room && room.setLook && room.S && !room.LENS.broken) room.setLook(LOOK[cur.quality] != null ? LOOK[cur.quality] : 2);
      var media = w.document.querySelectorAll('audio,video'); for (var i = 0; i < media.length; i++) media[i].volume = Math.min(1, volume(cur));
    } catch (e) { console.warn('[bridge] apply failed', e); }
  }

  function attach(frame) {
    var w; try { w = frame.contentWindow; if (!w || w.location.href === 'about:blank') return; } catch (e) { return; }
    var rec = null;
    for (var i = frames.length - 1; i >= 0; i--) if (frames[i].frame === frame) { rec = frames[i]; frames.splice(i, 1); }
    rec = { frame: frame, win: w, gains: [] }; frames.push(rec);
    hook(rec); apply(rec);
    // the circle room builds itself after load, and rooms start their sound on a first press: say it all again then
    setTimeout(function () { apply(rec); }, 1500); w.addEventListener('pointerdown', function () { setTimeout(function () { apply(rec); }, 60); }, true);
    w.addEventListener('keydown', function () { setTimeout(function () { apply(rec); }, 60); }, { capture: true, once: true });
  }
  function refresh() { frames = frames.filter(function (r) { try { return r.frame.isConnected && r.win.document; } catch (e) { return false; } }); frames.forEach(apply); }

  S.onChange(refresh);
  window.Wrenhaven.bridge = { attach: attach, refresh: refresh };
})();
