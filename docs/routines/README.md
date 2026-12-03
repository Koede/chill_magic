# Routines

Every scripted sequence in the Godot port (`godot/CircleRoom`), one folder each. A routine's pictures and notes go in its folder.

Written 2026-12-02 from the code on `claude/godot-anim`; behaviour may change when other workers' branches merge. The docs were read from code: the game and its checks were not run, so treat behaviour and findings as unverified.

## Companions

| Routine | How it starts | What it is |
| --- | --- | --- |
| [Talking to a companion (the main menu)](talk-menu/README.md) | Tower room: E on a companion within 1.6 m | The talk menu: pressing E on Elenwë or Juniper opens a repeating menu of actions, follow toggle and a second together page. |
| [Talk a while, and Flirt](chat-and-flirt/README.md) | Circle room: E on her, menu 1 Talk / 2 Flirt | Talk gives a day question then random chat with optional answers; Flirt plays a compliment pair with blush, wink or pout and hearts. |
| [Say something… and What you remember about me](typing-and-memory/README.md) | E on her, "Say something…" or "Do something together…" > "What you remember about me…" | Documents typing to either companion, topic memory, comfort, the name question, follow-ups, the memory menu, forgetting, hearts and saved data. |
| [Hold her (hug from the menu)](hug/README.md) | Circle room, E on her, menu 3 "Hold her" | Hold her: she walks over, wraps her arms round you, says a line, adds hearts, then steps back to the talk menu. |
| [Kiss (standing)](kiss/README.md) | Circle room, face her, E, menu 4 "Kiss her" | The standing kiss from a companion's talk menu in the circle room: approach, close first-person kiss, hearts, after-line and a possible aside. |
| [Pat her head](head-pat/README.md) | Circle room: E on a companion, choice 5 "Pat her head" | She walks up, dips her head with eyes shut and a blush through three rustles, says one line and gains a little fondness. |
| [Dance with her](dance/README.md) | Circle room: E on her, menu 6 | Her companion walks over, you are placed on open floor and turn together to a music box lullaby, then she spins. |
| [The hug at the door (run-up hug, G key)](door-hug/README.md) | Tower: G (pad Y), F ask over, stroll arrival, first room load | Elenwë and Juniper run up for a hug on G, after being called over, after some strolls, or in the first-visit-per-session door greeting. |
| [Greeting on launch and recalling the last visit](coming-back/README.md) | Circle room, automatic on first build per launch | On first entering the circle room each run, the two women greet you with a hug, then recall your absence, habits and typed news. |
| [Ask her over, send her back, keep close, strolling](call-over-and-follow/README.md) | Tower room: F on her (pad X), E menu "Stay close to me", idle timer | How F calls a companion over or sends her back, how Stay close, idle strolls, walking, arrival hugs and hallway following work. |
| [Tea leaves (Juniper reads, and Elenwë reads from her cards)](tea-leaves/README.md) | Circle room: E on companion, Do something together, read leaves | Juniper reads your cup with a swirl and one of 40 fortune cards; Elenwë gives a shorter reading from four cards. |
| [Reading aloud and Juniper’s story](reading-aloud/README.md) | E on her > Do something together > read/story; bed: E > Ask Elenwë to read | Elenwë reads tales from the talk menu or in bed, and Juniper tells her own stories from the talk menu. |
| [Looking at the stars together](stargazing/README.md) | Circle room: E on either woman, "Do something together…" then "Look at the stars together" | Both women open the roof, gather beside you, name three constellations, one leans close, you make a wish and they reply. |
| [Gifts: the silver hairpin and the violet](gifts/README.md) | Circle room: E on item, then E on companion > Do something together | You pick up a silver hairpin or a violet in the circle room and give it to Elenwë or Juniper for hearts and saved flags. |
| [Spin the bottle](spin-the-bottle/README.md) | Circle room: E on companion, Do something together, Spin the bottle | You, Elenwë and Juniper play spin the bottle at the tea table, taking or passing sweet, silly and cozy dares. |
| [Idle remarks, duets and noticing you](ambient-chatter/README.md) | Tower room; automatic (time, nearness, gaze, touching things) | Elenwë and Juniper's unasked remarks, hello and stare reactions, duets, bed whispers, touched-thing and weather lines, and goodbyes. |
| [Leaving the room (the seashell) and goodbyes](goodbye-and-leaving/README.md) | Circle room shelf seashell, E | The seashell and den panel play a short spoken goodbye before the bath; other exits leave silently while keep.gd saves your place. |

