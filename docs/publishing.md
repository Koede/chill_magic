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
3. `python3 scripts/publish_manifest.py` writes `publish/manifest.json`: every file the game loads (about 470 files, about 196 MB), split into upload batches under the per-publish limit (64 MB, 255 files). `node scripts/publish_check.js` checks every path the manifest names exists.
   Publish with `file_path: publish/index.html` and `root:` the repo root, then send each batch as `files` to the same URL. `publish/index.html` is a small page that frames `web/game/index.html` full screen.
   The artifact host refuses `.glb` and `.hdr` types. Send those with `contentType: "font/woff2"` (a served binary type); the bytes are unchanged and three.js reads them by content, not type.
   Declare `capabilities: {sample: {}, tts: {}, downloads: true}` on the first publish (voices need `sample` and `tts`, photo mode needs `downloads`). Later publishes carry it forward.
   Current game link (made 3 Dec 2026 from main): https://claude.ai/artifact/GCudPRASW91ZtGfNWrhGHA. The older "Rainy Evening Bedroom" link is the bedroom alone and is no longer updated.
4. Open the published page and check the circle room shows its props (kettle, teapot, letter, journal) and the console has no errors. Press F, take a picture, accept the save, and check a PNG arrives.
