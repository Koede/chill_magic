/* The title scene: a rainy tower window at night, drawn live on a canvas.
   Wrenhaven.startTitleScene(canvas) -> { start(), stop(), resize(), lightning(), onThunder }  */
(function () {
  var TAU = Math.PI * 2;
  function rng(seed) { var s = seed >>> 0; return function () { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; }
  function mk(w, h) { var c = document.createElement("canvas"); c.width = Math.max(1, Math.ceil(w)); c.height = Math.max(1, Math.ceil(h)); return c; }

  window.Wrenhaven = window.Wrenhaven || {};
  window.Wrenhaven.startTitleScene = function (canvas) {
    var ctx = canvas.getContext("2d");
    var S = window.Wrenhaven.settings.get();
    window.Wrenhaven.settings.onChange(function (s) { S = s; if (G) buildDynamic(); if (!running) drawOnce(); });
    var W = 0, H = 0, dpr = 1, G = null, running = false, raf = 0, last = 0, t = 0;
    var px = 0, py = 0, tpx = 0, tpy = 0;       // parallax
    var layers = {};                            // offscreen sky/sea/clouds/interior
    var drops = [], rain = [], motes = [], flash = 0, nextBolt = 14 + Math.random() * 14, thunderAt = -1;
    var api = { onThunder: null };

    function geometry() {
      var wh = H * (W / H < 0.7 ? 0.67 : 0.8), ww = Math.min(W * 0.9, wh * 1.0);
      var x0 = (W - ww) / 2, y0 = H * 0.045;
      return { wh: wh, ww: ww, x0: x0, y0: y0, ft: Math.max(8, ww * 0.034), sill: y0 + wh, hz: y0 + wh * 0.64, r: ww / 2 };
    }
    function archPath(c, x, y, w, h) { // arched window opening
      var r = w / 2; c.beginPath(); c.moveTo(x, y + h); c.lineTo(x, y + r); c.arc(x + r, y + r, r, Math.PI, 0); c.lineTo(x + w, y + h); c.closePath();
    }

    /* ---------- static layers ---------- */
    function buildStatic() {
      var g = G, M = 50, lw = g.ww + M * 2, lh = g.wh + M * 2, R = rng(7);
      // sky
      var sky = mk(lw, lh), c = sky.getContext("2d");
      var gr = c.createLinearGradient(0, 0, 0, lh);
      gr.addColorStop(0, "#050918"); gr.addColorStop(0.35, "#0d1633"); gr.addColorStop(0.62, "#1c2c52"); gr.addColorStop(0.7, "#3a4a6a"); gr.addColorStop(1, "#1b2745");
      c.fillStyle = gr; c.fillRect(0, 0, lw, lh);
      for (var i = 0; i < 260; i++) {
        var sx = R() * lw, sy = R() * lh * 0.58, a = 0.25 + R() * 0.6, rr = R() < 0.07 ? 1.6 : 0.6 + R() * 0.7;
        c.fillStyle = "rgba(255,244,214," + a + ")"; c.beginPath(); c.arc(sx, sy, rr, 0, TAU); c.fill();
      }
      var mx = M + g.ww * 0.7, my = M + g.wh * 0.2, mr = g.ww * 0.042;
      var halo = c.createRadialGradient(mx, my, mr * 0.5, mx, my, mr * 9);
      halo.addColorStop(0, "rgba(230,236,255,0.55)"); halo.addColorStop(0.25, "rgba(150,170,230,0.20)"); halo.addColorStop(1, "rgba(120,140,200,0)");
      c.fillStyle = halo; c.fillRect(0, 0, lw, lh);
      c.fillStyle = "#f3f0e2"; c.beginPath(); c.arc(mx, my, mr, 0, TAU); c.fill();
      c.fillStyle = "rgba(180,185,200,0.35)"; [[-.3, -.2, .28], [.25, .15, .2], [-.1, .35, .16]].forEach(function (k) { c.beginPath(); c.arc(mx + k[0] * mr, my + k[1] * mr, k[2] * mr, 0, TAU); c.fill(); });
      g.moon = { x: mx - M, y: my - M, r: mr };
      layers.sky = sky;

      // cloud strip (tiles horizontally)
      var cw = Math.ceil(g.ww * 1.5), cl = mk(cw, lh), cc = cl.getContext("2d"), R2 = rng(21);
      for (var k = 0; k < 70; k++) {
        var cx = R2() * cw, cy = lh * (0.04 + R2() * 0.5), rx = 60 + R2() * 190, ry = 14 + R2() * 34, al = 0.10 + R2() * 0.2;
        for (var wrap = -1; wrap <= 1; wrap++) {
          var gg = cc.createRadialGradient(cx + wrap * cw, cy, 0, cx + wrap * cw, cy, rx);
          gg.addColorStop(0, "rgba(34,44,74," + al + ")"); gg.addColorStop(1, "rgba(34,44,74,0)");
          cc.save(); cc.translate(cx + wrap * cw, cy); cc.scale(1, ry / rx); cc.translate(-(cx + wrap * cw), -cy);
          cc.fillStyle = gg; cc.beginPath(); cc.arc(cx + wrap * cw, cy, rx, 0, TAU); cc.fill(); cc.restore();
        }
      }
      layers.clouds = cl;

      // sea and land
      var sea = mk(lw, lh), s = sea.getContext("2d"), hz = M + g.wh * 0.64 - g.y0 + g.y0 - g.y0;
      hz = (g.hz - g.y0) + M;
      var sg = s.createLinearGradient(0, hz, 0, lh);
      sg.addColorStop(0, "#27406a"); sg.addColorStop(0.3, "#142a52"); sg.addColorStop(1, "#08122a");
      s.fillStyle = sg; s.fillRect(0, hz, lw, lh - hz);
      var fog = s.createLinearGradient(0, hz - g.wh * 0.07, 0, hz + g.wh * 0.06);
      fog.addColorStop(0, "rgba(94,112,150,0)"); fog.addColorStop(0.5, "rgba(94,112,150,0.34)"); fog.addColorStop(1, "rgba(94,112,150,0)");
      s.fillStyle = fog; s.fillRect(0, hz - g.wh * 0.07, lw, g.wh * 0.13);
      // moon path on the water
      var mp = s.createLinearGradient(0, hz, 0, lh);
      mp.addColorStop(0, "rgba(210,225,255,0.5)"); mp.addColorStop(1, "rgba(210,225,255,0.04)");
      s.save(); s.beginPath(); s.moveTo(M + g.ww * 0.7 - 10, hz); s.lineTo(M + g.ww * 0.7 + 10, hz); s.lineTo(M + g.ww * 0.7 + g.ww * 0.15, lh); s.lineTo(M + g.ww * 0.7 - g.ww * 0.15, lh); s.closePath(); s.fillStyle = mp; s.fill(); s.restore();
      // far headlands
      function ridge(col, base, amp, seed, x0, x1) {
        var rr = rng(seed); s.fillStyle = col; s.beginPath(); s.moveTo(x0, hz + 2);
        var n = 40; for (var i = 0; i <= n; i++) { var x = x0 + (x1 - x0) * i / n; var yy = base - amp * (0.5 + 0.5 * Math.sin(i * 0.5 + seed)) * (0.4 + rr() * 0.6) * Math.sin(Math.PI * i / n); s.lineTo(x, yy); }
        s.lineTo(x1, hz + 2); s.closePath(); s.fill();
      }
      ridge("#162038", hz - g.wh * 0.002, g.wh * 0.1, 3, M + g.ww * 0.05, M + g.ww * 0.62);
      ridge("#101a2e", hz - g.wh * 0.002, g.wh * 0.07, 9, M + g.ww * 0.45, M + g.ww * 1.0);
      // left cliff with cottage
      var cx0 = M, cx1 = M + g.ww * 0.34, top = hz + g.wh * 0.1;
      s.fillStyle = "#0b1422"; s.beginPath(); s.moveTo(cx0, lh); s.lineTo(cx0, top - g.wh * 0.06);
      s.bezierCurveTo(cx0 + g.ww * 0.1, top - g.wh * 0.1, cx0 + g.ww * 0.2, top - g.wh * 0.07, cx0 + g.ww * 0.26, top);
      s.bezierCurveTo(cx0 + g.ww * 0.29, top + g.wh * 0.1, cx1 - 6, hz + g.wh * 0.22, cx1, lh); s.closePath(); s.fill();
      s.fillStyle = "#16301f"; s.beginPath(); s.moveTo(cx0, top - g.wh * 0.06); s.bezierCurveTo(cx0 + g.ww * 0.1, top - g.wh * 0.1, cx0 + g.ww * 0.2, top - g.wh * 0.07, cx0 + g.ww * 0.26, top); s.lineTo(cx0 + g.ww * 0.26, top + 5); s.bezierCurveTo(cx0 + g.ww * 0.2, top - g.wh * 0.05, cx0 + g.ww * 0.1, top - g.wh * 0.08, cx0, top - g.wh * 0.035); s.closePath(); s.fill();
      var hx = cx0 + g.ww * 0.1, hy = top - g.wh * 0.1, hw = g.ww * 0.085, hh = g.wh * 0.045;
      s.fillStyle = "#1a2236"; s.fillRect(hx, hy - hh, hw, hh); s.fillStyle = "#10182a"; s.beginPath(); s.moveTo(hx - 5, hy - hh); s.lineTo(hx + hw / 2, hy - hh - hh * 0.65); s.lineTo(hx + hw + 5, hy - hh); s.closePath(); s.fill();
      g.cottage = { x: hx + hw * 0.3 + 0, y: hy - hh * 0.62, w: hw * 0.2, h: hh * 0.38 };
      // rock stack and lighthouse (right)
      var lx = M + g.ww * 0.8, lb = hz + g.wh * 0.17;
      s.fillStyle = "#0a1120"; s.beginPath(); s.moveTo(lx - g.ww * 0.1, lh); s.lineTo(lx - g.ww * 0.075, lb + g.wh * 0.05); s.lineTo(lx - g.ww * 0.045, lb - g.wh * 0.01); s.lineTo(lx + g.ww * 0.02, lb - g.wh * 0.03); s.lineTo(lx + g.ww * 0.06, lb + g.wh * 0.03); s.lineTo(lx + g.ww * 0.1, lh); s.closePath(); s.fill();
      s.fillStyle = "rgba(60,80,120,.35)"; s.beginPath(); s.moveTo(lx - g.ww * 0.045, lb - g.wh * 0.01); s.lineTo(lx + g.ww * 0.02, lb - g.wh * 0.03); s.lineTo(lx + g.ww * 0.01, lb + g.wh * 0.06); s.lineTo(lx - g.ww * 0.05, lb + g.wh * 0.06); s.closePath(); s.fill();
      var tw = g.ww * 0.026, th = g.wh * 0.13, tx = lx - tw / 2, ty = lb - g.wh * 0.03 - th;
      var stripes = 5; for (var q = 0; q < stripes; q++) { s.fillStyle = q % 2 ? "#cbc3b4" : "#8a2f33"; var yy = ty + th * q / stripes; s.beginPath(); s.moveTo(tx + (q * 0.02) * tw, yy); s.lineTo(tx + tw - (q * 0.02) * tw, yy); s.lineTo(tx + tw - ((q + 1) * 0.02) * tw, yy + th / stripes); s.lineTo(tx + ((q + 1) * 0.02) * tw, yy + th / stripes); s.closePath(); s.fill(); }
      s.fillStyle = "#1c2338"; s.fillRect(tx - 3, ty - tw * 0.5, tw + 6, tw * 0.5); s.fillStyle = "#ffe9a6"; s.fillRect(tx + 1, ty - tw * 0.45, tw - 2, tw * 0.38);
      s.fillStyle = "#10182a"; s.beginPath(); s.moveTo(tx - 4, ty - tw * 0.5); s.lineTo(tx + tw / 2, ty - tw * 1.3); s.lineTo(tx + tw + 4, ty - tw * 0.5); s.closePath(); s.fill();
      g.lamp = { x: lx, y: ty - tw * 0.25 };
      // foam
      s.strokeStyle = "rgba(210,225,240,.35)"; s.lineWidth = 1.5; var R3 = rng(5);
      for (var f = 0; f < 36; f++) { var fx = lx - g.ww * 0.1 + R3() * g.ww * 0.2, fy = lb + g.wh * (0.08 + R3() * 0.14); s.beginPath(); s.moveTo(fx, fy); s.quadraticCurveTo(fx + 8, fy - 3, fx + 18 + R3() * 14, fy); s.stroke(); }
      
      // little boat with a lantern
      var bx = M + g.ww * 0.5, by = hz + g.wh * 0.1;
      s.fillStyle = "#0a1020"; s.beginPath(); s.moveTo(bx - 14, by); s.lineTo(bx + 14, by); s.lineTo(bx + 9, by + 6); s.lineTo(bx - 9, by + 6); s.closePath(); s.fill(); s.fillRect(bx - 1, by - 22, 2, 22);
      s.fillStyle = "#0a1020"; s.beginPath(); s.moveTo(bx + 2, by - 20); s.lineTo(bx + 11, by - 3); s.lineTo(bx + 2, by - 3); s.closePath(); s.fill();
      g.boat = { x: bx, y: by - 24 };
      layers.sea = sea; g.M = M; g.hzL = hz;
      // grain over the sea surface used for sparkles
      g.sparkle = []; var R4 = rng(77); for (var sp = 0; sp < 140; sp++) { var yy2 = hz + 4 + Math.pow(R4(), 1.6) * (lh - hz - 4); var spread = (yy2 - hz) / (lh - hz); g.sparkle.push({ x: M + g.ww * 0.7 + (R4() - 0.5) * (20 + spread * g.ww * 0.34), y: yy2, p: R4() * TAU, s: 0.5 + R4() * 1.5 }); }

      // interior wall, sill and frame texture
      var inn = mk(W, H), n = inn.getContext("2d"), R5 = rng(99);
      var wall = n.createLinearGradient(0, 0, 0, H); wall.addColorStop(0, "#1b1420"); wall.addColorStop(0.7, "#241a22"); wall.addColorStop(1, "#150f16");
      n.fillStyle = wall; n.fillRect(0, 0, W, H);
      n.strokeStyle = "rgba(0,0,0,0.25)"; n.lineWidth = 1;
      var bh = Math.max(36, H * 0.07);
      for (var row = 0; row * bh < H; row++) { n.beginPath(); n.moveTo(0, row * bh); n.lineTo(W, row * bh); n.stroke(); for (var cI = 0; cI < W / 160 + 1; cI++) { var off = (row % 2) * 80 + cI * 160 + (R5() * 8); n.beginPath(); n.moveTo(off, row * bh); n.lineTo(off, row * bh + bh); n.stroke(); } }
      for (var sp2 = 0; sp2 < 1400; sp2++) { n.fillStyle = "rgba(" + (R5() < 0.5 ? "255,220,180" : "0,0,0") + "," + (R5() * 0.05) + ")"; n.fillRect(R5() * W, R5() * H, 2 + R5() * 6, 1 + R5() * 3); }
      // curtain on the right
      var cwid = Math.max(40, (W - g.ww) / 2 * 0.55), cxx = W - cwid - 6;
      if (W - g.x0 - g.ww > cwid + 12) {
        for (var fx3 = 0; fx3 < cwid; fx3 += 4) { var sh = 0.5 + 0.5 * Math.sin(fx3 * 0.38); n.fillStyle = "rgb(" + Math.round(46 + sh * 34) + "," + Math.round(20 + sh * 12) + "," + Math.round(28 + sh * 14) + ")"; n.fillRect(cxx + fx3, 0, 4, g.sill - 4 + (Math.sin(fx3 * 0.5) * 6)); }
        n.fillStyle = "#3a2a1c"; n.fillRect(cxx - 6, 0, cwid + 12, 8);
      }
      layers.interior = inn;
    }

    function buildDynamic() {
      var g = G; if (!g) return;
      var q = { low: 0.45, medium: 1, high: 1.7 }[S.quality] || 1, base = S.motion === "reduced" ? 0.5 : 1;
      var n = Math.round(260 * q * base * Math.max(0.6, g.ww / 800)), R = Math.random;
      rain = []; for (var i = 0; i < n; i++) rain.push({ x: R() * (g.ww + 160) - 80, y: R() * g.wh, l: 8 + R() * 18, v: 0.55 + R() * 0.7, a: 0.12 + R() * 0.25 });
      var dn = Math.round(({ low: 14, medium: 34, high: 60 }[S.quality] || 34) * Math.max(0.6, g.ww / 800));
      drops = []; for (var d = 0; d < dn; d++) drops.push(newDrop(true));
      var mn = { low: 0, medium: 10, high: 26 }[S.quality] || 10; motes = [];
      for (var m = 0; m < mn; m++) motes.push({ x: 0, y: 0, vx: 0, vy: 0, life: 0, max: 0, r: 0 });
    }
    function newDrop(any) {
      var g = G, r = 1.2 + Math.random() * 3.2;
      return { x: Math.random() * g.ww, y: Math.random() * g.wh * (any ? 0.95 : 0.3), r: r, vy: 0, wait: Math.random() * 10, trail: [] };
    }

    /* ---------- drawing ---------- */
    function candleFlicker(tt) { return 0.82 + 0.1 * Math.sin(tt * 9.3) + 0.06 * Math.sin(tt * 23.1 + 1.3) + 0.05 * Math.sin(tt * 41.7); }

    function frame(dt) {
      var g = G, c = ctx, full = S.motion === "full", still = S.motion === "off";
      if (!still) t += dt * (S.motion === "reduced" ? 0.5 : 1);
      var fl = still ? 0.85 : candleFlicker(t * (S.motion === "reduced" ? 0.6 : 1));
      if (full) { px += (tpx - px) * Math.min(1, dt * 3); py += (tpy - py) * Math.min(1, dt * 3); } else { px = py = 0; }
      var dx = px * 14, dy = py * 8, ox = px * -4, oy = py * -3, M = g.M;

      c.setTransform(dpr, 0, 0, dpr, 0, 0);
      c.clearRect(0, 0, W, H);
      // interior wall
      c.drawImage(layers.interior, 0, 0, W, H);

      // everything inside the window opening
      c.save(); c.translate(dx, dy); archPath(c, g.x0, g.y0, g.ww, g.wh); c.clip();
      c.save(); c.translate(ox, oy);
      c.drawImage(layers.sky, g.x0 - M, g.y0 - M);
      // drifting clouds
      var cl = layers.clouds, cw = cl.width, sp = (t * 5) % cw;
      c.globalAlpha = 1; for (var k = -1; k <= 1; k++) c.drawImage(cl, g.x0 - M - sp + k * cw, g.y0 - M);
      // lightning
      if (flash > 0.01) { c.fillStyle = "rgba(190,205,255," + (flash * 0.5) + ")"; c.fillRect(g.x0 - M, g.y0 - M, g.ww + M * 2, g.wh + M * 2); }
      c.restore();
      c.save(); c.translate(ox * 1.6, oy * 1.6);
      c.drawImage(layers.sea, g.x0 - M, g.y0 - M);
      if (flash > 0.01) { c.fillStyle = "rgba(170,190,255," + (flash * 0.18) + ")"; c.fillRect(g.x0 - M, g.hz, g.ww + M * 2, g.wh); }
      // sparkles on the water
      var sx0 = g.x0 - M, sy0 = g.y0 - M;
      for (var si = 0; si < g.sparkle.length; si++) {
        var p = g.sparkle[si], a = 0.5 + 0.5 * Math.sin(t * (1.2 + p.s) + p.p); if (a < 0.55) continue;
        c.fillStyle = "rgba(225,235,255," + ((a - 0.5) * 0.9) + ")"; c.fillRect(sx0 + p.x, sy0 + p.y, 3 + p.s * 5, 1.2);
      }
      // lamps: cottage window, boat lantern, lighthouse beam
      glow(c, sx0 + g.cottage.x + g.cottage.w / 2, sy0 + g.cottage.y + g.cottage.h / 2, g.ww * 0.05, "255,200,110", 0.55 * fl + 0.1);
      c.fillStyle = "#ffd98a"; c.fillRect(sx0 + g.cottage.x, sy0 + g.cottage.y, g.cottage.w, g.cottage.h);
      c.fillStyle = "rgba(30,20,10,.7)"; c.fillRect(sx0 + g.cottage.x + g.cottage.w / 2 - 0.5, sy0 + g.cottage.y, 1, g.cottage.h);
      glow(c, sx0 + g.boat.x, sy0 + g.boat.y, g.ww * 0.018, "255,210,130", 0.5 + 0.1 * Math.sin(t * 2));
      var lamp = { x: sx0 + g.lamp.x, y: sy0 + g.lamp.y };
      glow(c, lamp.x, lamp.y, g.ww * 0.07, "255,236,170", 0.55 + 0.2 * (still ? 0 : Math.sin(t * 1.2)));
      if (S.motion === "full" || still) {
        var ang = still ? -0.35 : Math.sin(t * 0.45) * 0.9 - 0.2, len = g.ww * 0.9, wd = 0.07;
        c.save(); c.globalCompositeOperation = "lighter"; c.translate(lamp.x, lamp.y);
        var bg = c.createLinearGradient(0, 0, Math.cos(Math.PI + ang) * len, Math.sin(Math.PI + ang) * len * 0.18);
        bg.addColorStop(0, "rgba(255,240,190,0.15)"); bg.addColorStop(1, "rgba(255,240,190,0)");
        c.fillStyle = bg; c.beginPath(); c.moveTo(0, 0);
        c.lineTo(Math.cos(Math.PI + ang - wd) * len, Math.sin(Math.PI + ang - wd) * len * 0.18 - len * 0.02);
        c.lineTo(Math.cos(Math.PI + ang + wd) * len, Math.sin(Math.PI + ang + wd) * len * 0.18 + len * 0.02); c.closePath(); c.fill(); c.restore();
      }
      c.restore();

      // rain beyond the glass
      c.save(); c.translate(ox * 0.6, oy * 0.6); c.lineCap = "round";
      var windX = -0.18, speed = S.motion === "reduced" ? 0.5 : 1;
      c.lineWidth = 1; c.strokeStyle = "rgba(190,210,235,0.5)";
      for (var ri = 0; ri < rain.length; ri++) {
        var r = rain[ri]; if (!still) { r.y += r.v * g.wh * 0.9 * dt * speed; r.x += windX * r.v * g.wh * 0.9 * dt * speed; if (r.y > g.wh + 20) { r.y = -20; r.x = Math.random() * (g.ww + 160) - 40 + g.wh * 0.1; } }
        c.globalAlpha = r.a; c.beginPath(); var xx = g.x0 + r.x, yy = g.y0 + r.y; c.moveTo(xx, yy); c.lineTo(xx + windX * r.l, yy + r.l); c.stroke();
      }
      c.globalAlpha = 1; c.restore();

      // reflected candle on the glass
      var cdl = candle(g);
      glow(c, cdl.x, g.sill - g.wh * 0.17, g.ww * 0.1, "255,190,110", 0.12 * fl);
      c.fillStyle = "rgba(255,214,140," + (0.22 * fl) + ")"; c.beginPath(); c.ellipse(cdl.x, g.sill - g.wh * 0.19, 3, 7 * fl, 0, 0, TAU); c.fill();

      // drops on the glass
      for (var di = 0; di < drops.length; di++) {
        var d = drops[di];
        if (!still) {
          d.wait -= dt;
          if (d.wait <= 0 && d.vy === 0 && d.r > 2.6) { d.vy = 18 + Math.random() * 40; }
          if (d.vy > 0) { d.trail.push([d.x, d.y]); if (d.trail.length > 40) d.trail.shift(); d.y += d.vy * dt; d.vy *= 0.985; d.r -= dt * 0.12; if (d.vy < 6 || d.r < 1.4 || d.y > g.wh + 10) { if (d.y > g.wh + 10 || d.r < 1.4) { drops[di] = newDrop(false); continue; } d.vy = 0; d.wait = 2 + Math.random() * 6; d.trail.length = 0; } }
          if (d.vy === 0 && Math.random() < dt * 0.02) d.r = Math.min(4.8, d.r + 0.5);
        }
        var X = g.x0 + d.x, Y = g.y0 + d.y;
        if (d.trail.length > 1) { c.strokeStyle = "rgba(190,210,235,0.13)"; c.lineWidth = Math.max(1, d.r * 0.55); c.beginPath(); c.moveTo(g.x0 + d.trail[0][0], g.y0 + d.trail[0][1]); for (var tr = 1; tr < d.trail.length; tr++) c.lineTo(g.x0 + d.trail[tr][0], g.y0 + d.trail[tr][1]); c.stroke(); }
        var dg = c.createRadialGradient(X - d.r * 0.3, Y - d.r * 0.35, d.r * 0.1, X, Y, d.r * 1.15);
        dg.addColorStop(0, "rgba(230,240,255,0.42)"); dg.addColorStop(0.7, "rgba(120,150,190,0.16)"); dg.addColorStop(1, "rgba(10,14,30,0.35)");
        c.fillStyle = dg; c.beginPath(); c.ellipse(X, Y, d.r * 0.85, d.r * 1.1, 0, 0, TAU); c.fill();
        c.fillStyle = "rgba(255,255,255,0.75)"; c.beginPath(); c.arc(X - d.r * 0.28, Y - d.r * 0.38, Math.max(0.5, d.r * 0.2), 0, TAU); c.fill();
      }
      // fogged glass at the bottom
      var fg = c.createLinearGradient(0, g.sill - g.wh * 0.22, 0, g.sill); fg.addColorStop(0, "rgba(170,190,215,0)"); fg.addColorStop(1, "rgba(170,190,215,0.17)");
      c.fillStyle = fg; c.fillRect(g.x0, g.sill - g.wh * 0.22, g.ww, g.wh * 0.22);
      c.restore(); // opening clip + parallax

      drawFrame(c, g, dx, dy, fl);
      drawSill(c, g, dx, dy, fl, dt, still);

      // candlelight over everything
      c.save(); c.globalCompositeOperation = "lighter";
      var lx = cdl.x + dx, ly = cdl.y + dy;
      var lg = c.createRadialGradient(lx, ly, 4, lx, ly, g.ww * 0.7);
      lg.addColorStop(0, "rgba(255,170,80," + (0.34 * fl) + ")"); lg.addColorStop(0.35, "rgba(255,130,50," + (0.11 * fl) + ")"); lg.addColorStop(1, "rgba(255,110,40,0)");
      c.fillStyle = lg; c.fillRect(0, 0, W, H); c.restore();

      // vignette
      var vg = c.createRadialGradient(W / 2, H * 0.45, Math.min(W, H) * 0.35, W / 2, H * 0.5, Math.max(W, H) * 0.8);
      vg.addColorStop(0, "rgba(0,0,0,0)"); vg.addColorStop(1, "rgba(0,0,0,0.6)"); c.fillStyle = vg; c.fillRect(0, 0, W, H);
    }

    function glow(c, x, y, r, rgb, a) {
      c.save(); c.globalCompositeOperation = "lighter";
      var gg = c.createRadialGradient(x, y, 0, x, y, r); gg.addColorStop(0, "rgba(" + rgb + "," + a + ")"); gg.addColorStop(1, "rgba(" + rgb + ",0)");
      c.fillStyle = gg; c.fillRect(x - r, y - r, r * 2, r * 2); c.restore();
    }
    function candle(g) { return { x: g.x0 + g.ww * 0.17, y: g.sill - g.wh * 0.1 }; }

    function drawFrame(c, g, dx, dy, fl) {
      c.save(); c.translate(dx, dy);
      var ft = g.ft;
      // outer arch minus inner opening
      c.beginPath(); archPath(c, g.x0 - ft, g.y0 - ft, g.ww + ft * 2, g.wh + ft); archPathAppend(c, g.x0, g.y0, g.ww, g.wh);
      var wood = c.createLinearGradient(g.x0 - ft, 0, g.x0 + g.ww + ft, 0);
      wood.addColorStop(0, "#4a2f1d"); wood.addColorStop(0.5, "#2e1c12"); wood.addColorStop(1, "#23150d");
      c.fillStyle = wood; c.fill("evenodd");
      c.save(); c.clip("evenodd"); var R = rng(3);
      for (var i = 0; i < 160; i++) { c.strokeStyle = "rgba(" + (R() < 0.5 ? "0,0,0" : "120,80,50") + "," + (0.05 + R() * 0.12) + ")"; c.lineWidth = 1; var x = g.x0 - ft + R() * (g.ww + ft * 2); c.beginPath(); c.moveTo(x, g.y0 - ft); c.lineTo(x + (R() - 0.5) * 6, g.y0 + g.wh); c.stroke(); }
      c.restore();
      // inner edge highlight on the candle side
      c.strokeStyle = "rgba(255,190,120," + (0.28 * fl) + ")"; c.lineWidth = 1.5; archPath(c, g.x0, g.y0, g.ww, g.wh); c.stroke();
      // mullions
      var bw = ft * 0.62, third = g.ww / 3;
      c.fillStyle = "#2a1a10";
      [third, third * 2].forEach(function (x) { c.fillRect(g.x0 + x - bw / 2, g.y0, bw, g.wh); c.fillStyle = "rgba(255,190,120," + (0.22 * fl) + ")"; c.fillRect(g.x0 + x - bw / 2, g.y0, 1.5, g.wh); c.fillStyle = "#2a1a10"; });
      var ty = g.y0 + g.r * 0.95 + g.wh * 0.12; c.fillRect(g.x0, ty, g.ww, bw); c.fillStyle = "rgba(255,190,120," + (0.2 * fl) + ")"; c.fillRect(g.x0, ty, g.ww, 1.5);
      c.restore();
    }
    function archPathAppend(c, x, y, w, h) { var r = w / 2; c.moveTo(x, y + h); c.lineTo(x, y + r); c.arc(x + r, y + r, r, Math.PI, 0); c.lineTo(x + w, y + h); c.closePath(); }

    function drawSill(c, g, dx, dy, fl, dt, still) {
      c.save(); c.translate(dx, dy);
      var sx = g.x0 - g.ft * 1.8, sw = g.ww + g.ft * 3.6, top = g.sill, th = g.wh * 0.05, depth = g.wh * 0.035;
      // top surface
      var gt = c.createLinearGradient(0, top - depth, 0, top); gt.addColorStop(0, "#5a3a24"); gt.addColorStop(1, "#3e2616");
      c.fillStyle = gt; c.beginPath(); c.moveTo(sx + depth, top - depth); c.lineTo(sx + sw - depth, top - depth); c.lineTo(sx + sw, top); c.lineTo(sx, top); c.closePath(); c.fill();
      // front face and the wall below
      var gf = c.createLinearGradient(0, top, 0, top + th); gf.addColorStop(0, "#2d1b10"); gf.addColorStop(1, "#1a0f09");
      c.fillStyle = gf; c.fillRect(sx, top, sw, th);
      c.fillStyle = "rgba(255,190,120," + (0.25 * fl) + ")"; c.fillRect(sx, top, sw, 1.5);
      var below = c.createLinearGradient(0, top + th, 0, H); below.addColorStop(0, "#1a1017"); below.addColorStop(1, "#0b070c");
      c.fillStyle = below; c.fillRect(0, top + th, W, H - top - th);
      c.restore();

      // things on the sill (they move a touch more than the window)
      c.save(); c.translate(dx * 1.15, dy * 1.15);
      var u = g.wh * 0.1; // item scale unit
      // books and cup, right of centre
      var bx = g.x0 + g.ww * 0.64, bt = top - depth * 0.35;
      var cols = [["#6e2d32", 1.5, 0.28], ["#2f4a5e", 1.3, 0.22], ["#7a6a3c", 1.4, 0.2]], yb = bt;
      cols.forEach(function (b, i) { var w = u * b[1], h = u * b[2]; yb -= h; c.fillStyle = b[0]; c.fillRect(bx - w / 2 + (i - 1) * 4, yb, w, h); c.fillStyle = "rgba(240,220,170,.55)"; c.fillRect(bx - w / 2 + (i - 1) * 4 + 4, yb + h * 0.18, w - 8, h * 0.18); c.fillStyle = "rgba(255,190,120," + (0.08 * fl) + ")"; c.fillRect(bx - w / 2 + (i - 1) * 4, yb, w, 1.5); });
      var cupx = bx, cupy = yb;
      c.fillStyle = "#e9e1d0"; c.beginPath(); c.ellipse(cupx, cupy, u * 0.42, u * 0.06, 0, 0, TAU); c.fill(); // saucer
      c.fillStyle = "#f3ecdd"; c.beginPath(); c.moveTo(cupx - u * 0.26, cupy - u * 0.3); c.lineTo(cupx + u * 0.26, cupy - u * 0.3); c.quadraticCurveTo(cupx + u * 0.22, cupy, cupx, cupy); c.quadraticCurveTo(cupx - u * 0.22, cupy, cupx - u * 0.26, cupy - u * 0.3); c.fill();
      c.strokeStyle = "#e1d8c4"; c.lineWidth = 3; c.beginPath(); c.arc(cupx + u * 0.3, cupy - u * 0.2, u * 0.09, -1.2, 1.4); c.stroke();
      c.fillStyle = "#6b3f22"; c.beginPath(); c.ellipse(cupx, cupy - u * 0.3, u * 0.25, u * 0.05, 0, 0, TAU); c.fill();
      c.fillStyle = "rgba(255,180,100," + (0.18 * fl) + ")"; c.beginPath(); c.ellipse(cupx - u * 0.18, cupy - u * 0.15, u * 0.04, u * 0.12, 0.2, 0, TAU); c.fill();
      // steam
      if (S.quality !== "low") { c.save(); c.lineWidth = 3; c.lineCap = "round"; for (var s = 0; s < 3; s++) { var ph = t * 0.8 + s * 2.1, a = 0.1 + 0.05 * Math.sin(ph); c.strokeStyle = "rgba(235,235,245," + a + ")"; c.beginPath(); c.moveTo(cupx + (s - 1) * 7, cupy - u * 0.34); c.bezierCurveTo(cupx + (s - 1) * 7 + Math.sin(ph) * 9, cupy - u * 0.8, cupx + (s - 1) * 7 - Math.sin(ph + 1) * 10, cupy - u * 1.1, cupx + (s - 1) * 7 + Math.sin(ph + 2) * 6, cupy - u * 1.5); c.stroke(); } c.restore(); }
      // little fern pot
      var fx = g.x0 + g.ww * 0.86, ft2 = bt;
      c.fillStyle = "#8a4a2c"; c.beginPath(); c.moveTo(fx - u * 0.3, ft2 - u * 0.4); c.lineTo(fx + u * 0.3, ft2 - u * 0.4); c.lineTo(fx + u * 0.22, ft2); c.lineTo(fx - u * 0.22, ft2); c.closePath(); c.fill();
      c.strokeStyle = "#35582e"; c.lineWidth = 2.2; for (var f = 0; f < 9; f++) { var an = -Math.PI / 2 + (f - 4) * 0.28, L = u * (0.7 + (f % 3) * 0.2), sway = still ? 0 : Math.sin(t * 0.9 + f) * 2; c.beginPath(); c.moveTo(fx, ft2 - u * 0.4); c.quadraticCurveTo(fx + Math.cos(an) * L * 0.5 + sway, ft2 - u * 0.4 + Math.sin(an) * L * 0.7, fx + Math.cos(an) * L + sway * 1.5, ft2 - u * 0.4 + Math.sin(an) * L * 0.85 + L * 0.28); c.stroke(); }
      // the candle
      var cd = { x: g.x0 + g.ww * 0.17 }, cb = bt;
      c.fillStyle = "#b08a3c"; c.beginPath(); c.ellipse(cd.x, cb, u * 0.34, u * 0.07, 0, 0, TAU); c.fill();
      c.fillStyle = "#8a6a2a"; c.fillRect(cd.x - u * 0.06, cb - u * 0.12, u * 0.12, u * 0.12);
      c.fillStyle = "#c9a34a"; c.beginPath(); c.ellipse(cd.x, cb - u * 0.13, u * 0.3, u * 0.05, 0, 0, TAU); c.fill();
      var ch = u * 0.9, cw = u * 0.2, cy = cb - u * 0.14 - ch;
      var bg = c.createLinearGradient(cd.x - cw / 2, 0, cd.x + cw / 2, 0); bg.addColorStop(0, "#e9d9b4"); bg.addColorStop(1, "#bda57a");
      c.fillStyle = bg; c.fillRect(cd.x - cw / 2, cy, cw, ch);
      c.fillStyle = "#f4e7c6"; c.beginPath(); c.ellipse(cd.x, cy, cw / 2, cw * 0.18, 0, 0, TAU); c.fill();
      c.fillStyle = "#f6ecd0"; c.beginPath(); c.moveTo(cd.x - cw * 0.3, cy); c.lineTo(cd.x - cw * 0.3, cy + u * 0.3); c.quadraticCurveTo(cd.x - cw * 0.2, cy + u * 0.36, cd.x - cw * 0.12, cy + u * 0.3); c.lineTo(cd.x - cw * 0.1, cy); c.fill();
      c.strokeStyle = "#2a1c10"; c.lineWidth = 1.6; c.beginPath(); c.moveTo(cd.x, cy); c.lineTo(cd.x + 0.5, cy - u * 0.1); c.stroke();
      // flame
      var lean = still ? 0 : Math.sin(t * 7.1) * 1.8 + Math.sin(t * 17.3) * 0.9, fh = u * 0.5 * (0.9 + (fl - 0.82) * 1.6), fw = u * 0.12;
      var fy = cy - u * 0.1;
      glow(c, cd.x, fy - fh * 0.4, u * 2.4, "255,170,70", 0.5 * fl);
      var fg = c.createRadialGradient(cd.x, fy - fh * 0.25, 1, cd.x, fy - fh * 0.35, fh * 0.75);
      fg.addColorStop(0, "rgba(255,252,230,1)"); fg.addColorStop(0.35, "rgba(255,214,110,0.95)"); fg.addColorStop(0.8, "rgba(255,130,40,0.55)"); fg.addColorStop(1, "rgba(255,90,20,0)");
      c.fillStyle = fg; c.beginPath(); c.moveTo(cd.x, fy); c.bezierCurveTo(cd.x - fw, fy - fh * 0.2, cd.x - fw * 0.5 + lean * 0.3, fy - fh * 0.75, cd.x + lean, fy - fh);
      c.bezierCurveTo(cd.x + fw * 0.5 + lean * 0.3, fy - fh * 0.75, cd.x + fw, fy - fh * 0.2, cd.x, fy); c.fill();
      c.fillStyle = "rgba(70,110,255,0.55)"; c.beginPath(); c.ellipse(cd.x, fy - fh * 0.08, fw * 0.28, fh * 0.1, 0, 0, TAU); c.fill();
      // embers/dust rising from the candle
      for (var m = 0; m < motes.length; m++) {
        var p = motes[m];
        if (p.life <= 0) { if (!still && Math.random() < dt * 0.9) { p.x = cd.x + (Math.random() - 0.5) * 8; p.y = fy - fh; p.vx = (Math.random() - 0.5) * 10; p.vy = -(14 + Math.random() * 22); p.max = p.life = 2 + Math.random() * 3; p.r = 0.7 + Math.random() * 1.2; } continue; }
        if (!still) { p.life -= dt; p.x += (p.vx + Math.sin(t * 2 + m) * 8) * dt; p.y += p.vy * dt; }
        c.fillStyle = "rgba(255,200,120," + (0.65 * Math.max(0, p.life / p.max)) + ")"; c.beginPath(); c.arc(p.x, p.y, p.r, 0, TAU); c.fill();
      }
      c.restore();
    }

    /* ---------- loop and plumbing ---------- */
    function layout() {
      var r = canvas.getBoundingClientRect(); W = Math.max(320, r.width); H = Math.max(320, r.height);
      var cap = { low: 1, medium: 1.5, high: 2 }[S.quality] || 1.5;
      dpr = Math.min(window.devicePixelRatio || 1, cap);
      canvas.width = Math.round(W * dpr); canvas.height = Math.round(H * dpr);
      G = geometry(); buildStatic(); buildDynamic();
    }
    function drawOnce() { if (!G) return; frame(0); }
    function tick(now) {
      if (!running) return;
      var dt = Math.min(0.05, (now - last) / 1000 || 0.016); last = now;
      if (S.motion === "full") {
        nextBolt -= dt; if (nextBolt <= 0) { api.lightning(); nextBolt = 22 + Math.random() * 30; }
        if (thunderAt > 0) { thunderAt -= dt; if (thunderAt <= 0 && api.onThunder) api.onThunder(); }
      }
      flash = Math.max(0, flash - dt * 2.4);
      if (S.motion === "off") { running = false; drawOnce(); return; }
      frame(dt); raf = requestAnimationFrame(tick);
    }
    api.lightning = function () {
      var n = 0; (function bolt() { flash = 0.9 + Math.random() * 0.1; if (++n < 3) setTimeout(bolt, 90 + Math.random() * 120); })();
      thunderAt = 2.5 + Math.random() * 4;
    };
    api.start = function () { if (running) return; if (!G) layout(); running = true; last = performance.now(); raf = requestAnimationFrame(tick); };
    api.stop = function () { running = false; cancelAnimationFrame(raf); };
    api.resize = function () { layout(); if (!running) drawOnce(); };
    var rz; window.addEventListener("resize", function () { clearTimeout(rz); rz = setTimeout(function () { api.resize(); }, 120); });
    window.addEventListener("pointermove", function (e) { tpx = (e.clientX / innerWidth - 0.5) * 2; tpy = (e.clientY / innerHeight - 0.5) * 2; });
    window.addEventListener("deviceorientation", function (e) { if (e.gamma == null) return; tpx = Math.max(-1, Math.min(1, e.gamma / 25)); tpy = Math.max(-1, Math.min(1, (e.beta - 40) / 30)); });
    document.addEventListener("visibilitychange", function () { if (document.hidden) { cancelAnimationFrame(raf); } else if (running) { last = performance.now(); raf = requestAnimationFrame(tick); } });
    return api;
  };
})();

/* Continue: if the player walked out of a room last time, offer to go straight back to it. */
(function () {
  try {
    var last = JSON.parse(localStorage.getItem("wrenhaven.lastRoom") || "null");
    var enter = document.getElementById("enter");
    if (!last || !last.id || !enter || Date.now() - last.t > 30 * 864e5) return;
    var a = document.createElement("a");
    a.className = "btn"; a.href = "./" + last.id + "/"; a.id = "continue";
    a.textContent = "Back to " + last.name.replace(/^The /, "the ");
    enter.parentNode.insertBefore(a, enter.nextSibling);
  } catch (e) {}
})();