## Bed

| Routine | How it starts | What it is |
| --- | --- | --- |
| [Getting into bed, the bed menu, getting up](bed-and-bed-menu/README.md) | Face the bed, E; then E in bed for the menu | Covers getting into bed, bedtime talk, hand motions and idle murmurs, every bed menu choice, leaving, getting up, checks and web differences. |
| [Kisses in bed](bed-kiss/README.md) | In bed: E then 1/2 (Kiss Elenwë/Juniper); or unprompted timer | In bed, either woman kisses you when asked from the bed menu, or unprompted on a long random timer, through one shared sequence. |
| [Tuck-in and lullaby](tuck-in-and-lullaby/README.md) | In bed: E, then "Ask to be tucked in" (6) | From bed, the companions put the lights out, say tuck lines, hum and sing over a lullaby, then offer sleep until morning or staying awake. |
| [Sleep until morning](sleep-and-morning/README.md) | Bed (E), E again: 9 Sleep, 6 Tuck in, or 7 Read then doze | Sleeping from bed fades to black, counts a night, puts lights out, turns the sky to drizzly dawn and plays morning greetings. |

## Circle room

| Routine | How it starts | What it is |
| --- | --- | --- |
| [Circle room: things to use, reading pages and sitting](room-things-and-reading/README.md) | Circle room: look at a thing, press E (pad A) | Using things in the circle room: furniture, matches, candles and stove, desk pages, seats, ladder, bed prompt, finds and hints. |
| [Ladder, gallery, the leaning book and the secret nook](gallery-and-secret-nook/README.md) | Circle room: E on the ladder, then E on gallery green book | Roll out and climb the ladder, tip the green book, step into the pocket room for note, tin, music box and seats, then return. |
| [Reading bench, turning shelf, music box, brewing tea, washing hands](cozy-corner/README.md) | Circle room and kitchen bubble: look + E | The circle room's reading bench, turning shelf, music box, five-step tea brewing, towel hand-wash and seats, each started by looking and pressing E. |
| [The bubble kitchen](bubble-kitchen/README.md) | Tower arch stair: walk up; E on seats | The upstairs kitchen: walking its curved stair, sitting in its alcoves, brewing tea, and Juniper living and strolling up there. |
| [Weather and time of day (T, R, H keys)](sky-weather-and-hours/README.md) | Circle room scene: T hour, R rain, H hold clock | T, R and H set the hour, rain and clock in the circle room, driving light, windows, weather sounds and short companion remarks. |

## Bath

| Routine | How it starts | What it is |
| --- | --- | --- |
| [The Lantern Bath: going in, things to use, ducking out](bath-arrival-and-objects/README.md) | Circle room: E on the seashell on the turned shelf, or three den laps | How you reach the Lantern Bath, talk, use the basin, mirror, duck, shell, rules and seats, and leave again. |
| [The Lantern Bath wash (every step)](bath-wash/README.md) | Lantern Bath tub steps or bench, E "step down into the bath" | Four E presses take you from stepping into the tub through hair, rinse, towel and tea, recorded for Wynn and scripted for Maren. |
| [Playing during the wash](bath-play/README.md) | Lantern Bath: E on timed wash offer or looked-at object | Optional E-press moments in the bath: two timed offers during the wash, plus talk, basin, duck and shell. |
| [Wiping the bath mirror](bath-mirror/README.md) | Lantern Bath mirror, E (pad A) | Pressing E at the fogged bath mirror glides you up, wipes a figure eight showing the room, and draws a line from both attendants. |
| [The herb tray and pipe](pipe-ritual/README.md) | Bath herb tray, E; or E "ask for your pipe" after the wash | In the Lantern Bath you pick, grind, pack and light a magical herb, then lie back smoking and sharing puffs with two adult companions. |
| [Wynn the ghost: floating, laughing, humming, answering](wynn-ghost/README.md) | Lantern Bath; automatic, reacts to E talk, wash, pipe | Wynn's bath ghost floats, glides, drapes her skirt, and answers subtitles, recorded wash cues and the pipe with chimes, hums and light. |

