extends Node
## The rooftop walk, checked (grid_run.py --headless --path <godot/CircleRoom> --scene res://scenes/rooftops.tscn -- --rooftest):
## the whole route walked on foot with the real stepping (no teleports), every stair climbed and come down, nothing built
## where you can stand, every thing you can use answers, the hour and weather change, the doors lead on.
## With a window and -- --rooftest --out=<dir> it takes pictures instead (--sky=hour,weather, e.g. --sky=0,0).

var room: Node3D
var bad := 0
var seen := 0

func ok(what: String, good: bool, about = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(about))
	Slot.result(self, what, good)
	seen += 1
	if not good:
		bad += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	room = get_parent()
	await frames(6)
	var out := ""
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	if out != "":
		await pictures(out)
	else:
		await logic()
	Slot.finish(self, bad)

## walk to a place the way a player does: step toward it, as the game's own stepping allows
func walk(to: Vector2, seconds := 40.0, within := 0.2) -> bool:
	var t := 0.0
	while room.pos.distance_to(to) > within and t < seconds:
		var dir: Vector2 = (to - room.pos).normalized()
		var was: Vector2 = room.pos
		room._step(room.pos + dir * 0.06)
		var f: float = room._floor(room.pos, room.floor_y)
		if not is_nan(f):
			room.floor_y = f
		if room.pos.distance_to(was) < 0.0005:
			# nudge round a corner of the zones: try either side
			for side in [Vector2(-dir.y, dir.x), Vector2(dir.y, -dir.x)]:
				room._step(room.pos + side * 0.06)
		t += 0.016
	return room.pos.distance_to(to) <= within

