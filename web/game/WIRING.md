# Wiring a room into the game shell

1. Add the room's folder name to `AREAS` in `game.js` (`'kitchen': {}`) and a display name to `NAMES` (loading screen).
2. Make sure the room reaches doors through a door call that asks the shell first:
   - cozy-core rooms (`shared/cozy-core.js`): `A.go(url, stuckMsg, fadeDelay)` already does. In the shell it fades, then `Wrenhaven.go(url)`; if the shell doesn't know the target folder it shows `stuckMsg` instead.
   - hand-written rooms: `if (window.Wrenhaven && Wrenhaven.go(url)) return; location.href = url;` (see library, attic).
3. Return doors: the target room reads `?from=<room>`; with no handler it starts at its default spawn, which for the cozy rooms is beside the gallery door.
4. Doors to rooms not in `AREAS` stay "stuck" with their own message; add the area and they open, nothing else to change.
5. Each visitor frame is unloaded on leaving, so keep rooms self-contained (no globals shared across rooms).

Wired so far: bedroom (home), attic, library, library-balcony, library-restricted, bathhouse, kitchen, study, elenwes-room.
Routes: library 2nd gallery -> Study / Elenwë's room; Elenwë's wardrobe stair <-> kitchen.