## Castle

| Routine | How it starts | What it is |
| --- | --- | --- |
| [The castle hallway: walking it, companions coming along, window seat, rail, doors](hallway-run/README.md) | Tower blue door (walk up), or Entrance Hall/Library door (E); companion via F | Walking the library gallery hallway beyond Wren Tower's blue door, with followers, remarks, window seat, rail, locked doors and ways down. |
| [Going between rooms (stairs, doors, loading screen)](travel-between-rooms/README.md) | E on stair/door/shell, number key; Backspace | How you move between rooms: tower stair, hallway, castle and web doors, bath exits, loading screen, arrival spots and what is saved. |
| [Library interactions](room-library/README.md) | Library room: look at a thing, E/Enter; keys 1-3/G weather, J journal | Library wing interactions, from matches, lamp chains, stairs and doors to the globe, secrets, storm, seats and Lantern Nook. |
| [Dining Hall interactions, including dinner for two](room-dining-hall/README.md) | Dining Hall alcove table; E "sit down to dinner for two" | The Dining Hall's one-press interactions, including a solo sit-down dinner for two with one line of text and no companion. |
| [Entrance Hall interactions](room-entrance-hall/README.md) | Circle gallery door + number, or castle doors; E on things | The Entrance Hall's usable things, founders' passage, weather keys, leaving, checks and web differences, read from code and not run. |
| [Observatory interactions](room-observatory/README.md) | Circle room gallery door, E, then 1; E on each thing | Observatory routine: dome slot and crank, telescope eyepiece, orrery secret and star map, readings, cushion nest, seats, kettle; no companions take part. |
| [Potion Lab interactions and brewing](room-potion-lab/README.md) | Potion Lab: E on things; H hums | Potion Lab guide covering herb brewing, drawers, ladder, pot stirring, silver-pot humming secret and the other objects, read from code only. |
| [Greenhouse interactions](room-greenhouse/README.md) | Circle gallery door E then 3; aim and E | Greenhouse routine: gathering herbs, watering, misting, Gerald, gloves, notes, bench, dome and winch, weather and the storm flower's crawlway. |
| [Garden interactions](room-garden/README.md) | Circle room gallery door: E, then 4; in garden E on thing | Garden room interactions: pond, crumb, seats, moonbells, secrets, salmonberry path, gazebo, tea, gates, hours and weather. |

## Not covered

- Castle residents (`residents.gd`, `data/residents.json`): shelved by the creator, so no write-up.

## Findings reported by the writers

Apparent bugs or unfinished things, read from code and not reproduced. Each routine's "Unfinished, suspect or unverified" section has the detail. No Linear issues were filed.

### [Talking to a companion (the main menu)](talk-menu/README.md)

- F 'send her back' does not clear the follow flag, so from the code a follower would be fetched again once she is home and more than 1.55 m from you.
- Tapping or holding Esc at the hairpin's 'Put it in her hair / Lay it in her hand' choice is treated as 'Lay it in her hand', so the gift is given anyway.
- memory.flags.leavesToday is saved but nothing found clears it by day, so after the first tea reading Juniper would always open with the 'leaves are resting' path (the web keeps it per session).

### [Talk a while, and Flirt](chat-and-flirt/README.md)

- Holding Esc mid-flirt (or mid-talk with no question) still awards hearts, while a new-heart announcement that falls during leaving is skipped and never queued again.
- Both women's first Talk write the same single saved day answer, so talking to the second can replace or erase what you told the first (the web does the same), and leaving while the day question is asked at the door drops it for good.
- From reading the code, more_check.gd queues chat then Lonely but calls chat() directly, so the unmatched first item makes it pick the first answer (Good, actually) and still pass.

### [Say something… and What you remember about me](typing-and-memory/README.md)

