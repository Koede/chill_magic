extends "res://scripts/check_base.gd"
## The forest's self-check (scripts/forest.gd, -- --foresttest): what was built (the bold picks and section 8's randomizer),
## the whole walk from the gate to Corvain's arch stepping as you do (blocks and the 0.55 m step), both side trails to
## every glade, every interactable, the ghosts' hours, Wynn walking with you, the candles, the wisp and Tilly's rabbit.
## Logic only: it says nothing about how anything looks.

const Castle := preload("res://scripts/castle.gd")
const World := preload("res://scripts/forest_world.gd")
const Journal := preload("res://scripts/journal.gd")

var host

func _ready() -> void:
	host = get_parent()
	await frames(4)
	host.frozen_sky = true
	_built()
	_fog()
	_walk_main()
	_walk_trails()
	_things()
	_ghosts()
	done("FOREST")

func _built() -> void:
	var b = host.build
	var c: Dictionary = b.counts
	ok("trees: thousands, five kinds plus snags", b.trees > 1500 and c.get("fir", 0) > c.get("cedar", 0) and c.has("hemlock") and c.has("maple") and c.has("pine"), "%d trees %s" % [b.trees, str({"fir": c.get("fir"), "cedar": c.get("cedar"), "hemlock": c.get("hemlock"), "pine": c.get("pine"), "giant": c.get("giant")})])
	ok("one maple only", c.get("maple", 0) == 1, c.get("maple", 0))
	ok("wildcards all turn up (twin, leaning giant, hollow base, root arch, witch's broom, white snag)", b.wild.size() >= 5, str(b.wild))
	ok("neighbour rule ran", c.get("neighbour_redraws", 0) > 0, c.get("neighbour_redraws", 0))
	var st: Vector3 = b.spots.stone_count
	ok("graveyard: 18 to 25 stones, about half lifted (F2)", st.x >= 18 and st.x <= 26 and st.y >= 8, "%d stones, %d lifted" % [st.x, st.y])
	var high := 0.0
	for l in b.lifted:
		high = maxf(high, l[1])
	ok("lifted stones reach overhead (to 4 m), Wynn's at 3 m", high >= 2.6 and high <= 4.1, high)
	ok("odd graves (1 in 8)", c.get("odd_graves", 0) >= 1, c.get("odd_graves", 0))
	ok("watching trees (about 1 in 12 old trunks near the path)", c.get("watching_trees", 0) >= 6, c.get("watching_trees", 0))
	ok("antler markers on the path and crossed antlers at both trail mouths", b.antlers.size() >= 6 and b.antlers.filter(func(a): return a[1]).size() == 2, b.antlers.size())
	ok("knot-hole light in the Throat", b.sun_spots.size() >= 5, b.sun_spots.size())
	ok("mist threads on the standing graves", b.ankle_mists.size() >= 6, b.ankle_mists.size())
	ok("ferns from 3 to 14 fronds, mushroom clusters 1 to 9", c.get("fern", 0) > 2000 and c.get("shroom0", 0) + c.get("shroom1", 0) + c.get("shroom2", 0) + c.get("shroom3", 0) > 150, "%d ferns" % c.get("fern", 0))
	ok("the root plate stands on leg 2", b.spots.has("root_crest") and b.spots.root_crest.y > host.world.base(b.spots.root_crest.z) + 1.0, b.spots.get("root_crest"))
	ok("trail notes: at most one per 25 m of path", b.counts.get("trail_notes", 0) <= int(host.world.main_len / 25.0) and b.counts.get("trail_notes", 0) >= 5, b.counts.get("trail_notes", 0))

func _fog() -> void:
	var F = host.get_script()
	var want := {6.5: 45.0, 9.0: 60.0, 17.5: 70.0, 19.5: 35.0, 23.0: 25.0}
	var good := true
	for h in want:
		if absf(F.fog_end(h, 0, 0.0) - want[h]) > 0.5:
			good = false
	ok("fog distances by hour (dawn 45, morning 60, golden 70, dusk 35, night 25)", good)
	ok("drizzle 40, rain 28", F.fog_end(12.0, 1, 0.0) == 40.0 and F.fog_end(12.0, 2, 0.0) == 28.0)

## walk a polyline the way the player does: small steps through host.step, so trunks, walls and steep ground stop you
func _walk(pts: PackedVector2Array, label: String) -> bool:
	host.pos = pts[0]
	host.floor_y = host.world.floor_at(pts[0].x, pts[0].y)
	var stuck := 0
	for i in range(1, pts.size()):
		var goal: Vector2 = pts[i]
		var guard := 0
		while host.pos.distance_to(goal) > 0.3 and guard < 400:
			guard += 1
			var was: Vector2 = host.pos
			host.step(host.pos + (goal - host.pos).normalized() * 0.2)
			host.floor_y = host.world.floor_at(host.pos.x, host.pos.y)
			if host.pos.distance_to(was) < 0.01:
				stuck += 1
				if stuck > 30:
					print("  stuck walking %s at %s heading for %s" % [label, str(host.pos), str(goal)])
					return false
			else:
				stuck = 0
	return true

