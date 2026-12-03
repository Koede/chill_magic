# Publishing the game

The published game is the `web/` tree served as an artifact. Three.js comes from a CDN. Everything else is in the repo except one generated file, the props pack.

## The props pack

`web/bedroom/playable.html` has `<meta name="wrenhaven-props" content="room-props.glb.js">`. On a published page it loads that script, which sets `window.ROOMPROPS` (model path under `assets/props/` to base64 `.glb`). A model that is not in the pack is requested as a normal file, so a missing or stale pack costs speed, not correctness. On a local server (localhost, 127.0.0.1) the page does not ask for the pack; add `?pack=1` to try a built one there.

`scripts/build_props_pack.py` builds it. It packs every `.glb` named in `playable.html` that exists under `assets/props/` (including `polyhaven/` and `found/`). Output is deterministic, so the same inputs give the same bytes.

```
python3 scripts/build_props_pack.py            # write web/bedroom/room-props.glb.js (about 10 MB)
python3 scripts/build_props_pack.py --list     # models that would be packed
python3 scripts/build_props_pack.py --check    # exit 1 if the file is out of date
python3 scripts/build_props_pack.py --source web/other/page.html   # also scan another page
```

The file is gitignored (it is a build product, 10 MB). Standard library only.

## Steps

1. Pull `main`. Run the generators in the README if you changed props or textures (`make_props.py`).
2. `python3 scripts/build_props_pack.py`.
3. Publish the artifact from the repo root with `web/` and `assets/` as they are on disk, plus the new `web/bedroom/room-props.glb.js`. Entry point: `web/game/index.html`. Republish to the same artifact URL. Declare the `downloads` capability (`capabilities: {downloads: true}`): without it the published page cannot save photo-mode pictures.
4. Open the published page and check the circle room shows its props (kettle, teapot, letter, journal) and the console has no errors. Press F, take a picture, accept the save, and check a PNG arrives.