- Holding Esc during the memory menu's opening line or read-back makes choose() return "stop", so forget("stop") wipes topics and typed lines, switches memory off and saves (read from code, not reproduced).
- type_to never checks leaving, so holding Esc during a typed exchange reopens the text box over the dimmed screen instead of leaving, and ask_name likewise still shows its box.
- The last 8 raw typed lines are saved to together.json but nothing shows or uses them, and "What do you remember about me?" reads only topic facts, so it can answer "Nothing yet" while they are stored.

### [Hold her (hug from the menu)](hug/README.md)

- Holding Esc during the hug, even while she is still walking over, still awards the hug hearts, triggers both heartbeat sounds and records afterHug (read from code, not run).
- The spots chosen for the approach, the 0.31 m hug and the step back never consider the other companion (the web keeps them apart on approach), and the 0.31 m spot is not tested against furniture, so overlap is possible but was not reproduced.
- Unlike the web hug, she is not given a blush or smile as the hug starts; blush appears only when hearts are awarded after her line.

### [Kiss (standing)](kiss/README.md)

- If the kiss raises a hearts level, the awaited level-up line in `fond` is spoken mid-kiss (eyes closed, lips shaped for the kiss, camera 0.2 m from her mouth), whereas the web version queues it for later (read from code, not run).
- The pull-back camera in `together.gd` `kiss` uses a fixed height of 1.62 and ignores the floor height, so on the kitchen half level (about 0.53) the view should drop about half a metre and rise again (read from code, not run).
- Holding Esc to leave before the lips meet still runs the rest of `kiss`, so the kiss is counted, hearts are given and the first-kiss lines are used up, and a level-up line in that window is lost.

### [Pat her head](head-pat/README.md)

- Holding Esc during a pat still awards the hearts, and since sounds are not skipped while waits collapse to one frame, any remaining rustles would fire almost on top of each other (read from code, not run).
- The Godot head-pats bottle dare has no rustle sounds and no dip, although the web dare plays three rustles.
- Godot has no counterpart to the web pat's hair ruffle, glad expression or 9-second linger afterwards.

### [Dance with her](dance/README.md)

- In together.gd dance(), the dancer's second mid-turn line is picked and then overwritten by the watcher's line, so she speaks only once during the turn, and both mid-turn lines bypass line() and get no voice notes.
- The player is moved to the dance spot near the circle room's centre and never returned to where they stood (home_pos is stored but unused).
- The lullaby file is about 37 s long but is cut off abruptly after the 14 s turn and 1.4 s spin.

### [The hug at the door (run-up hug, G key)](door-hug/README.md)

- From code only: walker._directed ignores `up`, so the ladder line, or a greeting after a save restored you on the gallery (greet has no me.up guard), would pull the camera down to floor height.
- From code only: holding Esc to leave the door greeting still runs keepsake and recall invisibly, so remembered items, milestones and due follow-ups can be used up or marked skipped unseen.
- Juniper's opening door line in greet is written straight to the subtitle label, so it has no voice and no mouth movement.

### [Greeting on launch and recalling the last visit](coming-back/README.md)

- Holding Esc to leave the greeting still consumes unheard memories: the slept and recall keepsake flags, the after-your-day answer, new milestones, the remembered mood and a skip on the due follow-up (closing it the second time).
- greet() has no me.up check although keep.gd can restore you onto the ladder gallery at launch, so the women would likely hug from the floor below (read from code, not seen in game).
- The 18 gaps.*.soon lines are never spoken because a return under 6 hours exits greet() before the gap line.

### [Ask her over, send her back, keep close, strolling](call-over-and-follow/README.md)

- F cannot send back a companion who is staying close: her scene state makes call_over summon and hug her again, and the follow flag stays set (read from code, not run).
- Stay close does not hand her to the hallway walking, so the keep-near loop would likely walk her in a straight line past the tower grid and may hide her far down the hall (needs a game test).
- An idle stroll ending within 2.2 m starts a full view-taking hug unasked, and hug_greet does not check whether you are seated or reading (camera effect unverified).

### [Tea leaves (Juniper reads, and Elenwë reads from her cards)](tea-leaves/README.md)

