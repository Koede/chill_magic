# Wiring a room into the game shell

1. Add the room's folder name to `AREAS` in `game.js` (`'kitchen': {}`) and a display name to `NAMES` (loading screen).
2. Make sure the room reaches doors through a door call that asks the shell first:
   - cozy-core rooms (`shared/cozy-core.js`): `A.go(url, stuckMsg, fadeDelay)` already does. In the shell it fades, then `Wrenhaven.go(url)`; if the shell doesn't know the target folder it shows `stuckMsg` instead.
   - the tower, halls, wing and court engines (`towers/kit.js` `ctx.go`, `halls/common.js` `H.leaveTo`, `wing-kit/kit.js` `E.go`, `shared/polish.js` `go`) already do. In the shell they never navigate the frame themselves: a folder the shell doesn't know shows the door's stuck line.
   - hand-written rooms: `if (window.Wrenhaven && Wrenhaven.go(url)) return; location.href = url;` (see library, attic).
   - `shared/arrive.js` provides `Wrenhaven.go`, `Wrenhaven.can` and `Wrenhaven.embedded`, so every room page loads it first.
3. Return doors: the target room reads `?from=<room>` (or `shared/arrive.js` turns it into `?at=`); with no handler it starts at its default spawn, which for the cozy rooms is beside the gallery door.
4. Doors to rooms not in `AREAS` stay "stuck" with their own message; add the area and they open, nothing else to change.
5. Each visitor frame is unloaded on leaving, so keep rooms self-contained (no globals shared across rooms).

Wired so far: bedroom (home), attic, library, library-balcony, library-restricted, bathhouse, kitchen, study, elenwes-room, greenhouse, dining-hall, entrance-hall, headmaster, observatory, tree-court, garden.
Routes: dining hall north door <-> tree court (west wing door, ?from=dining / ?from=tree-court); library 2nd gallery -> Study / Elenwë's room; Elenwë's wardrobe stair <-> kitchen; pantry magic door <-> greenhouse; kitchen arch <-> dining hall <-> entrance hall <-> headmaster's office <-> observatory; tree court <-> garden.
Tree court and garden are reachable: the dining hall's new oak door in its north wall (between the alcove arch and the first window, where the plan puts the Tree Court outside the hall's windows) opens on the tree court's south wall (the old herbology target of that door was replaced; herbology is not in AREAS), and the tree court's west gate goes on to the garden. Returns: `?from=tree-court` puts you inside the dining hall at the new door facing south (`Q_spawn` in dining-hall/room.js); `?from=dining` uses the tree court's default start, which is at its west wing door; `?from=garden` is unchanged. The garden's cliff gate and the kitchen's garden door still show their stuck lines (cliff-path and kitchen-garden pages do not exist).
Not joined yet: the greenhouse's potion lab stair and baths crawlway still show their stuck line.
