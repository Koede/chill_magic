# Work plan

As of 2 December 2026. Godot port (`godot/CircleRoom`), shared branch `claude/godot-anim`.

## Goal now

Finish the existing Linear issues (team Fwink, project Magic Castle Game). 104 were open at the last count, down from 153.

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
| Routine write-ups (separate session) | `docs/routines/`, one folder per routine | Running |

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

1. Castle porting and exporter: 189, 190, 191, 209, 211, 250, 252, 253, 122.
2. Model size and finish: 135, 136, 157, 182, 184.
3. Performance and remaining items: 53, 248, 123, 133, 181.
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