- Juniper's `leavesToday` flag is saved but never cleared by any script, including 'forget everything', so after the first ever reading each later one is treated as a repeat (pout, extra question, fewer hearts, no real-world follow-up line).
- Holding Esc during a reading still awards hearts, and for Juniper also stores a fortune and uses up the first reading even if the card was never seen (read from code, not run).
- Godot's Juniper reading plays no cup clink or paper sound, unlike the web version, and Elenwë's reading shows no cup although the player says they hand it over.

### [Reading aloud and Juniper’s story](reading-aloud/README.md)

- The page-turn sound plays once before Elenwë walks over, and also in bed where she says she reads from memory; unlike the web version she holds no book and does not kneel.
- Choosing "Read me another" plays "One more?" and goes straight to the next title with no reply, whereas the web version has three reply lines.
- Reading in bed never calls noted("read"), so unlike the talk menu and the web version it cannot trigger the bookmark recall line on a later visit.

### [Looking at the stars together](stargazing/README.md)

- Godot does not switch to night first as the web does, so at full golden hour or dawn the star points have zero brightness while both still point out constellations (read from code, not run).
- Holding Esc to leave, even right at the start, still runs the scene to its end in code, so the hearts are awarded and the visit is recorded as stargazing.
- The rose tint set by stargaze (0.22) is never cleared by the scene, so it stays over the returned talk menu until the moment ends or another action resets it.

### [Gifts: the silver hairpin and the violet](gifts/README.md)

- The pick-up remarks contradict the gift: Elenwë says the hairpin is yours to keep and Juniper talks as if already given the violet, then the give lines treat it as new.
- The web's follow-up choice after the first violet (All day / Maybe a little, with replies and extra hearts) is missing from the Godot give_violet.
- A gift cannot be cancelled: tapping Esc on the hairpin choice or holding Esc even while she walks over still completes it, awards hearts and saves or consumes the gift.

### [Spin the bottle](spin-the-bottle/README.md)

- When the bottle lands on you and draws a pack dare, you are asked to take or pass twice (spin_bottle's prompt, then pack_yours' Do it prompt), whereas the web version skips the first.
- Pressing Esc in a sub-menu of your own dare silently picks the last option (for example two cheek kisses), and leaving by held Esc still awards the dare's hearts and kisses plus the closing hearts.
- The Godot game plays no spin ticks or clinks and never uses the bottle 'again' lines, both of which the web version has.

### [Getting into bed, the bed menu, getting up](bed-and-bed-menu/README.md)

- By code reading (not run), holding Esc during a reply in Whisper something or Say something lets the text box come back over a dimmed screen until Esc is pressed again, because type_to never checks that you are leaving.
- get_into_bed and get_up play no cloth rustle, although the web version plays one on getting in and out of bed.
- The unasked bed kiss can still happen after Stay awake a little longer, whereas the web stops that timer while you are tucked in.

### [Kisses in bed](bed-kiss/README.md)

- The unprompted kiss timer keeps running after tuck-in and is not redrawn after sleep (the web pauses it while tucked and redraws it after sleep), so a kiss can come in the dark or right after the morning lines.
- If the kiss raises a hearts level, `fond` speaks the level-up line in the middle of the kiss, with the kiss pose held close to the camera (the web queues it for afterwards); the look was not verified in game.
- No check covers the unprompted kiss or its timer; the existing checks only play the asked-for bed kiss.

### [Tuck-in and lullaby](tuck-in-and-lullaby/README.md)

- Tuck-in's "lights out" only hauls the lanterns up; no code found lowers their light energy (the web does), so the room may stay lit apart from the candles and a screen overlay (read from code, not seen).
- On the duet branch the hums and song run about 9 s past the non-looping 37 s lullaby file, and both hum before an intro line announces the song (timing computed, not heard).
- Unlike the web, staying awake after a tuck-in does not suppress spontaneous bed kisses or slow the murmurs, and no hand or quilt movement shows any tucking.

### [Sleep until morning](sleep-and-morning/README.md)

