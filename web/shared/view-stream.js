// Wrenhaven view streaming: render only what the player can see, keep nearby things in memory,
// and write far-off areas out of memory until the player walks back.
//
//   const vs = ViewStream.attach(THREE, { camera, root: room });   // classic script; call once the room is built
//   vs.tick(dt)                                                    // once per frame, before renderer.render
//
// 1. View culling (automatic). Every direct child of `root` is a zone. A zone outside the camera's view (plus a
//    margin, so turning your head never shows a gap) is hidden with `visible = false`. It stays fully loaded in
//    memory, so turning back shows it with no stutter. Zones that are lights, cast shadows, move, or carry
//    userData.noStream are never touched (hidden shadow casters would drop out of the shadow map).
// 2. Unloading (opt in). vs.addArea(group, { build, near, far }) registers an area made by `build()` that returns
//    its group's contents. When the player is farther than `far` metres it is disposed (geometries, materials,
//    textures, removed from the scene); when closer than `near` (< far, so it never flaps) it is rebuilt a few
//    metres before it is seen, one area per frame, so re-entry does not hitch.
//
// ?nostream=1 turns everything off. vs.stats() reports zones, hidden zones and loaded areas.
(function (root) {
  'use strict';
  const params = new URLSearchParams(root.location ? root.location.search : '');

  function disposeTree(obj) {
    const seen = new Set();
    obj.traverse(o => {
      if (o.geometry && !seen.has(o.geometry)) { seen.add(o.geometry); o.geometry.dispose(); }
      for (const m of [].concat(o.material || [])) {
        if (!m || seen.has(m)) continue; seen.add(m);
        for (const k in m) { const v = m[k]; if (v && v.isTexture && !seen.has(v)) { seen.add(v); v.dispose(); } }
        m.dispose();
      }
      if (o.isInstancedMesh) o.dispose();
      if (o.skeleton && o.skeleton.dispose) o.skeleton.dispose();
    });
    while (obj.children.length) obj.remove(obj.children[0]);
  }

  function attach(T, opts) {
    const { camera, root: rootObj } = opts;
    const margin = opts.margin == null ? 0.35 : opts.margin;      // extra field of view, in radians of slack
    const interval = opts.interval || 0.1;                          // seconds between visibility passes
    const off = params.has('nostream') || opts.enabled === false;
    const zones = [], areas = [];
    const frustum = new T.Frustum(), pv = new T.Matrix4(), sphere = new T.Sphere(), box = new T.Box3(), wide = camera.clone();
    let acc = 0, scanned = false, buildQueue = [];

    function eligible(o) {
      if (o.isLight || o.isCamera || o.userData.noStream || o.userData.animated) return false;
      let ok = true;
      o.traverse(x => { if (x.isLight || x.castShadow || x.isSkinnedMesh || x.userData.noStream) ok = false; });
      return ok;
    }
    function scan() {
      scanned = true; if (!rootObj) return;
      rootObj.updateMatrixWorld(true);
      for (const o of rootObj.children) {
        if (!o.visible || !eligible(o)) continue;
        box.setFromObject(o); if (box.isEmpty()) continue;
        const s = box.getBoundingSphere(new T.Sphere());
        if (s.radius < 0.3) continue;                               // tiny things cost more to test than to draw
        zones.push({ o, s, last: true });
      }
    }
    function visibilityPass() {
      wide.copy(camera, false); wide.fov = Math.min(150, camera.fov + (margin * 2 * 180) / Math.PI); wide.updateProjectionMatrix();
      camera.updateMatrixWorld(); wide.matrixWorld.copy(camera.matrixWorld); wide.matrixWorldInverse.copy(camera.matrixWorldInverse);
      pv.multiplyMatrices(wide.projectionMatrix, wide.matrixWorldInverse); frustum.setFromProjectionMatrix(pv);
      for (let i = zones.length - 1; i >= 0; i--) {
        const z = zones[i];
        if (z.o.visible !== z.last) { zones.splice(i, 1); continue; }   // the page took over this one's visibility: leave it alone
        z.o.visible = z.last = frustum.intersectsSphere(z.s) || z.s.containsPoint(camera.position);
      }
      const p = camera.position;
      for (const a of areas) {
        const d = p.distanceTo(a.center);
        if (a.loaded && d > a.far) { a.unload(); }
        else if (!a.loaded && d < a.near && !buildQueue.includes(a)) buildQueue.push(a);
      }
    }
    return {
      addArea(group, o) {
        const a = { group, center: o.center ? o.center.clone() : new T.Vector3().setFromMatrixPosition(group.matrixWorld),
          near: o.near || 12, far: o.far || 20, build: o.build, loaded: true,
          unload() { disposeTree(group); a.loaded = false; if (o.onUnload) o.onUnload(); },
          load() { o.build(group); a.loaded = true; if (o.onLoad) o.onLoad(); } };
        areas.push(a); return a;
      },
      tick(dt) {
        if (off) return;
        if (!scanned) scan();
        acc += dt; if (acc < interval) return; acc = 0;
        visibilityPass();
        const a = buildQueue.shift(); if (a && !a.loaded) a.load();     // one rebuild per pass keeps re-entry smooth
      },
      stats() { return { zones: zones.length, hidden: zones.filter(z => !z.o.visible).length, areasLoaded: areas.filter(a => a.loaded).length, areas: areas.length }; },
      disposeTree,
    };
  }
  root.ViewStream = { attach, disposeTree };
})(typeof window !== 'undefined' ? window : globalThis);
