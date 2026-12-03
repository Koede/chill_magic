# Work plan

As of 2 December 2026. Godot port (`godot/CircleRoom`), shared branch `claude/godot-anim`.

## Goal now

Finish the existing Linear issues (team Fwink, project Magic Castle Game). 104 were open at the last count, down from 153.

## The whole loop, from Linear to done

```
Linear issue
   -> duplicate check
   -> claim and assign (one worker, its own files)
   -> build
   -> test (headless checks)
   -> visual check (windows and picture sheets)
   -> stage
   -> combined check (lint, bug, render, collisions, animations)
   -> merge
   -> close in Linear, or comment what remains
   -> report to you
   -> next issue
```

| Step | What happens | What it produces | It moves on when |
|---|---|---|---|
| 1. Linear | Read the issue and its comments; check the design bible for decisions; write one "done when" line on the issue | The task and its "done when" line | The line is written before any worker starts |
| 2. Duplicate check | `who_is_doing.py --fetch`, `debug_board.py show`, running workers, branches, done issues | Confirmation nobody else has it | It is unclaimed and not already done |
| 3. Claim and assign | Mark it on the debug board; give one worker the files | A worker with its own copy and branch | The files have one owner |
| 4. Build | Change existing files; follow the art, content and budget rules | Commits on the worker's branch | The change is committed |
| 5. Test | Logic checks with no window: `grid_run.py --headless` on that area only | Pass and fail counts, key moments | Nothing fails; no check was loosened |
| 6. Visual check | Only where a look or motion is judged: up to 9 windows in a 3x3 grid, one problem each | A before-and-after sheet for every visual fix | I close the clearly fixed ones and send you only the doubtful ones; own debug pictures are deleted |
| 7. Stage | Merge the branch into `claude/p-function` | One combined version | It merges cleanly |
| 8. Combined check | Runs as soon as two or three branches are ready: lint, bug, render, collisions, animations, over every room and routine | Results, and a list of what no check reaches | Every check ran and passed |
| 9. Merge | Into `claude/godot-anim` | The version you launch | After step 8 only |
| 10. Linear | Close finished issues; comment on partly finished ones; add new ones worth having | An accurate issue list | New ones wait for your go-ahead |
| 11. Report | Fixed, merged, not verified, questions | A short message, sheets where useful | You have answered anything that needs you |

When a step fails:
- **Test or visual check fails:** back to build, with the same worker.
- **Combined check fails:** nothing merges; the fault goes back to the owner of those files.
- **A pass cannot be judged by a check** (sound, feel, taste): it is sent to you, and the issue stays open.
- **A design decision is needed:** the question comes to you; other work carries on.

## Limits and order

- **Batches:** merge as soon as two or three branches are ready; don't wait for the slowest worker.
- **Workers:** at most 3 that run Godot, plus 2 that don't (web, documents).
- **Reports:** a worker reports after about 45 minutes with whatever is finished.
- **Order:** what you would notice in play. First release blockers (the stand-in owl 260, things an export would lose 271), then rooms you already use, then new castle rooms.
- **Routines:** once `docs/routines/` exists, each routine's file is its checklist for the bug, collision and animation passes.
- **Questions:** collected and asked once per batch, unless one blocks work.

## How I work

1. **Check for duplicates.** Look at claims (`who_is_doing.py`, `debug_board.py`), running workers, branches and Linear before assigning anything.
2. **Split by files.** Each worker gets its own copy of the project, its own branch and its own files. Nobody edits another worker's files.
3. **Build and self-check.** A worker tests only its own change, through `grid_run.py` (no window unless a look has to be judged; your mouse is never taken).
4. **Stage.** I merge finished branches into a staging copy (`claude/p-function`).
5. **Combined check.** One run over the staged code. Nothing is merged with a failing or unrun check.
6. **Merge** into `claude/godot-anim`.
7. **Close** only the issues that are fully finished. Partly finished ones stay open with a comment.
8. **Report** what was fixed, merged and left unverified.
9. **Next wave** as workers and memory free up.

## Rules I follow

- No new Linear issues between merges. At a check and merge I add what is worth an issue (or comment on an existing one), and those wait until you say to start them.
- Open questions come to you, numbered, with choices and a recommendation.
- Design decisions are recorded in `docs/design_bible.md`, section 20.
- Characters are adults, affectionate and never sexual. Everyone in the bath wears solid opaque clothing.
- No downloads, deletions of your work, publishing or pushing without your yes.

## Current wave

| Worker | Issues (FWI-) | State |
|---|---|---|
| Room and kitchen fixtures | 125, 130, 179, 198, 199, 206, 207, 256, 273 | First batch done and staged, not merged |
| Picture-review fixes (room) | 126, 128, 129, 216 | Running |
| Companions and walking | 105, 232, 237, 241, 267 | Running |
| Lantern Bath | 73, 104, 114, 116, 125, 131, 132, 151, 166, 255, 266, 271; feet on the rail in the leg wash | Running |
| Checks and parity | 74-78, 80, 81, 83-87, 110, 186, 187, 212, 265, 272 | Waiting on its own runs |
| Web game | 19, 46, 47 (look only), 120, 121 | Running |
| Sound | 49, 243, 261, 264 | Running |
| Routine write-ups (separate session) | `docs/routines/`, one folder per routine (41) | Done, committed |

## At the merge

Five passes, each over the whole building and every routine. Anything a pass cannot reach gets named.

| Pass | State |
|---|---|
| Lint | Done once on the staged code: Godot, JavaScript and data files load. `scripts/build_blueprints.py` fails on Python 3.11. To repeat on the merged code |
| Bug | After the merge |
| Render | After the merge |
| Collisions | After the merge |
| Animations | After the merge |

## Next waves

1. Release blockers: 260 (needs your choice of owl), the rest of 271.
2. Rooms you already use: model size and finish (135, 136, 157, 182, 184), performance and the rest (53, 123, 133, 181, 248).
3. Castle porting and exporter: 189, 190, 191, 209, 211, 250, 252, 253, 122.
4. Unbuilt castle phases (about 20 issues), room by room.

## Waiting on you, or parked

- Wynn's chimes (167): needs your ears.
- Republishing the web game (45): needs your go-ahead.
- Removing old assets (47): needs your yes after the list.
- Mirror with no reflection of you (235) and Wynn's answering light (165): need your decision.
- Soft hand contact (137): on hold.
- Residents (257): shelved.
- Linear permission rule: yours to save in your settings file.

## Not covered by any check

Sound by ear, play by a person, an exported build, a real controller, a weaker graphics card.