- Holding Esc to leave during sleep still counts the night, sets dawn, saves the slept flag and gives heart points, whereas the web version stops without counting it (read from code, not run).
- Juniper's fixed tuck line is also the first entry in her tuckIn pool, so the tuck-in can say the same sentence twice.
- After waking at dawn you remain in bed with the music still on the night piece and the time-in-bed state not reset, so bedtime whispers or the late-night suggestion can follow the morning greeting.

### [Idle remarks, duets and noticing you](ambient-chatter/README.md)

- Bed whispers (bed_murmur in together_chatter.gd) do not check whether a line is still showing, so one can replace the getting-in sleep line or the very-late line (read from code, not run).
- The arrival greeting sets no hello cooldown (the web sets 40 s), so a hello can follow it within about 3 s if you stay close.
- Noticed and touched remarks, including the delayed hairpin or violet reaction, do not check for a running duet and can replace a duet line mid-exchange.

### [Leaving the room (the seashell) and goodbyes](goodbye-and-leaving/README.md)

- Likely bug, read from code only: keep.gd restore runs while room.gd is adding extras, before the Sky node exists, so room.get_node("Sky").recall should error, leaving hour, rain and your launch position unrestored and later overwritten by the next save.
- goodbye() sets no camera, walk, facing or gesture, so despite the den-panel comment 'they see you to the door' it is only subtitles and voice blips, possibly with neither woman in view.
- During the 0.9 s after opening the seashell you can still start another moment, in which case goodbye() returns at once and the scene change cuts that moment off.

### [Circle room: things to use, reading pages and sitting](room-things-and-reading/README.md)

- Once the ladder is rolled out, walker.use only climbs it, and no player action was found that rolls it back (only the debug key 6).
- Hauling the lanterns up draws 'lamp off' and 'dark in here' remarks, and tuck in or sleep treats it as putting lamps out, but the lantern light strength is not lowered (the web version dims it).
- Folding furniture, lanterns, roof, curtains and ladder move silently because room.flip plays no sound, whereas the web version plays one for each.

### [Ladder, gallery, the leaning book and the secret nook](gallery-and-secret-nook/README.md)

- Pressing G on the gallery (or an asked-over companion arriving) sets a scene with no camera, so from the code the view should drop to ground height during the 'come down' line and then jump back.
- Climbing keeps your own bearing from the tower's middle instead of putting you at the ladder as the web does, so climbing from just past the middle would land you on the far side of the gallery.
- The G hug is not blocked inside the pocket room, so the companions would be sent toward (70, 70) and probably be placed there after the walk timeout (suspected from code, not run).

### [Reading bench, turning shelf, music box, brewing tea, washing hands](cozy-corner/README.md)

- Apparent bug from code (not run): in the bubble kitchen the moved tea cushions and window seat still run their original free-seat test at the old unmoved spot (bubble_kitchen.gd _follow_seat wrapping room_cozy.gd _seat), so a companion standing there can hide the prompt.
- Juniper's brew lines use the room subtitle with no voice while the kettle reaction uses the companions' subtitle, so quick presses can apparently show two Juniper lines at once.
- Compared with the web, nobody comes to sit beside you on the reading bench, and hand rinsing has only a sound and a view turn.

### [The bubble kitchen](bubble-kitchen/README.md)

- circle_walk._route blocks the other companion only over the first 64 by 64 cells of the 66 by 84 kitchen walking grid, so routes through the far part of the kitchen ignore her (from code, not run).
- walker._bubble_collide always blocks the tea table circle and Juniper's table-up cushion spot, even when the table is sent down or she is elsewhere (from code, not run).
- bubble_kitchen.gd comments are stale: the header still calls it a blockout needing -- --bubble, and _prompts says fixed seats are put away although they now follow the moved furniture.

### [Weather and time of day (T, R, H keys)](sky-weather-and-hours/README.md)

- With the clock running, the hour label falls back to night between about 08:35 and 09:50, darkening the room and allowing a night remark mid-morning (the web curves are the same; read from code, not run).
- Godot stargazing leaves the hour unchanged, whereas the web version first turns it to night with two spoken lines.
- Companion weather remarks do not check whether you are down the tower hallway, so thunder or clock lines may subtitle there with nobody near (unverified).