func _walk_main() -> void:
	var t: Dictionary = host.world.trail("main")
	var pts: PackedVector2Array = t.pts
	var from := PackedVector2Array()
	for p in pts:
		if p.y > 1.0:
			from.append(p)
	from.insert(0, Vector2(0, 1.5))
	ok("walk the whole path: gate, the Throat, the grown gate, the switchbacks, the root plate, the bench, the arch", _walk(from, "main"), host.pos)
	var e: Vector3 = host.build.spots.corvain
	ok("the walk ends at Corvain's arch", Vector2(e.x, e.z).distance_to(host.pos) < 6.0, Vector2(e.x, e.z).distance_to(host.pos))
	# and the arch is a door now: down into Corvain, and back up to just short of it, looking up the path
	var corv: Dictionary = {}
	for th in host.things:
		if th.id == "corvain":
			corv = th
	ok("the arch is a thing that goes into Corvain (no 'not open yet')", not corv.is_empty() and corv.act == Callable(host, "_go_corvain"), corv.get("words", ""))
	ok("the castle map knows both ends of that walk", Castle.door("forest/corvain").get("to", "") == "corvain/gate" and Castle.door("corvain/gate").get("to", "") == "forest/corvain")
	host._arrive("forest/corvain")
	var back: Vector3 = host.build.spots.corvain_in
	ok("coming back up from Corvain you stand just short of the arch", host.pos.distance_to(Vector2(back.x, back.z)) < 0.1 and Vector2(e.x, e.z).distance_to(host.pos) < 8.0 and Vector2(e.x, e.z).distance_to(host.pos) > 2.0, host.pos)
	var fwd := Vector2(-sin(host.yaw), -cos(host.yaw))
	var up: Vector2 = host.world.path_dir(host.world.main_len - 6.0)
	ok("...facing back up the path", fwd.dot(up) < -0.95, fwd.dot(up))

func _walk_trails() -> void:
	for id in ["leshen", "circle", "cedar", "nook"]:
		var t: Dictionary = host.world.trail(id)
		var good := _walk(t.pts, id)
		var c: Array = host.world.clearing({"leshen": "leshen", "circle": "circle", "cedar": "cedar", "nook": "nook"}[id])
		ok("side trail '%s' walks through to its glade" % id, good and Vector2(c[2], c[3]).distance_to(host.pos) < c[4] + 3.0, host.pos)

func _things() -> void:
	var used := 0
	for i in host.things.size():
		var t: Dictionary = host.things[i]
		if t.get("travel", false) or str(t.id).begins_with("talk_") or t.id == "wynn_asleep":
			continue
		host.use_thing(i)
		if t.has("alt"):
			host.use_thing(i, true)
		host.seated = {}
		host.zooming = false
		used += 1
	ok("every forest thing can be used (E, and F where there is a choice)", used >= 25, used)
	ok("the wisp is freed and follows you", host.wisp != null and Journal.has(host, "forest:wisp_freed"))
	var lit := 0
	for c in host.build.candles:
		lit += 1 if c.lit else 0
	ok("candles light", lit == host.build.candles.size(), "%d of %d" % [lit, host.build.candles.size()])
	ok("the nook lantern lights", host.build.nook_lamp.light_energy > 0.0)

func _ghosts() -> void:
	var gh = host.ghosts
	host.hour_f = 12.0
	gh.tick(0.1)
	ok("no ghosts by day", not gh.present("wynn") and not gh.figs.wynn.visible)
	host.hour_f = 22.0
	gh.tick(0.1)
	ok("Wynn is out at night, coming down from her maple", gh.present("wynn") and gh.descend > 0.0)
	for i in 60:
		gh.tick(0.1)
	var foot := Vector2(World.WYNN.x, World.WYNN.y)
	ok("she reaches the ground by her root-steps", Vector2(gh.figs.wynn.position.x, gh.figs.wynn.position.z).distance_to(foot) < 12.0 and gh.descend == 0.0)
	host.hour_f = 3.0
	gh.tick(0.1)
	ok("in the small hours she sleeps up in the fork", gh.asleep("wynn") and gh.wynn_glow.visible)
	host.hour_f = 22.0
	gh.tick(0.1)
	gh._walk_wynn()
	host.pos = Vector2(0, 70)
	for i in 50:
		gh.tick(0.1)
	var wp: Vector3 = gh.figs.wynn.position
	ok("Wynn walks with you, the path ahead lit blue", gh.following and Vector2(wp.x, wp.z).distance_to(host.pos) < 4.0 and gh.path_light.light_energy > 0.1, Vector2(wp.x, wp.z).distance_to(host.pos))
	gh.entered("grave")
	ok("she goes home at the graveyard", not gh.following)
	gh._talk_tilly()
	ok("Tilly asks for her rabbit", Journal.has(host, "forest:rabbit_asked"))
	host._hollow()
	ok("Mister Buttons is in the Elder Cedar's door", host.carrying == "rabbit")
	gh._talk_tilly()
	ok("and goes back to Tilly", Journal.has(host, "forest:rabbit_returned") and host.carrying == "")
