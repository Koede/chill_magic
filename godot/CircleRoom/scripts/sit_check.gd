extends "res://scripts/check_base.gd"
## Every place you can sit really works as a seat (FWI-87):
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/parity.gd -- --sit-test
## The seats are the game's own lists: every thing in the circle room that offers "sit" or "lie" (room_things.gd), the
## bath's rest seats (bath_use.gd RSEATS) and the attendants' seated spots (data/bath_anim.json). For you: something to
## sit on under your eyes at a seated height, nothing against your face, and standing up leaves you on the floor, clear
## of the furniture and able to walk. For them: the hips at their pose's height over the seat and the thighs level.

const EYE_OVER := [0.35, 1.05]      # metres from your seated eye down to what you sit on
const FACE := 0.08                  # nothing solid this close to your eye
const HIP := {"rimsit": 0.10, "sitpouf": 0.15}      # how far her hip joint sits over the seat (bath_folk.gd _draped())
const HIP_OFF := 0.07               # either way from that
const THIGH := 25.0                 # degrees from level

func under(list: Array, from: Vector3, far := 1.4) -> Dictionary:
	return crossed(list, from, from + Vector3.DOWN * far)

# you, just sat: what is under you and what is in your face
func seated(what: String, list: Array, eye: Vector3) -> void:
	var found := []      # what lies under the eye, and just round about: some eyes are a little off their seat
	var good := false
	for off in [Vector3.ZERO, Vector3(0.12, 0, 0), Vector3(-0.12, 0, 0), Vector3(0, 0, 0.12), Vector3(0, 0, -0.12)]:
		var got := under(list, eye + off)
		if not got.is_empty():
			var drop: float = eye.y - got.at.y
			found.append([got.name, snappedf(drop, 0.01)])
			good = good or drop > EYE_OVER[0] and drop < EYE_OVER[1]
	ok("%s: something to sit on under you, at a seated height" % what, good, "your eye is at %s; below it (name, metres down): %s" % [eye, found])
	var near := []
	for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
		var got := crossed(list, eye, eye + d * FACE)
		if not got.is_empty():
			near.append([got.name, snappedf(eye.distance_to(got.at), 0.01)])
	ok("%s: nothing against your face" % what, near.is_empty(), near)

# can you walk off from where you were stood up
func walks(me, turn: Callable) -> bool:
	var from: Vector2 = me.pos
	for yaw in [0.0, PI / 2, PI, -PI / 2]:
		turn.call(yaw)
		press(KEY_W, true)
		await wait(0.6)
		press(KEY_W, false)
		await wait(0.2)
		if me.pos.distance_to(from) > 0.15:
			return true
	return false

func _ready() -> void:
	Engine.set_meta("greeted", true)
	get_tree().change_scene_to_file("res://main.tscn")
	await wait(2.5)
	await _circle()
	await _bath()
	skip("what their bodies pass through when sat", "measured on the real meshes by --cliptest (circle room) and --bathcliptest (bath)")
	done("SIT")