func logic() -> void:
	var Build := preload("res://scripts/rooftop_build.gd")
	ok("the walk starts on the leads by the stair door", room.pos.distance_to(Vector2(1.0, 0.45)) < 0.01 and absf(room.floor_y) < 0.01, room.pos)
	ok("zones, blocks and things exist", room.zones.size() > 8 and room.blocks.size() > 4 and room.things.size() > 10, [room.zones.size(), room.blocks.size(), room.things.size()])
	# the route, in order, on foot
	var route := [
		["the ridge, west", Vector2(-9.0, 0.0), 0.0],
		["the foot of the west stair", Vector2(-10.2, 0.0), 0.4],
		["the top of the west stair", Vector2(-13.0, 0.0), Build.H],
		["the west battlement", Vector2(-13.4, -10.0), Build.H],
		["the bell turret", Vector2(-12.8, -19.8), Build.H],
		["round the bell", Vector2(-12.8, -23.6), Build.H],
		["the bridge", Vector2(-6.6, -21.8), Build.H + 0.5],
		["the Top Balcony", Vector2(-1.0, -21.8), Build.H],
		["the balcony's far end", Vector2(2.0, -21.0), Build.H],
		["the ledge walk", Vector2(2.2, -17.0), Build.H],
		["the ledge walk's end", Vector2(2.2, -9.0), Build.H],
		["the tower terrace", Vector2(6.0, -9.0), Build.H],
		["the foot of the lookout stair", Vector2(9.6, -5.0), Build.H],
	]
	for r in route:
		var got: bool = await walk(r[1])
		ok("on foot to " + r[0], got, [room.pos, room.floor_y])
		if got:
			ok("  and standing at the right height", absf(room.floor_y - r[2]) < 0.35, [room.floor_y, r[2]])
	# up the lookout stair, round and round, to the deck
	var phi0 := PI / 2.0
	var arrived := true
	var up := PackedVector2Array()
	for k in 31:
		var phi := phi0 + 1.5 * TAU * k / 30.0
		up.append(Vector2(Build.TOWER.x + cos(phi) * 4.25, Build.TOWER.y + sin(phi) * 4.25))
	for p in up:
		if not await walk(p, 12.0, 0.25):
			arrived = false
			break
	ok("up the lookout's spiral stair", arrived, [room.pos, room.floor_y])
	ok("  to the deck", absf(room.floor_y - Build.DECK) < 0.4, room.floor_y)
	ok("on the deck, across to the telescope", await walk(Vector2(Build.TOWER.x - 1.5, Build.TOWER.y + 0.4), 12.0, 0.4), room.pos)
	# the spiral stair back down
	arrived = true
	var down := up.duplicate()
	down.reverse()
	for p in down:
		if not await walk(p, 12.0, 0.25):
			arrived = false
			break
	ok("and back down the same stair", arrived and absf(room.floor_y - Build.H) < 0.5, [room.pos, room.floor_y])
	# round the tower base to the east stair, down to the leads, and home along the ridge
	for r in [["the east side of the terrace", Vector2(13.2, -6.0), Build.H], ["down the east stair", Vector2(13.2, -2.0), 0.9], ["the ridge, east", Vector2(12.4, 0.0), 0.0], ["the stair door", Vector2(1.2, 0.0), 0.0]]:
		var got: bool = await walk(r[1])
		ok("on foot to " + r[0], got, [room.pos, room.floor_y])
	ok("the loop comes back to the leads", absf(room.floor_y) < 0.3, room.floor_y)
	# things: each is near somewhere you can stand
	for t in room.things:
		var near := false
		var c: Vector3 = t.at
		for z in room.zones:
			for k in 24:
				var p: Vector2 = _sample(z, k / 23.0)
				if Vector2(p.x, p.y).distance_to(Vector2(c.x, c.z)) < float(t.range) * 0.9 + 0.4:
					near = true
					break
			if near:
				break
		ok("you can reach " + (t.words if t.words is String else "the lantern"), near)
	# edges: nothing lets you out
	var before: Vector2 = room.pos
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		room.pos = Vector2(-13.4, -10.0)
		room.floor_y = Build.H
		for i in 120:
			room._step(room.pos + dir * 0.05)
		ok("the battlement holds you in (%s)" % dir, absf(room.pos.x + 13.4) <= 0.85 and room.pos.y < 0.9 and room.pos.y > -20.0, room.pos)
	# the hour and the weather
	for h in 3:
		room.hour_i = h
		room._goal_now()
		room._apply(1000.0)
		await frames(2)
	for w in 4:
		room.wx = w
		room._goal_now()
		room._apply(1000.0)
		await frames(2)
	ok("every hour and weather applies", room.cur.rain > 0.9 and room.cur.stars < 0.01)
	# the roof keeps the castle's clock and weather (scripts/weather.gd), whatever room set them
	var W := preload("res://scripts/weather.gd")
	W.set_hour(room, 12.5)
	W.set_kind(room, "clear")
	await frames(3)
	room._apply(1000.0)
	ok("noon on the castle clock is day on the roof", room.hour_i == 3 and room.cur.sun_l > 1.8 and room.cur.stars < 0.05 and absf(room.hour_f - 12.5) < 0.2, [room.hour_i, room.cur.sun_l, room.hour_f])
	W.set_hour(room, 6.6)
	await frames(3)
	room._apply(1000.0)
	ok("dawn on the clock is dawn on the roof", room.hour_i == 1, [room.hour_i, room.hour_f])
	W.set_hour(room, 7.8)
	await frames(3)
	room._apply(1000.0)
	var between: float = room.cur.sun_l
	ok("between two looks the sky blends (no jump at the hour)", between > 1.6 and between < 2.6, between)
	W.set_kind(room, "storm")
	await frames(3)
	room._apply(1000.0)
	ok("the castle's storm is a storm on the roof", room.wx == 3 and room.cur.rain > 0.5, [room.wx])
	W.set_kind(room, "fog")
	await frames(3)
	room._apply(1000.0)
	ok("the castle's sea fog closes in on the roof", room.fog_k > 0.9 and room.cur.fog_d > 0.02 and not room.rain.emitting, room.cur.fog_d)
	room.hour_i = 2
	room.wx = 1
	room._goal_now()
	ok("choosing a look on the roof sets the castle clock and weather for every room", absf(W.hour(room) - 17.5) < 0.1 and W.kind(room) == "drizzle", [W.hour(room), W.kind(room)])
	room.hour_i = 0
	room.wx = 0
	room._goal_now()
	room._apply(1000.0)
	# the doors both ways
	var Castle := preload("res://scripts/castle.gd")
	ok("the hallway's roof door leads here", Castle.door("circle/run_roof").run == "roof" and Castle.door("rooftops/door").to == "circle/run_roof" and Castle.room("rooftops").scene == "res://scenes/rooftops.tscn")
	ok("the tall door leads over the Moon Bridge to the Moonwell Pavilion, not the library's top floor", Castle.door("rooftops/balcony").to == "moonwell-pavilion/bridge" and Castle.door("moonwell-pavilion/bridge").has("arrive") and Castle.door("moonwell-pavilion/bridge").to == "rooftops/balcony")
	print("rooftop checks: %d, failed %d" % [seen, bad])

