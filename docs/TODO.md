# TODO list

**Code TODO and FIXME comments:** none. A case-sensitive search of the whole repository for `TODO` and `FIXME` finds nothing (29 November 2026). The only case-insensitive matches are in three generated asset scripts (`web/underground/ug-assets.js`, `web/library/library-assets.js`, `web/halls/halls-assets.js`). They hold encoded data, not TODO comments.

Where the open work actually lives:

- `prompt.md` section 6: the priority list (MVP lines, Unreal scaffold, parser, resident libraries, remaining books).
- `docs/bible-implementation-audit.md`: what the design bible asks for that is not built yet.
- `docs/audit-performance-accessibility.md`: performance and accessibility gaps, including no on-screen touch controls on the tower pages.

## Found during the docs pass (not fixed; each needs a decision)

1. **Three characters with unknown licences.** `web/assets/bulk-characters/unverified/` holds `baldman-painted-rigged.glb`, `female-basic-painted-rigged.glb` and `emopreben-man-model-1.glb`. `web/assets/bulk-characters/LICENSES-bulk-characters.md` lists them as UNKNOWN and the source pages could not be checked. Decide: confirm the licence, replace them, or remove them before any release.
2. **Five models with no licence entry.** See `CREDITS.md`, "Models not yet credited".
3. **A broken link.** `web/courtyards/README.md` points at `blueprints/academy-blueprints.html`, which is not in this repository (it is a project file). Either add the file or update the link.
4. **HTML validation errors.** 654 errors across 55 files. The 59 structural ones are the first to fix. See `docs/html-validation.md`.
5. **Blueprint file names.** The repository has only `docs/blueprints/bedroom_blueprints.html` and `docs/blueprints/second_floor_plan.html`, both written by `scripts/build_blueprints.py`. Those names are consistent with each other. The many versioned blueprints (`bedroom_blueprints_v2` to `v10`, `second_floor_plan_v2`) are project files outside the repo. Nothing to rename here.