func _circle() -> void:
	var room := get_tree().current_scene
	var me = room.player
	var h = me.hands
	var t = room.together
	t.tidy()
	t.ambient = false
	t.hello_in = {"elenwe": 1e9, "juniper": 1e9}
	for who in room.folk.figures:      # the two of them stand well aside, so that no seat of yours is taken
		room.folk.scene_take(who)
		room.folk.scene_pose(who, "stand", Vector2(60.0 + room.folk.figures.keys().find(who), 0.0), 0.0, 0.0)
	for k in ["desk", "tea"]:
		var p: Dictionary = room.parts[k]
		p.on = true
		p.t = 1.0
		room._pose(p)
	h.cozy.bench.on = true
	await wait(4.0)
	var list := solids(room)
	var seats := []
	for s in h.list:
		var at: Vector3 = s.pos.call()
		me.up = false
		me.pos = Vector2(at.x, at.z)
		var words: String = s.label.call()
		if words.begins_with("sit") or words.begins_with("lie"):
			seats.append([s, words])
	var ids: Array = seats.map(func(x): return x[0].id)
	ok("the circle room offers its seats", ["bench_sit", "tea_cushion", "stool", "bay", "nook_sit"].all(func(i): return i in ids), ids)
	for pair in seats:
		var s: Dictionary = pair[0]
		var what := "circle room, %s (\"%s\")" % [s.id, pair[1]]
		var at: Vector3 = s.pos.call()
		me.up = false
		me.pos = me.collide(Vector2(at.x, at.z))
		me.floor_y = me.floor_at(me.pos)
		await wait(0.3)
		s.act.call()
		await wait(2.5)
		ok("%s: you sit" % what, not h.seat.is_empty())
		if h.seat.is_empty():
			continue
		seated(what, list, me.global_position)
		h.stand()
		await wait(0.8)
		var off: float = me.collide(me.pos).distance_to(me.pos)
		ok("%s: you stand up onto the floor, clear of the furniture" % what, h.seat.is_empty() and off < 0.03 and absf(me.floor_y - me.floor_at(me.pos)) < 0.08, [me.pos, off, me.floor_y, me.floor_at(me.pos)])
		ok("%s: and can walk away" % what, await walks(me, func(y): me.yaw = y), me.pos)
	# the two of them, where they sit when the room opens
	for who in room.folk.figures:
		var f: Dictionary = room.folk.figures[who]
		room.folk.scene_home(who)
		await wait(1.0)
		var hip: Vector3 = f.skel.global_transform * f.skel.get_bone_global_pose(f.skel.find_bone("J_Bip_L_UpperLeg")).origin
		var got := under(list, hip, 0.8)
		var over: float = 99.0 if got.is_empty() else hip.y - got.at.y
		ok("circle room, %s at home: her hip rests on what is under her" % who, over > 0.02 and over < 0.35, "hip %s, %s" % [hip, "nothing under it" if got.is_empty() else "%.2f m over %s" % [over, got.name]])

func _bath() -> void:
	get_tree().change_scene_to_file("res://scenes/bath.tscn")
	await wait(3.0)
	var b := get_tree().current_scene
	var list := solids(b)
	ok("the bath has its rest seats", b.use.RSEATS.size() >= 5, b.use.RSEATS.size())
	for r in b.use.RSEATS:
		var what := "bath, %s (\"%s\")" % [r.id, r.label]
		b.pos = b._collide(Vector2(r.out[0], r.out[1]))
		await wait(0.3)
		b.use._sit(r)
		await wait(1.5)
		ok("%s: you sit" % what, b.use.seat != null)
		seated(what, list, b.cam.global_position)
		b.use.stand()
		await wait(0.8)
		var off: float = b._collide(b.pos).distance_to(b.pos)
		ok("%s: you stand up onto the floor, clear of the furniture" % what, b.use.seat == null and off < 0.03 and absf(b.floor_y - b._floor(b.pos)) < 0.12, [b.pos, off, b.floor_y, b._floor(b.pos)])
		ok("%s: and can walk away" % what, await walks(b, func(y): b.yaw = y), b.pos)
	var actors = b.actors
	var sat := 0
	for who in actors.folk_ids:
		var f: Dictionary = actors.folk_ids[who]
		var table: Dictionary = actors.anim.spots["elenwe" if who == "elenwe" else "second"]
		var name_: String = "elenwe" if who == "elenwe" else b.second_name
		for spot in table:
			var pose: String = table[spot].pose
			if not HIP.has(pose):
				continue
			sat += 1
			var what := "bath, %s at \"%s\" (%s)" % [name_, spot, pose]
			actors.go(who, spot, true)
			await wait(2.0)
			var sk: Skeleton3D = f.skel
			var joint := func(n: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
			var hip: Vector3 = joint.call("J_Bip_L_UpperLeg")
			var got := under(list, hip, 0.8)
			var over: float = 99.0 if got.is_empty() else hip.y - got.at.y
			if f.ghost:
				skip("%s: hip height" % what, "she floats just over her seats (as in the web bath)")
			else:
				ok("%s: her hip is at the height that pose sits on a seat" % what, absf(over - HIP[pose]) < HIP_OFF, "%s, wanted %.2f" % ["nothing under it" if got.is_empty() else "%.2f m over %s" % [over, got.name], HIP[pose]])
			var worst := 0.0
			for side in ["L", "R"]:
				var thigh: Vector3 = (joint.call("J_Bip_%s_LowerLeg" % side) - joint.call("J_Bip_%s_UpperLeg" % side)).normalized()
				worst = maxf(worst, absf(rad_to_deg(asin(clampf(thigh.y, -1.0, 1.0)))))
			ok("%s: her thighs lie along the seat" % what, worst < THIGH, "%.0f degrees from level" % worst)
	ok("the attendants have seated spots to try", sat >= 2, sat)