func _sample(z: Dictionary, t: float) -> Vector2:
	match z.kind:
		"strip":
			return z.a.lerp(z.b, t)
		"disc":
			return z.c + Vector2(cos(t * TAU), sin(t * TAU)) * z.r * 0.8
		_:
			var phi: float = z.a0 + (z.a1 - z.a0) * t
			return z.c + Vector2(cos(phi), sin(phi)) * (z.r_in + z.r_out) / 2.0
	return Vector2.ZERO

# ---------------------------------------------------------------- pictures
const VIEWS := [
	["start-west", 1.0, 0.45, 0.0, 90.0, -4.0],
	["ridge-south", 4.0, 0.0, 0.0, 170.0, 2.0],
	["west-wall-north", -13.4, -3.0, 1.8, 0.0, 3.0],
	["west-wall-sea", -13.4, -8.0, 1.8, 80.0, 6.0],
	["bell", -12.8, -18.8, 1.8, 0.0, -2.0],
	["bridge-balcony", -9.6, -21.8, 2.1, -90.0, -4.0],
	["bridge-down", -6.6, -21.0, 2.3, 0.0, -52.0],
	["balcony-sea", 0.0, -21.8, 1.8, 90.0, 4.0],
	["balcony-door", -1.6, -21.4, 1.8, -90.0, 6.0],
	["ledge-south", 2.2, -16.0, 1.8, 180.0, -1.0],
	["terrace", 6.0, -6.2, 1.8, -60.0, 8.0],
	["lookout-west", 9.6, -9.0, 7.2, 80.0, 0.0],
	["lookout-moon", 9.6, -9.0, 7.2, 75.0, 20.0],
	["lookout-forest", 9.6, -9.0, 7.2, -90.0, -4.0],
	["lookout-lighthouse", 9.6, -9.0, 7.2, 46.0, 0.0],
	["stair-door", 1.0, -2.6, 0.0, 180.0, 4.0],
	["stair-lantern", 1.2, -0.6, 0.0, 150.0, 28.0],
	["greenhouse-down", -13.4, 1.4, 6.0, 135.0, -38.0],
	["turret-from-west", -3.5, 0.6, 0.0, -100.0, 12.0],
	["roofs-east", -12.8, -19.0, 1.8, -110.0, -10.0],
]

func pictures(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var hour := 0
	var weather := 0
	var only := ""
	for a in Slot.args(self):
		if a.begins_with("--sky="):
			var p := a.trim_prefix("--sky=").split(",")
			hour = int(p[0])
			weather = int(p[1]) if p.size() > 1 else 0
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	room.hour_i = hour
	room.wx = weather
	room._goal_now()
	room._apply(1000.0)
	for v in VIEWS:
		if only != "" and not only.split(",").has(v[0]):
			continue
		room.seated = {}
		room.pos = Vector2(v[1], v[2])
		room.floor_y = v[3]
		room.yaw = deg_to_rad(v[4])
		room.pitch = deg_to_rad(v[5])
		room.eye = room.EYE
		room._place()
		await frames(14)
		var img := get_viewport().get_texture().get_image()
		var path := "%s/%s-%d%d.png" % [dir, v[0], hour, weather]
		img.save_png(path)
		print("picture ", path)