### [The Lantern Bath: going in, things to use, ducking out](bath-arrival-and-objects/README.md)

- In Maren's plain wash, Q does nothing while the sit-down or a wash part is playing, because BathWash.leave() returns while busy, although the code and key list promise early standing.
- Elenwë's warmWashed line for having washed your hands at the basin is in data/bath_lines.json and used by the web bath, but no Godot code uses it.
- At the mirror, Elenwë's line is replaced after about 1.8 s by the second attendant's, probably too fast to read.

### [The Lantern Bath wash (every step)](bath-wash/README.md)

- In the recorded wash the second attendant's finish line appears at 3.4 s of a 3.57 s goodbye and is then overwritten by the 'Scrubbed...' note in bath_take.gd _done, so it shows for under 0.2 s (from code and data, not seen in game).
- Leaving the recorded wash early with Q does not reset or hide the take's props in _done, so a raised jug or ewer should stay hanging in mid-air until the next wash (from code, not seen in game).
- In the plain (Maren) wash Q does nothing while a step is playing because BathWash.leave() returns when busy, and asking for the pipe there still sends both attendants to idle about 5 s later.

### [Playing during the wash](bath-play/README.md)

- With Maren's plain wash, the splash offer lasts only about 0.5 s, because its window opens at 11.5 s and the part ends at 12.0 s (read from code).
- With Maren's plain wash, Elenwë's surprised eyes can stick after blowing the foam, because the 'fun' mouth replaces the surprise timer before it resets and nothing else writes that shape (read from code).
- Offer replies share the single note line with scripted wash lines, so in the hair part they overwrite each other, sometimes after about 0.1 s with Maren.

### [Wiping the bath mirror](bath-mirror/README.md)

- From reading the code, the 0.8 s glide tweens an unwrapped mouse-look yaw to a wrapped target, so the view could spin one or more full turns if you had turned right round earlier.
- The mirror's old drip trails are meant never to clear, but the refog fades every cleared value to zero, so they vanish within about half a minute and do not return.
- Elenwë's mirror line is replaced after about 1.8 s by the second attendant's, and her three lines are drawn in random order.

### [The herb tray and pipe](pipe-ritual/README.md)

- After choosing "Hold it yourself", holder stays "" and the next _lie_back reads WHO[holder] with no such key, so it likely raises a script error before refreshing the choices (read from code, not reproduced).
- In bath_check.gd _do_pipe's helped pass, help_match returns early because Elenwe has already helped, so that pass appears never to light the pipe or lie back properly.
- Guest coughing is random (Elenwe 45%, Wynn 20%) despite the header comment saying Elenwe coughs every time, and Elenwe's cough lines and Wynn's tease lines in pipe.json are never used.

### [Wynn the ghost: floating, laughing, humming, answering](wynn-ghost/README.md)

- In wynn_ghost.gd the _beats queue is not sorted by time, so laugh chimes queued behind a line's later chimes are held until the line ends and then fire together in one frame (read from code, not heard).
- Between recorded wash presses wash.playing is false while her pose state is normally still 'stand', so _float would likely add the 0.1 m hover and leg dangle to her seated recorded pose (not verified in game).
- The [giggles] and [sighs] cues are stripped from subtitles before the ghost reads them, so unlike the web version spoken lines never make her laugh or sigh outside fixed recording events and pipe acts.

### [The castle hallway: walking it, companions coming along, window seat, rail, doors](hallway-run/README.md)

- A companion told "Stay close to me" is never taken in as a hallway follower; the keep-near loop walks her on the tower grid with a straight last leg into the hallway (possibly through the wall) and she is hidden once the tower is put away (from code, untested).
- Quitting in the hallway and relaunching likely puts you back in the tower, because keep.gd restores the position and applies tower collision before castle_run.gd has been set up (from code, untested).
- While seated in the hallway window seat no "get up" prompt is offered, since the hallway's look() bypasses room_things' stand option; only movement keys stand you up.

### [Going between rooms (stairs, doors, loading screen)](travel-between-rooms/README.md)

- Suspected from code, not run: keep.gd restore calls get_node("Sky") before room.gd has added Sky, so the saved hour, weather and launch position in the circle room are likely never restored.
- A controller cannot use the tower stair: its card accepts only number keys, which pad.gd never sends, and A or B just close it.
- The Garden has no working door out and the Potion Lab and Greenhouse lead only to each other (the lab's corridor door says the way is stuck), so Backspace is the only way home.

### [Library interactions](room-library/README.md)

- Lighting the nook lanterns is handled by wing_library.gd take(), which skips the recorded step, so the nook light n592 is never raised and the lantern that won't light (thing 84) can never be used (read from code, not run).
- The second and later 'roll the ladder along the rail' uses carry a recorded camera move that nothing removes, so they look likely to pull the player beside the ladder at (8.5, 8.6) or (8.5, 3.5) and turn the view (not run).
- Table lamp chains pulled off are probably relit by any weather change, since every mood resets those lights, and pulling a chain makes no sound unlike the web click (not run).

### [Dining Hall interactions, including dinner for two](room-dining-hall/README.md)

- The alcove appears unreachable on foot because floor cells around z -0.88 to -0.72 are closed even with the curtain open (confirmed by script on the room JSON, not in game).
- From the hall some views of the shut curtain offer 'draw the curtain closed', which opens it without the discovery and, through the label match in _drawn_floor, leaves the arch floor blocked.
- The blue moonwax candle's first-time note is instantly replaced by its discovery text because both fire at 1.23 s and one_note only merges notes at time 0.

### [Entrance Hall interactions](room-entrance-hall/README.md)

- The sea-glass bowl is off by one: wing_entrance_hall.gd `used` swaps in the 'never empties' line on the second piece, although its comment and the web say from the third.
- Choosing rain, dawn or golden hour shows the founders' idle 'mumbles something about tea' line, because it is stored as those moods' toast in entrance-hall.json and `_words` only strips it from thing events.
- Recalled discoveries announce 'noted in your journal' again on the first use after re-entering, because `Castle.told` is applied only when a discovery fires and not on recall.

### [Observatory interactions](room-observatory/README.md)

- From code (not run): looking through the telescope once appears to disable it for the rest of the visit, because the recorded step sets enabled 1 to false and neither release() nor the dome lever turns it back on, and wing_observatory.gd's check calls room.use directly so it would not catch this.
- Looking away within the eyepiece's first 0.7 s may leave the telescope invisible and the moon enlarged, since the recorded tracks keep running after release() has restored them.
- On re-entering the room the star-map secret is remembered but the orrery is unsolved and the map locked again, so re-solving shows the 'Secret found' card a second time.

### [Potion Lab interactions and brewing](room-potion-lab/README.md)

- Old Bubbles' brew colour change is very likely invisible, because the first set_mood replaces the liquid material override that wing_potion_lab.setup made, so the later tweens colour a detached material (read from code, not verified in game).
- Brewing neither speeds up the spoon nor draws any steam or pink smoke, although the web version does and the three-of-a-kind line describes a pink cloud.
- A controller cannot hum because pad.gd maps no button to H, so the silver-pot secret needs a keyboard.

### [Greenhouse interactions](room-greenhouse/README.md)

- The crawlway revealed by the storm flower leads nowhere: its go to 'baths' falls through to 'The way is stuck', which immediately replaces the hands-and-knees line (read from code, not run).
- Every use of the brass mister re-sends its secret event, so the 'Secret found' toast replaces the mist line each time, and Godot plays no secret chime for it or for the twelve-herb secret.
- The iron bench toast still tells you to look at 'Stand up', a target the Godot port removes, and unlike the web, sitting does not put the watering can down.

### [Garden interactions](room-garden/README.md)

- The moonlight, pond glow and moonbell glow lights (n3, n44, n186) and the fog mist planes (under n188) sit under nodes marked hidden that no code found ever unhides, so they probably never appear at night or in fog (read from code, not run).
- Scattering a crumb plays only a chime and text (no rainbow or gathering fish), and brushing the moonbells cannot flash them because their node n184 is not a mesh and _look returns early.
- After the first crumb in a visit, kneeling again still says to press E to share a crumb, but E gets you up because seated_use refuses once any Rainbow event is logged.
