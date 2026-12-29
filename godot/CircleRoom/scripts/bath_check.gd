extends Node
## Plays the whole wash and checks it: godot --path . res://scenes/bath.tscn -- --bathtest
## Pictures go to shots/ (one every two seconds of the wash, plus the clothing check with all bubbles removed),
## and the loudest sound heard in each part is printed.

@onready var b = get_parent()
var bad := 0
var peak := -200.0
var cued := []             # lines seen on screen with a [stage cue] still in them

func ok(what: String, good: bool, note = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(note))
	Slot.result(self, what, good)
	if not good:
		bad += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _process(_dt: float) -> void:
	if b.use.note.text.contains("[") and not b.use.note.text in cued:
		cued.append(b.use.note.text)
	_your_view()
	_hair_watch(_dt)
	_framing_watch(_dt)
	_rail_watch(_dt)
	peak = maxf(peak, AudioServer.get_bus_peak_volume_left_db(0, 0))

func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return      # nothing is ever drawn there, so the wait below would never end
	await RenderingServer.frame_post_draw
	DebugFilm.photo(get_viewport(), "res://shots/bath_%s.png" % n)

func view(p: Vector2, look: Vector2, pitch := -0.15) -> void:
	b.pos = p
	var d := look - p
	b.yaw = atan2(-d.x, -d.y)
	b.pitch = pitch

# stand back and look at one of them, with the water effects off, from in front
func inspect(who: String, name_: String, back := false, away := 1.6, height := 1.45) -> void:
	var node: Node3D = b.folk[who]
	var skel := Folk._find_skel(node)
	var hips: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Hips")).origin
	var ahead := -node.global_basis.z.normalized() * (-1.0 if back else 1.0)
	var cam := Camera3D.new()
	cam.fov = 55
	b.add_child(cam)
	var at := hips + Vector3(ahead.x, 0, ahead.z).normalized() * away + Vector3(0, height - 0.9, 0)
	var r: Dictionary = b.data.bounds      # stay inside the walls
	at.x = clampf(at.x, r.x0 + 0.08, r.x1 - 0.08)
	at.z = clampf(at.z, r.z0 + 0.08, r.z1 - 0.08)
	cam.global_position = at
	cam.look_at(hips + Vector3(0, 0.12, 0))
	cam.current = true
	await wait(0.15)
	await shot(name_)
	cam.queue_free()
	b.cam.current = true

var _looking := false      # this check is looking about (down at you, round them), not your view as played: not watched
func clothing(name_: String) -> void:
	_looking = true
	var shown: bool = b.water.visible
	b.water.visible = false
	var bubbles: GPUParticles3D = b.water.wynn_bubbles
	if bubbles != null:
		bubbles.visible = false
	for who in b.folk:
		await inspect(who, "dressed_%s_%s_front" % [name_, who])
		await inspect(who, "dressed_%s_%s_back" % [name_, who], true)
	b.water.visible = shown
	if bubbles != null:
		bubbles.visible = true
	_looking = false

# your own body: your own look down, then from all round, with the water and without
func yourself(name_: String) -> void:
	_looking = true
	var was: float = b.pitch
	for p in [-0.75, -1.35]:
		b.pitch = p
		await wait(0.4)
		await shot("you_%s_down_%d" % [name_, int(-p * 100)])
	b.pitch = was
	var you: Node3D = b.wash.you
	var skel := Folk._find_skel(you)
	var chest: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Chest")).origin
	var ahead := -skel.global_basis.z
	ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	var cam := Camera3D.new()
	cam.fov = 55
	b.add_child(cam)
	# nobody standing in the way of this camera (the recording shows them again every frame, so they are left out of its view)
	var others := []
	for who in b.folk:
		for m in b.folk[who].find_children("*", "VisualInstance3D", true, false):
			others.append([m, m.layers])
			m.layers = 1 << 15
	cam.cull_mask &= ~(1 << 15)
	for wet in [true, false]:
		b.water.visible = wet
		var views := {"front": ahead, "left": ahead.rotated(Vector3.UP, 1.5), "right": ahead.rotated(Vector3.UP, -1.5), "back": -ahead}
		for v in views:
			cam.look_at_from_position(chest + views[v] * 0.8 + Vector3(0, 0.75, 0), chest - Vector3(0, 0.15, 0))
			cam.current = true
			await wait(0.15)
			await shot("you_%s_%s_%s" % [name_, v, "water" if wet else "dry"])
	b.water.visible = true
	for m in others:
		if is_instance_valid(m[0]):
			m[0].layers = m[1]
	cam.queue_free()
	b.cam.current = true
	_looking = false

# what your own eyes are turned to all through the wash: how far off the middle of the view each of their bodies is, and how near
var ahead_of_you := {}
var seated_for := 0.0      # seconds of the recorded wash sat in the tub, and of those, with her body in your picture
var her_seen := 0.0
func _your_view() -> void:
	if not (b.wash is BathTake) or not b.cam.current:
		return
	_her_body()
	if not b.wash.playing:
		return
	var eye: Vector3 = b.cam.global_position
	var look: Vector3 = -b.cam.global_basis.z
	for who in b.folk:
		var skel := Folk._find_skel(b.folk[who])
		var lo: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Hips")).origin
		var hi: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_UpperChest")).origin
		var at := Geometry3D.get_closest_point_to_segment(eye, lo, hi)
		for k in 5:
			var p := lo.lerp(hi, k / 4.0)
			var off := rad_to_deg(look.angle_to(p - eye))
			var key := "%s %s" % [b.wash.take_name, who]
			var was: Array = ahead_of_you.get(key, [999.0, 0.0, 9.0, 0.0])
			if off < was[0]:
				was[0] = off
				was[1] = eye.distance_to(p)
			was[2] = minf(was[2], eye.distance_to(at))
			if off < 20.0 and eye.distance_to(p) < 0.6:
				was[3] += get_process_delta_time()
			ahead_of_you[key] = was

# seated in the tub, is Elenwë's body (hips to upper chest) anywhere in your picture on a 16:9 screen? (row 68)
func _her_body() -> void:
	if not b.wash.on or b.eye > 0.6 or b.pos.distance_to(BathTake.SEAT) > 0.15:
		return
	seated_for += get_process_delta_time()
	var skel := Folk._find_skel(b.folk["elenwe"])
	var tall := tan(deg_to_rad(b.cam.fov / 2.0))
	for n in ["Hips", "Spine", "Chest", "UpperChest"]:
		var p: Vector3 = b.cam.global_transform.affine_inverse() * (skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_" + n)).origin)
		if p.z < 0.0 and absf(p.x / p.z) < tall * 16.0 / 9.0 and absf(p.y / p.z) < tall:
			her_seen += get_process_delta_time()
			return

# The jugs over you, hair wash and rinse (design bible row 69): when their water shows, whether it sounds, and whether it
# is in your picture.
var hair := {"runs": [], "falling": 0, "heard": 0, "seen": 0, "left": 0}
var _hair_part := ""
var _hair_clock := 0.0
var _hair_was := false
func _hair_watch(dt: float) -> void:
	if b.water == null or b.water.over == null or b.wash == null:
		return
	var w = b.wash
	var part: String = w.take_name if w is BathTake else ("step%d" % w.step if w.on and w.step >= 0 else "")
	if part != _hair_part:
		_hair_part = part
		_hair_clock = 0.0
	_hair_clock = w.t if w is BathTake else _hair_clock + dt
	var o = b.water.over
	if o.on:
		if not _hair_was:
			hair.runs.append([part, snappedf(_hair_clock, 0.01), 0.0])
		hair.runs[-1][2] += dt
		if o.since > 0.7:      # the first of it has had time to reach the water
			hair.falling += 1
			hair.heard += int(b.sound.pouring if w is BathTake else b.sound.over_player.playing)
			hair.seen += int(_ropes_in_picture() >= o.ropes.size() / 2 and o.drops.emitting and o.foam.emitting)
	elif o.after > o.TAIL + 0.3 and _water_left():
		hair.left += 1
	_hair_was = o.on

# how many of the falling ropes cross your picture on a 16:9 screen
func _ropes_in_picture() -> int:
	var tall := tan(deg_to_rad(b.cam.fov / 2.0))
	var n := 0
	for rope: MeshInstance3D in b.water.over.ropes:
		for k in 9:
			var p: Vector3 = b.cam.global_transform.affine_inverse() * (rope.global_transform * Vector3(0, k / 8.0 - 0.5, 0))
			if rope.visible and p.z < 0.0 and absf(p.x / p.z) < tall * 16.0 / 9.0 and absf(p.y / p.z) < tall:
				n += 1
				break
	return n

func _water_left() -> bool:
	var o = b.water.over
	return o.drops.emitting or o.foam.emitting or o.splash.emitting or o.ropes.any(func(r): return r.visible)

# the leg wash (row 73): while your legs are right out, how far your heels are from the rail, and how near a hand of
# theirs comes to your shins and feet
var rail := {"seen": 0, "gap": [9.0, -9.0], "rests": 9.0, "hand": 9.0, "by": "", "late": 0.0, "down": true, "mine": 0.0, "loose": false}
func _rail_watch(dt: float) -> void:
	if not b.wash.on:
		return
	var part: String = b.wash.take_name if b.wash is BathTake else "step%d" % b.wash.step
	var sk: Skeleton3D = b.wash.you_skel if b.wash is BathTake else b.body.skel
	var up: float = b.wash.legs_up if b.wash is BathTake else b.body.legs_up
	if part == "step3" and up > 0.0:
		rail.down = false
	rail.late -= dt
	if part != "step1" or up < 0.999 or rail.late > 0.0:
		return
	rail.late = 0.25
	rail.seen += 1
	for foot in feet_on_rail(sk):
		rail.gap = [minf(rail.gap[0], foot[0]), maxf(rail.gap[1], foot[0])]
		rail.rests = minf(rail.rests, foot[2])
	for sd in ["L", "R"]:
		var at := func(n: String): return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("J_Bip_%s_%s" % [sd, n])).origin
		var h: Vector3 = at.call("Hand")
		rail.mine = maxf(rail.mine, h.distance_to(Geometry3D.get_closest_point_to_segment(h, at.call("UpperLeg"), at.call("LowerLeg"))))
	rail.loose = rail.loose or b.wash is BathTake and b.wash.cloth[1].visible
	var legs := skin_points(sk, ["J_Bip_L_LowerLeg", "J_Bip_L_Foot", "J_Bip_L_ToeBase", "J_Bip_R_LowerLeg", "J_Bip_R_Foot", "J_Bip_R_ToeBase"])
	for who in b.folk:
		var o := Folk._find_skel(b.folk[who])
		for n in ["L_Hand", "L_Middle1", "L_Middle3", "R_Hand", "R_Middle1", "R_Middle3"]:
			var h: Vector3 = o.global_transform * o.get_bone_global_pose(o.find_bone("J_Bip_" + n)).origin
			for q in legs:
				if h.distance_to(q) < rail.hand:
					rail.hand = h.distance_to(q)
					rail.by = "%s %s at %.1f s" % [who, n, b.wash.t if b.wash is BathTake else 0.0]

func rail_checks() -> void:
	ok("in the leg wash your legs reach right out to the rail (row 73)", rail.seen > 5, rail.seen)
	ok("your heels lie on the rail: neither sunk in it nor above it, to 6 mm", rail.seen > 5 and rail.gap[0] > -0.006 and rail.gap[1] < 0.006, rail.gap)
	ok("on top of it, not against its side from below", rail.rests > 0.0, rail.rests)
	ok("no hand of theirs goes into your shins or feet", rail.hand > 0.018, [rail.hand, rail.by])
	ok("your hands go up with your thighs and stay on them", rail.seen > 5 and rail.mine < 0.22, rail.mine)
	ok("no loose linen lies over your lap: your wrap, part of you, is what covers it", rail.seen > 5 and not rail.loose, rail.loose)
	ok("and your legs are down again by the tea", rail.down, rail.down)

func hair_checks() -> void:
	var runs: Array = hair.runs
	var shows := func(n: int, part: String, at: float, long: float) -> bool:
		return runs.size() == 2 and runs[n][0] == part and absf(runs[n][1] - at) < 0.35 and absf(runs[n][2] - long) < 0.4
	ok("the jug over your hair shows once, in the hair wash, about 3.4 s in, for about 2 s (row 69)", shows.call(0, "step0", 3.43, 2.0), runs)
	# the recorded rinse's two jugs overlap: one fall of water from the first tipped to the last, about 14.4 to 16.9 s
	ok("the rinse shows once, in the rinse, for as long as its jugs pour (row 69)", shows.call(1, "step1", 14.42 if b.wash is BathTake else 7.8, 2.44), runs)
	ok("its water and foam fall inside your picture", hair.falling > 10 and hair.seen >= hair.falling * 0.95, "%d of %d frames" % [hair.seen, hair.falling])
	ok("and are heard as they fall", hair.falling > 10 and hair.heard >= hair.falling - 1, "%d of %d frames" % [hair.heard, hair.falling])
	ok("and are gone once the jug is tipped back", hair.left == 0 and not b.water.over.on and not _water_left(), hair.left)

# The hair pour and the rinse on their own, from your own eyes, with their checks; with a window, pictures through them go
# to --out=<folder> (default shots/hair/):  grid_run.py --path <here> --scene res://scenes/bath.tscn -- --bathtest --hair [--second=maren]
func hair_alone() -> void:
	var out := "res://shots/hair"
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.substr(6)
	var drawn := DisplayServer.get_name() != "headless"
	var vp: SubViewport
	var eyes: Camera3D
	if drawn:
		DirAccess.make_dir_recursive_absolute(out)
		vp = SubViewport.new()
		eyes = Camera3D.new()
		vp.size = SEEN
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.add_child(eyes)
		add_child(vp)
		eyes.current = true
	view(Vector2(1.6, 3.3), Vector2(3.2, 1.6))
	b.wash.enter()
	while b.wash.busy:
		await wait(0.1)
	var rinse := [14.6, 15.3, 16.2, 17.2, 18.2] if b.wash is BathTake else [7.5, 8.3, 9.2, 10.2, 11.2]
	for part in [["hair", [2.8, 3.6, 3.9, 4.3, 4.8, 5.3, 5.65, 6.4]], ["rinse", rinse]]:
		b.wash.press()
		var times: Array = part[1]
		var clock := 0.0
		while b.wash.busy:
			await get_tree().process_frame
			clock = b.wash.t if b.wash is BathTake else clock + get_process_delta_time()
			if drawn:
				eyes.global_transform = b.cam.global_transform
				eyes.fov = b.cam.fov
				eyes.near = b.cam.near
				if not times.is_empty() and clock >= times[0]:
					var at: float = times.pop_front()
					await RenderingServer.frame_post_draw
					vp.get_texture().get_image().save_png("%s/%s_%s_%04.1f.png" % [out, b.second_name, part[0], at])
					print("HAIR picture, %s at %.2f s, yaw %.3f pitch %.3f, ropes in view %d" % [part[0], clock, b.yaw, b.pitch, _ropes_in_picture()])
	await wait(2.0)
	hair_checks()

# standing up while a jug pours takes its water and its noise away: once in the hair wash, once in the rinse
func hair_left_early() -> void:
	for part in 2:
		await wait(7.0)
		b.wash.enter()
		while b.wash.busy:
			await wait(0.1)
		for n in part + 1:
			while b.wash.busy:
				await wait(0.1)
			b.wash.press()
		while not b.water.over.on and b.wash.busy:
			await wait(0.1)
		await wait(0.5 if part == 0 else 1.5)      # in the rinse, with both jugs tipped
		var was: bool = b.water.over.on
		b.wash.busy = false
		b.wash.leave()
		await wait(b.water.over.TAIL + 0.3)
		ok("standing up during the %s takes its water with it" % ["pour", "rinse"][part], was and not b.water.over.on and not b.sound.pouring and not _water_left(), was)
		while b.wash.leaving:
			await wait(0.1)

# design bible row 69: the web page's still figures are out of the room's model (scripts/godot/slim_glb.py
# --drop-figures). A fail here on an unchanged model means this copy still holds the old import.
func no_still_figures() -> void:
	var left := []
	for mi: MeshInstance3D in b.room_node.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m != null and (m.resource_name.begins_with("F00_") or m.resource_name.begins_with("M00_")):
				left.append(str(mi.name))
	ok("the room's model holds none of the web page's still figures", left.is_empty(), [left.size(), left.slice(0, 4)])

# What each attendant is to your own eyes all through a wash (design bible rows 42 and 69), frame by frame, from her bones
# on a 16:9 screen. Three things may never happen: she hangs in the air over the bath (the room's floor under her hips is
# below the water, and nothing of her is down in it); you look up at her from underneath (hips or legs in your picture more
# than STEEP degrees above your eyes); or she fills your picture.
const STEEP := 15.0
const MOST := 0.5
const NEAR := 0.10      # and Elenwe, stood or sat at her place a step from you at the towel and the tea, takes up this much at most
const STILL := 0.3      # (she is at her place when her hips move less than this, metres a second)
const FIGURE := ["C_Hips", "C_Chest", "C_Head", "L_UpperLeg", "R_UpperLeg", "L_LowerLeg", "R_LowerLeg", "L_Foot", "R_Foot",
	"L_ToeBase", "R_ToeBase", "L_Hand", "R_Hand", "L_UpperArm", "R_UpperArm"]
var framed := {}             # "part who" -> {"aloft": s, "below": s, "steepest": degrees, "fill": largest share of the picture, "still": the same while she stands or sits}
var _hips_was := {}
var _framed_tail := 0.0
var _framed_part := ""
func _framing_watch(dt: float) -> void:
	if b.wash == null or not b.cam.current or _looking:
		return
	var w = b.wash
	if w.on:
		_framed_tail = 8.0      # the goodbye, and their way back to their places
		_framed_part = (w.take_name if w is BathTake else ("step%d" % w.step if w.step >= 0 else "sit"))
	else:
		_framed_tail -= dt
		if _framed_tail <= 0.0:
			return
	var tall := tan(deg_to_rad(b.cam.fov / 2.0))
	var wide := tall * 16.0 / 9.0
	var back: Transform3D = b.cam.global_transform.affine_inverse()
	var eye: Vector3 = b.cam.global_position
	for who in b.folk:
		var node: Node3D = b.folk[who]
		if not node.visible:
			continue
		var skel := Folk._find_skel(node)
		var lowest := 9.0
		var hips := Vector3.ZERO
		var seen := false
		var steepest := -90.0
		var lo := Vector2(9, 9)
		var hi := Vector2(-9, -9)
		for n in FIGURE:
			var i := skel.find_bone("J_Bip_" + n)
			if i < 0:
				continue
			var at: Vector3 = skel.global_transform * skel.get_bone_global_pose(i).origin
			lowest = minf(lowest, at.y)
			if n == "C_Hips":
				hips = at
			var p: Vector3 = back * at
			if p.z > -0.05:
				continue
			var v := Vector2(p.x / -p.z / wide, p.y / -p.z / tall)
			if absf(v.x) < 1.0 and absf(v.y) < 1.0:
				seen = true
				if "Leg" in n or "Hips" in n or "Foot" in n or "Toe" in n:
					steepest = maxf(steepest, rad_to_deg(atan2(at.y - eye.y, Vector2(at.x - eye.x, at.z - eye.z).length())))
			v = v.clamp(-Vector2.ONE, Vector2.ONE)
			lo = lo.min(v)
			hi = hi.max(v)
		var r: Dictionary = framed.get_or_add("%s %s" % [_framed_part, who], {"aloft": 0.0, "below": 0.0, "steepest": -90.0, "fill": 0.0, "still": 0.0})
		var slow: bool = dt > 0.0 and _hips_was.has(who) and hips.distance_to(_hips_was[who]) / dt < STILL
		_hips_was[who] = hips
		if b._floor(Vector2(hips.x, hips.z)) < b.water.WATER_Y and lowest > b.water.WATER_Y + 0.08:
			r.aloft += dt
		r.steepest = maxf(r.steepest, steepest)
		if steepest > STEEP:
			r.below += dt
		if seen:
			var share := maxf(0.0, hi.x - lo.x) * maxf(0.0, hi.y - lo.y) / 4.0
			r.fill = maxf(r.fill, share)
			if slow:
				r.still = maxf(r.still, share)

const ALOFT_OK := 1.5
func framing_checks() -> void:
	var bad_aloft := []
	var bad_below := []
	var bad_fill := []
	var bad_near := []
	var parts := {}
	for key in framed:
		var r: Dictionary = framed[key]
		parts[key.get_slice(" ", 0)] = true
		print("FRAMING %s: aloft %.1f s, from below %.1f s (steepest %.0f degrees), most of the picture %.0f%%, %.0f%% while she is still" % [key, r.aloft, r.below, r.steepest, r.fill * 100.0, r.still * 100.0])
		if r.aloft > ALOFT_OK:      # a moment of climbing out by the piers, kneeling a hand's breadth in from the tub's edge, is not hanging
			bad_aloft.append("%s %.1f s" % [key, r.aloft])
		if r.below > 0.0:
			bad_below.append("%s %.1f s" % [key, r.below])
		if r.fill > MOST:
			bad_fill.append("%s %.0f%%" % [key, r.fill * 100.0])
		if key in ["step2 elenwe", "step3 elenwe"] and r.still > NEAR:
			bad_near.append("%s %.0f%%" % [key, r.still * 100.0])
	var every := ["sit", "step0", "step1", "step2", "step3"].all(func(p): return parts.has(p))      # no pass for a part never watched
	ok("all through the wash neither attendant hangs in the air over the bath (row 69)", every and bad_aloft.is_empty(), bad_aloft)
	ok("neither is ever looked up at from underneath", every and bad_below.is_empty(), bad_below)
	ok("neither ever fills your picture", every and bad_fill.is_empty(), bad_fill)
	ok("stood or sat at her place at the towel and the tea Elenwë takes up no more than %d%% of your picture" % roundi(NEAR * 100.0), framed.has("step2 elenwe") and framed.has("step3 elenwe") and bad_near.is_empty(), bad_near)

# Every step of a wash and a goodbye, then one left early in the rinse, watched only for the above:
#   grid_run.py --path <here> --scene res://scenes/bath.tscn --headless -- --bathtest --framing [--second=maren]
func framing_alone() -> void:
	for round_ in 2:
		view(Vector2(1.6, 3.3), Vector2(3.2, 1.6))
		b.wash.enter()
		var steps: int = b.wash.data.steps.size() if b.wash is BathTake else BathWash.PRESSES.size()
		for i in (steps if round_ == 0 else 2):
			while b.wash.busy:
				await wait(0.1)
			b.wash.press()
		if round_ == 0:
			while b.wash.busy:
				await wait(0.1)
		else:
			await wait(9.0)      # into the rinse
			b.wash.busy = false
		b.wash.leave()
		await wait(14.0)
	framing_checks()

func play(name_: String) -> void:
	peak = -200.0
	var n := 0
	var before: Dictionary = {}
	for who in b.folk:
		before[who] = b.folk[who].global_position
	var travelled := 0.0
	var clock := 0.0
	while b.wash.busy:
		await wait(0.5)
		clock += 0.5
		for who in b.folk:
			travelled += before[who].distance_to(b.folk[who].global_position)
			before[who] = b.folk[who].global_position
		if int(clock * 2) % 4 == 0:
			await shot("%s_%02d" % [name_, n])
			n += 1
		if clock > 60.0:
			break
	ok(name_ + " finishes", not b.wash.busy, "%.1f s, they moved %.1f m" % [clock, travelled])
	ok(name_ + " is heard", peak > -50.0, "loudest %.1f dB" % peak)
	ok(name_ + " stays under full scale", peak < 0.0, "loudest %.1f dB" % peak)

# every line the bath can say, from its data files
func spoken(v, out: Array) -> void:
	if v is String:
		if v.contains("["):
			out.append(v)
	elif v is Array:
		for x in v:
			spoken(x, out)
	elif v is Dictionary:
		for x in v.values():
			spoken(x, out)

# Wynn the ghost on her own: godot --path . res://scenes/bath.tscn -- --bathtest --ghost
func ghost_view(name_: String, away: float, turn: float, height := 0.55, aim := 0.35, bubbles := false) -> void:
	var node: Node3D = b.folk["second"]
	var skel := Folk._find_skel(node)
	var hips: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Hips")).origin
	var ahead := (-node.global_basis.z).rotated(Vector3.UP, turn)
	var r: Dictionary = b.data.bounds
	var at := hips + Vector3(ahead.x, 0, ahead.z).normalized() * away + Vector3(0, height, 0)
	at.x = clampf(at.x, r.x0 + 0.08, r.x1 - 0.08)
	at.z = clampf(at.z, r.z0 + 0.08, r.z1 - 0.08)
	var cam := Camera3D.new()
	cam.fov = 50
	b.add_child(cam)
	cam.global_position = at
	cam.look_at(hips + Vector3(0, aim, 0))
	cam.current = true
	b.water.wynn_bubbles.visible = bubbles
	await wait(0.2)
	await shot("ghost_" + name_)
	b.water.wynn_bubbles.visible = true
	cam.queue_free()
	b.cam.current = true

func frame_ms() -> float:
	await wait(0.5)
	var from := Time.get_ticks_usec()
	for i in 120:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - from) / 120000.0

# seated and kneeling: the skirt lies over her lap, her shorts read as cloth, the mist starts at the knee
func ghost_seated(g, skel: Skeleton3D) -> void:
	b.actors.anim.spots.second["kneeling"] = {"x": 1.9, "y": 0.06, "z": 5.5, "yaw": PI / 2, "pose": "kneel"}
	for spot in ["rim", "pouf", "feet", "kneeling"]:
		b.actors.go("second", spot, spot == "kneeling")
		for k in 40:      # until she has got there
			await wait(0.5)
			if b.actors.folk_ids["second"].move.is_empty():
				break
		await wait(4.0)
		ok(spot + ": her body sits where the pose puts it", g.float_k < 0.01 and absf(g.drop) < 0.01 and g.lean.length() < 0.03, [g.float_k, g.drop, g.lean])
		var over := []
		for side in ["L", "R"]:
			var hip: Vector3 = skel.get_bone_global_pose(skel.find_bone("J_Bip_%s_UpperLeg" % side)).origin
			var along: Vector3 = skel.get_bone_global_pose(skel.find_bone("J_Bip_%s_LowerLeg" % side)).origin - hip
			for n in ["2", "2_end"]:
				var at: Vector3 = skel.get_bone_global_pose(skel.find_bone("J_Sec_%s_SkirtFront%s" % [side, n])).origin - hip
				var off: Vector3 = at - along * (at.dot(along) / along.length_squared())
				over.append([snappedf(off.length(), 0.001), off.y > 0.0 or along.normalized().y < -0.5])
		var want_fold: bool = spot in ["feet", "kneeling"]
		ok(spot + ": knees thin into mist only with her shins folded back (FWI-166)", (g.fold > 0.8) == want_fold and (g.fold < 0.2) != want_fold, snappedf(g.fold, 0.01))
		ok(spot + ": the front of her skirt lies over her thighs", g.lap_k > 0.9 and over.all(func(o): return o[0] > 0.085 and o[0] < 0.19 and o[1]), [g.lap_k, over])
		for v in [["front", 0.15], ["quarter", 0.85], ["side", 1.55]]:
			await ghost_view("%s_%s" % [spot, v[0]], 1.25, v[1], 0.45, -0.02)
		await ghost_view(spot + "_back", 1.5, 2.7, 0.5, 0.0)

# her voice: a chime on her words, laughs and hums, her light peaking on the same beats, and silence when she stops
func listen(g, secs: float) -> Array:
	var seen := []
	var until: float = g._t + secs
	while g._t < until:
		await get_tree().process_frame
		seen.append([g._t, g.energy, g.chimes.filter(func(p): return p.playing).size(), g.speaking])
	return seen

func ghost_voice(g, skel: Skeleton3D) -> void:
	await wait(7.0)      # whatever was being said is over
	b.use._note("")
	await wait(1.0)
	var before: int = g.notes
	b.play.say("second", "chat", 0)
	var line: String = b.use.note.text.substr(5).strip_edges()
	var begun: float = g._t
	var seen: Array = await listen(g, 8.0)
	var heard: Array = g.rang.filter(func(r): return r.t >= begun)
	var long: float = clampf(line.length() / g.LETTERS, 0.6, 6.0)
	ok("voice: her line chimes", heard.size() >= 3 and g.notes - before == heard.size(), [heard.size(), line])
	var offs := []
	var rises := []
	for r in heard:
		var peak := [0.0, -1.0]
		var low := 9.0
		for s in seen:
			if s[0] >= r.t - 0.17 and s[0] <= r.t + 0.17 and s[1] > peak[1]:
				peak = [s[0], s[1]]
			if s[0] < r.t - 0.001 and s[0] >= r.t - 0.2:
				low = minf(low, s[1])
		offs.append(snappedf(peak[0] - r.t, 0.001))
		rises.append(snappedf(peak[1] - (low if low < 9.0 else 1.0), 0.01))
	var frame := 0.0
	for i in range(1, seen.size()):
		frame = maxf(frame, seen[i][0] - seen[i - 1][0])
	ok("voice: her light peaks on each note", not offs.is_empty() and offs.all(func(o): return absf(o) <= 0.02) and rises.all(func(r): return r > 0.15), {"off s": offs, "rise": rises, "longest frame": frame})
	var ends: float = begun + long
	ok("voice: nothing sounds after she stops", heard.all(func(r): return r.t <= ends + 0.2) and seen.filter(func(s): return s[0] > ends + 1.0).all(func(s): return s[2] == 0), [snappedf(long, 0.01), snappedf(heard[-1].t - begun if heard else -1.0, 0.01), b.use.note.text != ""])
	var near: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head")).origin
	var voices: Array = g.chimes + [g.hummer]
	ok("voice: it comes from her, on the effects bus", voices.all(func(p): return p is AudioStreamPlayer3D and p.bus == &"Effects" and p.global_position.distance_to(near) < 0.4))
	var loudest := -200.0
	for p: AudioStreamPlayer3D in voices:
		var data: PackedByteArray = p.stream.data
		var high := 0
		for i in range(0, data.size(), 2):
			high = maxi(high, absi(data.decode_s16(i)))
		loudest = maxf(loudest, p.max_db + linear_to_db(high / 32767.0))
	var words := linear_to_db(0.04)      # the peak of their speaking notes (voice.gd)
	var tune: float = preload("res://scripts/music.gd").LEVEL + linear_to_db(0.2 * 0.8 * 0.75 * 26000.0 / 32767.0)      # a melody note
	ok("voice: never louder than their lines or the music", loudest <= words and loudest <= tune, "chime %.1f dB, lines %.1f, music %.1f" % [loudest, words, tune])
	b.play.say("second", "chat", 1)
	await listen(g, 0.9)
	b.play.say("elenwe", "chat", 0)
	var cut: float = g._t
	seen = await listen(g, 1.5)
	ok("voice: she falls silent when someone else speaks", g.rang.filter(func(r): return r.t > cut + 0.05).is_empty() and seen[-1][2] == 0 and g.speaking == 0.0)
	await wait(7.0)
	b.use._note("")
	var from: float = g._t
	g.laugh()
	await listen(g, 2.0)
	g.hum()
	seen = await listen(g, 2.6)
	var kinds: Array = g.rang.filter(func(r): return r.t >= from).map(func(r): return r.kind)
	var top := [0.0, -1.0]
	var hum_at: float = g.rang[-1].t
	for s in seen:
		if s[1] > top[1]:
			top = [s[0], s[1]]
	ok("voice: a laugh trills and a hum swells with her light", kinds.count("laugh") == 4 and kinds.count("hum") == 1 and absf(top[0] - hum_at - 1.0) < 0.25 and not g.hummer.playing, [kinds, snappedf(top[0] - hum_at, 0.01)])
	b.actors.go("second", "look", true) if b.actors.anim.spots.second.has("look") else null
	b.play.say("second", "chat", 2)
	var n: int = g.notes
	while g.notes < n + 2:
		await get_tree().process_frame
	await ghost_view("voice_beat", 1.2, 0.3, 0.6, 0.45)
	await wait(7.0)
	from = g._t
	b.wash.enter()
	while b.wash.busy:
		await wait(0.5)
	var wash_kinds: Array = g.rang.filter(func(r): return r.t >= from).map(func(r): return r.kind)
	ok("voice: in the recorded wash her giggle and her lines chime", wash_kinds.has("laugh") and wash_kinds.has("line"), wash_kinds)

# she knows when she is looked at, and the rim's candles feel her go by (FWI-165)
func ghost_notice(g) -> void:
	var was := get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	b.add_child(cam)
	var at: Vector3 = g._joint("J_Bip_C_UpperChest")
	cam.global_position = at + Vector3(0.4, 0.2, 2.2)
	cam.look_at(at + Vector3(3, 0, 0))
	cam.make_current()
	await wait(2.5)
	var not_seen: float = g.noticed
	cam.look_at(g._joint("J_Bip_C_UpperChest"))
	await wait(3.0)
	var seen: float = g.noticed
	var drawn: Vector3 = (g.motes.process_material as ParticleProcessMaterial).gravity
	ok("looked at, she brightens and her motes drift your way", not_seen < 0.1 and seen > 0.8 and drawn.dot(cam.global_position - at) > 0.0, [snappedf(not_seen, 0.01), snappedf(seen, 0.01)])
	cam.look_at(at + Vector3(3, 0, 0))
	await wait(4.0)
	ok("and settles when you look away", g.noticed < 0.15, snappedf(g.noticed, 0.01))
	ok("the rim's candles are hers to lean", g._flames.size() >= 10 and g._flames.all(func(f): return f.node.global_position.distance_to(f.node.get_parent().to_global(f.at)) < 0.02), g._flames.size())
	if was != null:
		was.make_current()
	cam.queue_free()

func ghost() -> void:
	var her: Node3D = b.folk["second"]
	var g = her.get_node_or_null("Ghost")
	ok("Wynn is a ghost", g != null)
	var skel := Folk._find_skel(her)
	var knee: float = skel.get_bone_global_rest(skel.find_bone("J_Bip_L_LowerLeg")).origin.y
	var clothes := []
	var solid := true
	var misted := []
	for m: MeshInstance3D in her.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if mat is ShaderMaterial:
				var top = mat.get_shader_parameter("mist_top")
				if top == null:      # everything but the legs below her knees: never writes alpha
					solid = solid and not "ALPHA" + " =" in mat.shader.code and not "blend_" in mat.shader.code
				else:
					misted.append(top)
					# a see-through surface may only be bare leg, all of it down by her knee or below
					var arrays := m.mesh.surface_get_arrays(i)
					var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var high := -10.0
					for n in arrays[Mesh.ARRAY_INDEX]:
						high = maxf(high, verts[n].y)
					solid = solid and "Body_00_SKIN" in mat.resource_name and high < knee + 0.08
			var base := m.mesh.surface_get_material(i)
			var name_ := base.resource_name if base != null else str(m.name)
			if ("CLOTH" in name_ and not "Bubble" in name_) or str(m.name) == "Shorts":
				clothes.append(name_)
				solid = solid and (mat is ShaderMaterial or (mat is BaseMaterial3D and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and mat.albedo_color.a > 0.99))
	# in the bath she wears her towel (folk.gd wear_towel): it is what has to be solid, and her dress is put away beneath it
	var towel: MeshInstance3D = her.find_child("Towel", true, false)
	if towel != null:
		var whole := towel.is_visible_in_tree()
		for i in towel.mesh.get_surface_count():
			var worn := towel.get_active_material(i)
			whole = whole and not (worn is BaseMaterial3D and (worn.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or worn.albedo_color.a < 0.99))
			whole = whole and not (worn is ShaderMaterial and ("ALPHA" + " =" in worn.shader.code or "blend_" in worn.shader.code))
		ok("her towel is on and solid, nothing of her is see-through", whole)
	else:
		ok("her dress and shorts are solid, nothing of her is see-through", clothes.size() >= 2 and solid, clothes)
	ok("the bow at her waist is drawn pale, not as dark slits (FWI-151)", g.ribbon >= 20, g.ribbon)
	var cloud: Variant = (b.water.wynn_bubbles.draw_pass_1 as SphereMesh).material.get_shader_parameter("her")
	ok("her bubble cloud thins out in front of her, so she is seen (FWI-151)", cloud is Vector4 and cloud.w > 0.15 and Vector2(cloud.x - her.global_position.x, cloud.z - her.global_position.z).length() < 0.05, cloud)
	ok("the mist starts only below her knees", not misted.is_empty() and misted.all(func(t): return t < knee), [misted, knee])
	if Slot.has(self, "--voice"):
		await ghost_voice(g, skel)
		print("BATH CHECK DONE, failures: ", bad)
		Slot.finish(self, bad)
		return
	if Slot.has(self, "--seated"):
		await ghost_seated(g, skel)
		print("BATH CHECK DONE, failures: ", bad)
		Slot.finish(self, bad)
		return
	var dressed := false
	for m: MeshInstance3D in her.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if mat is ShaderMaterial and "Body_00_SKIN" in mat.resource_name:
				var d = mat.get_shader_parameter("dressed")
				dressed = d != null and d.y > 1.2 and d.x > 0.4 and m.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_CUSTOM0 != 0
	if towel == null:
		ok("under her dress her skin is drawn as cloth, so none can show through", dressed)
	# out on the open floor, where nothing stands between her and the camera
	b.actors.anim.spots.second["look"] = {"x": 1.9, "y": 0.0, "z": 5.5, "yaw": PI / 2, "pose": "stand"}
	b.actors.go("second", "look", true)
	await wait(2.0)
	await ghost_notice(g)
	for v in [["front", 2.0, 0.0], ["quarter", 2.2, 0.8], ["side", 2.0, 1.57], ["back", 2.0, 3.14]]:
		await ghost_view("idle_" + v[0], v[1], v[2])
	await ghost_view("idle_bubbles", 2.0, 0.4, 0.55, 0.35, true)
	await ghost_view("idle_face", 0.8, 0.25, 0.65, 0.62)
	await ghost_view("idle_legs", 1.35, 0.9, -0.05, -0.38)
	await ghost_view("idle_low", 1.0, -0.4, -0.5, 0.05)
	var low := 9.0
	for n in ["J_Bip_L_Foot", "J_Bip_R_Foot", "J_Bip_L_ToeBase", "J_Bip_R_ToeBase"]:
		var i := skel.find_bone(n)
		if i >= 0:
			low = minf(low, (skel.global_transform * skel.get_bone_global_pose(i).origin).y)
	ok("she floats, her toes clear of the floor", g.float_k > 0.95 and low > 0.1, [g.float_k, low])
	var cost := {"all": [], "drawn only": [], "neither": []}
	for round_ in 3:      # turn and turn about: other windows share the machine
		for how in cost:
			g.visible = how != "neither"
			g.process_mode = Node.PROCESS_MODE_INHERIT if how == "all" else Node.PROCESS_MODE_DISABLED
			cost[how].append(await frame_ms())
	g.visible = true
	g.process_mode = Node.PROCESS_MODE_INHERIT
	for how in cost:
		cost[how].sort()
		print("FRAME ms, her motion and effects %s: %.2f" % [how, cost[how][1]])
	var each: float = g.spent / 1000.0 / maxi(1, g.frames)
	ok("her own work is under 2 ms a frame", each < 2.0, "%.2f ms" % each)
	b.actors.go("second", "towel")
	var leaned := 0.0
	var trailed := 0.0
	for k in 16:
		await wait(0.15)
		leaned = maxf(leaned, absf(g.lean.x))
		for c in g.chains:
			if c.kind == "hair":
				trailed = maxf(trailed, c.swing.length())
		if k == 4:
			await ghost_view("glide_side", 2.3, 1.5)
		if k == 8:
			await ghost_view("glide_quarter", 2.3, 0.7)
	ok("she leans into her glide and her hair trails", leaned > 0.05 and trailed > 0.12, [leaned, trailed])
	await wait(4.0)
	ok("she settles when she stops", absf(g.lean.x) < 0.04 and g.velocity.length() < 0.05, [g.lean, g.velocity])
	b.actors.talk("second")
	var bright := 0.0
	for k in 12:
		await wait(0.15)
		bright = maxf(bright, g.energy)
		if k == 6:
			await ghost_view("talk", 1.3, 0.2, 0.6, 0.45)
	ok("her light answers her voice", bright > 1.2, bright)
	await ghost_seated(g, skel)
	b.actors.go("second", "idle")
	await wait(6.0)
	b.wash.enter()
	await wait(2.0)
	await ghost_view("wash_sit", 2.0, 0.6, 0.6, 0.2)
	while b.wash.busy:
		await wait(0.5)
	b.wash.press()
	for k in 3:
		await wait(2.0)
		await ghost_view("wash_%d" % k, 1.7, 0.5 - k * 0.6, 0.6, 0.2)
	var sane := true
	for i in skel.get_bone_count():
		sane = sane and skel.get_bone_global_pose(i).is_finite()
	ok("her bones stay sound", sane)
	print("BATH CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)

# what one view costs: time, draws and triangles for the picture itself and for the shadows
func _cost(what: String) -> void:
	for i in 20:
		await get_tree().process_frame
	var v := get_viewport()
	var from := Time.get_ticks_usec()
	for i in 100:
		await get_tree().process_frame
	var ms := (Time.get_ticks_usec() - from) / 100000.0
	var of := func(t: int, i: int) -> int: return v.get_render_info(t, i)
	print("cost %s: %.1f ms; picture %d draws %d k triangles; shadows %d draws %d k triangles" % [what, ms,
		of.call(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), of.call(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
		of.call(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), of.call(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])

# every shadowed light, its shadow put out alone: what each one costs
func _cost_of_lights(root: Node) -> void:
	for l in root.find_children("*", "Light3D", true, false):
		if l.shadow_enabled and l.is_visible_in_tree():
			l.shadow_enabled = false
			await _cost("without the shadow of %s at %s, reach %.1f" % [l.name, l.global_position, l.get_param(Light3D.PARAM_RANGE)])
			l.shadow_enabled = true

var was_ssr := false
var was_fog := false
func speed() -> void:
	await wait(6.0)      # the edges are rounded a few a frame: let them finish
	var spots := {"tub": [Vector2(1.0, 6.3), Vector2(3.4, 2.5)], "basins": [Vector2(2.6, 4.9), Vector2(0.2, 3.5)], "settee": [Vector2(1.6, 2.0), Vector2(3.2, 6.6)], "window": [Vector2(1.6, 3.6), Vector2(3.2, 0.5)]}
	for s in spots:
		view(spots[s][0], spots[s][1])
		await _cost(s)
	if Slot.has(self, "--lights"):
		await _cost_of_lights(b)
	if Slot.has(self, "--parts"):      # the dearest view again, one thing put away at a time
		view(spots.tub[0], spots.tub[1])
		await _cost("tub once more")
		var env: Environment = b.find_children("*", "WorldEnvironment", true, false)[0].environment
		var put := [["the second attendant", func(on): b.folk["second"].visible = on], ["Elenwe", func(on): b.folk["elenwe"].visible = on], ["the water's own pieces", func(on): b.water.visible = on],
			["the water's surface", func(on): for m in b.room_node.find_children("*", "MeshInstance3D", true, false):
				if m.mesh != null and m.get_surface_override_material_count() > 0 and m.get_active_material(0) is ShaderMaterial: m.visible = on],
			["ssao", func(on): env.ssao_enabled = on], ["glow", func(on): env.glow_enabled = on], ["ssr", func(on): env.ssr_enabled = on and was_ssr], ["fog", func(on): env.volumetric_fog_enabled = on and was_fog],
			["the mirror's picture", func(on): b.mirror.set_process(on)], ["every particle", func(on): for p in b.find_children("*", "GPUParticles3D", true, false) + b.find_children("*", "CPUParticles3D", true, false): p.visible = on],
			["every multimesh", func(on): for p in b.find_children("*", "MultiMeshInstance3D", true, false): p.visible = on]]
		was_ssr = env.ssr_enabled
		was_fog = env.volumetric_fog_enabled
		for x in put:
			x[1].call(false)
			await _cost("tub without " + x[0])
			x[1].call(true)
	print("BATH CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)

# the wash with Maren: every step is offered, played and left again, and both of them are dressed
func plain_wash() -> void:
	for who in b.folk:
		var suit: Node = b.folk[who].find_child("Swimsuit", true, false)
		# Maren keeps her own dress in this port: whatever she wears is cloth, and solid
		var clothes := []
		var solid := true
		for m: MeshInstance3D in b.folk[who].find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var base := m.mesh.surface_get_material(i)
				var mat := m.get_active_material(i)
				if base == null or not ("CLOTH" in base.resource_name or "Tops" in base.resource_name):
					continue
				clothes.append(base.resource_name)
				solid = solid and m.visible and (mat is ShaderMaterial and not "ALPHA =" in mat.shader.code or mat is BaseMaterial3D and mat.transparency in [BaseMaterial3D.TRANSPARENCY_DISABLED, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR] and mat.albedo_color.a > 0.99)
		ok(who + " wears solid clothing", suit != null or (not clothes.is_empty() and solid), ["swimsuit" if suit != null else "her own clothes", clothes, solid])
	ok("your own body wears a solid linen wrap", b.body.root.find_child("Wrap", true, false) != null)
	await clothing("maren")
	view(Vector2(1.6, 3.3), Vector2(3.2, 1.6))
	b.wash.enter()
	await play("sit")
	for i in BathWash.PRESSES.size():
		var p = b.wash._prompt()
		ok("step %d is offered" % (i + 1), p != null and p[0] == BathWash.PRESSES[i].label, p[0] if p != null else "")
		b.wash.press()
		await play("step%d" % i)
	b.wash.leave()
	await wait(8.0)
	ok("a finished wash is a finished wash", b.wash.washed)
	ok("you can walk again", not b.use.locked and not b.wash.on)
	ok("no stage cue was printed", cued.is_empty(), cued)
	hair_checks()
	rail_checks()
	framing_checks()

# FWI-177: what is said in two washes running, how an early and a finished one end, and the way out of the tub (FWI-160).
# grid_run.py --headless --scene res://scenes/bath.tscn -- --bathtest --lines
func wash_words() -> void:
	var w = b.wash
	var wrong := []      # FWI-79 (in FWI-255): the table itself, for all three of them, whoever is second today
	for who in ["elenwe", "wynn", "maren"]:
		for place in ["basin", "sit", "warm", "hair", "arms", "back", "feet", "rinse", "towel", "mirror", "tea", "finish", "early", "chat"] + (["warmWashed", "armsSolo"] if who == "elenwe" else []):
			if (w.lines.get(who, {}).get(place, []) as Array).is_empty():
				wrong.append([who, place, "missing"])
		for place in w.lines.get(who, {}):
			var seen := {}
			for l: String in w.lines[who][place]:
				if l.strip_edges() == "" or seen.has(l) or "{" in l or "}" in l or "%s" in l or "${" in l or "undefined" in l:
					wrong.append([who, place, l])
				seen[l] = true
	ok("every wash place has its lines for all three attendants, none empty, doubled or half-filled (FWI-79)", wrong.is_empty(), wrong)
	var said := []
	for round_ in 2:
		var now := []
		for name_ in ["sit", "step0", "step1", "step2", "step3"]:
			for e in w.data.takes[name_].events:
				if e[1] == "note":
					now.append(w._line(str(e[2][0]), name_))
		said.append(now)
	var only := {}      # a place with one line has no other to say the second time
	for who in ["elenwe", "wynn"]:
		for key in w.lines[who]:
			if w.lines[who][key].size() == 1:
				only["%s: %s" % ["Elenwë" if who == "elenwe" else "Wynn", w.lines[who][key][0]]] = true
	var same := 0
	for i in said[0].size():
		same += 1 if said[0][i] == said[1][i] and not only.has(said[0][i]) else 0
	ok("no line of the second wash is the first one's, where there is another to say", same == 0 and said[0].size() >= 14, [same, said[0].size(), only.size()])
	ok("the line Wynn would have said crossing the tub is not said", not said[0].any(func(l): return "Straight through" in l) and not said[1].any(func(l): return "Straight through" in l) and not w.lines.wynn.sit.any(func(l): return "Straight through" in l), w.lines.wynn.sit)
	var early: Array = w.lines.elenwe.early
	w.washed = false
	var one: String = w._line(w._first_note("finish", 0))
	ok("standing up early keeps the early words", early.any(func(l): return one.ends_with(l)), one)
	w.washed = true
	for n in 2:
		var who: String = ["elenwe", "wynn"][n]
		var end: String = w._line(w._first_note("finish", n))
		ok(who + " ends a finished wash on her finish lines", w.lines[who].finish.any(func(l): return end.ends_with(l)), end)
	w.washed = false
	w.enter()
	while w.busy:
		await wait(0.1)
	w.press()
	await wait(3.0)
	var was := Vector3(b.pos.x, b.eye, b.pos.y)
	var leap := 0.0
	var dip := 9.0
	w.busy = false
	w.leave()
	ok("leaving early says an early line", early.any(func(l): return b.use.note.text.ends_with(BathUse.clean(l))), b.use.note.text)
	while w.leaving:
		await get_tree().process_frame
		var now := Vector3(b.pos.x, b.eye, b.pos.y)
		leap = maxf(leap, now.distance_to(was) / maxf(get_process_delta_time(), 0.001))
		dip = minf(dip, now.y)
		was = now
	ok("you climb out on your feet, never across the room", leap < 3.0 and was.distance_to(Vector3(1.55, 1.62, 3.3)) < 0.05 and not b.use.locked, "fastest %.1f m/s, ended %s" % [leap, was])
	ok("your eyes stay above the water", dip > b.water.WATER_Y + 0.2, dip)
	await wait(6.0)
	w.enter()
	dip = 9.0
	while w.step < 2:
		while w.busy:
			await wait(0.1)
			if w.take_name == "step2":
				dip = minf(dip, b.eye)
		w.press()
	var apart := 9.0
	while w.busy:
		await get_tree().process_frame
		dip = minf(dip, b.eye)
		var gap: Vector3 = b.folk["elenwe"].global_position - b.folk["second"].global_position
		apart = minf(apart, Vector2(gap.x, gap.z).length())
	ok("at the towel step the two of them go round each other (FWI-158)", apart > 0.66, "nearest %.2f m" % apart)
	ok("climbing out for the towel your eyes stay above the water", dip > b.water.WATER_Y + 0.2, dip)
	w.press()
	while w.busy:
		await wait(0.1)
	w.leave()
	for key in ahead_of_you:
		var v: Array = ahead_of_you[key]
		print("your view, %s: nearest the middle of it %.0f degrees at %.2f m; nearest at all %.2f m; filling it %.1f s" % [key, v[0], v[1], v[2], v[3]])
	ok("seated in the tub, Elenwë's body stays out of your picture (row 68)", seated_for > 20.0 and her_seen < 0.01, "in it %.1f s of %.1f s seated" % [her_seen, seated_for])
	ok("a finished wash is a finished wash", w.washed)
	await wait(1.0)
	ok("and it ends on her finish lines", w.lines.elenwe.finish.any(func(l): return b.use.note.text.ends_with(BathUse.clean(l))), b.use.note.text)
	while w.busy:
		await wait(0.1)
	ok("you can walk again after it", not b.use.locked and not w.on)

# What your own eyes see of the two of them through the wash (design bible row 68): your view at 16:9, a picture every
# couple of seconds of each part, with how much of it each of them takes up, and of its left and right fifths (their
# bubbles are not counted, and the room in front of them is not taken off a figure). Pictures go to shots/myview/.
#   grid_run.py --path <here> --scene res://scenes/bath.tscn -- --bathtest --myview [--second=maren]
const SEEN := Vector2i(960, 540)
var looks := []            # [viewport, camera]: your view, then one outline each for the two of them

func my_view() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots/myview")
	var whos: Array = b.folk.keys()
	for k in 1 + whos.size():
		var vp := SubViewport.new()
		vp.size = SEEN if k == 0 else SEEN / 4
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var cam := Camera3D.new()
		if k > 0:
			var bare := Environment.new()
			bare.background_mode = Environment.BG_COLOR
			bare.background_color = Color(1, 0, 1)
			cam.environment = bare
			cam.cull_mask = 1 << (11 + k)
		vp.add_child(cam)
		add_child(vp)
		cam.current = true
		looks.append([vp, cam])
	view(Vector2(1.6, 3.3), Vector2(3.2, 1.6))
	b.wash.enter()
	await _watch_part("sit", whos)
	var steps: int = b.wash.data.steps.size() if b.wash is BathTake else BathWash.PRESSES.size()
	for i in steps:
		b.wash.press()
		await _watch_part("step%d" % i, whos)

func _watch_part(part: String, whos: Array) -> void:
	var clock := 0.0
	var due := 0.0
	var last := false
	while not last:
		await get_tree().process_frame
		last = not b.wash.busy
		clock = b.wash.t if b.wash is BathTake else clock + get_process_delta_time()
		for k in looks.size():
			var cam: Camera3D = looks[k][1]
			cam.global_transform = b.cam.global_transform
			cam.fov = b.cam.fov
			cam.near = b.cam.near
		if clock < due and not last:
			continue
		due = clock + 1.5
		for k in whos.size():
			for m: MeshInstance3D in b.folk[whos[k]].find_children("*", "MeshInstance3D", true, false):      # their bubbles and mist are not them
				m.layers |= 1 << (12 + k)
		await RenderingServer.frame_post_draw
		var said := []
		for k in whos.size():
			var img: Image = looks[k + 1][0].get_texture().get_image()
			var all := 0
			var left := 0
			var right := 0
			var fifth := img.get_width() / 5
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.r > 0.9 and c.b > 0.9 and c.g < 0.1:
						continue
					all += 1
					left += int(x < fifth)
					right += int(x >= img.get_width() - fifth)
			var edge := 100.0 / (fifth * img.get_height())
			said.append("%s %.1f%% of the view, left fifth %.1f%%, right fifth %.1f%%" % [whos[k], 100.0 * all / (img.get_width() * img.get_height()), left * edge, right * edge])
		var name_ := "%s_%s_%04.1f" % [b.second_name, part, clock]
		looks[0][0].get_texture().get_image().save_png("res://shots/myview/%s.png" % name_)
		print("MYVIEW %s yaw %.3f pitch %.3f | %s" % [name_, b.yaw, b.pitch, " | ".join(said)])

func _ready() -> void:
	if Slot.has(self, "--bathcliptest"):
		add_child(Clip.new())      # the clip check runs on its own: nothing below
		set_process(false)
		return
	DirAccess.make_dir_absolute("res://shots")
	await wait(2.0)
	if Slot.has(self, "--ghost"):
		await ghost()
		return
	if Slot.has(self, "--bathspeed"):
		await speed()
		return
	if Slot.has(self, "--hair"):
		await hair_alone()
		print("BATH CHECK DONE, failures: ", bad)
		Slot.finish(self, bad)
		return
	if Slot.has(self, "--framing"):
		await framing_alone()
		print("BATH CHECK DONE, failures: ", bad)
		Slot.finish(self, bad)
		return
	if Slot.has(self, "--myview"):
		await my_view()
		print("BATH CHECK DONE, failures: ", bad)
		Slot.finish(self, bad)
		return
	if Slot.has(self, "--lines"):
		await wash_words()
		print("BATH CHECK DONE, failures: ", bad)
		Slot.finish(self, bad)
		return
	no_still_figures()
	var terry_ := 0
	for mi: MeshInstance3D in b.room_node.find_children("*", "MeshInstance3D", true, false):
		for s in mi.get_surface_override_material_count():
			var over := mi.get_surface_override_material(s)
			terry_ += int(over is ShaderMaterial and (over as ShaderMaterial).shader.resource_path.ends_with("terry.gdshader"))
	ok("the room's towels and throw have the terry look, from the imported model alone (FWI-271)", terry_ >= 6 and not "FileAccess" in FileAccess.get_file_as_string("res://scripts/bath_cloth.gd"), terry_)
	# Maren has no recording: with her the plain wash runs (FWI-244)
	ok("recorded wash is in use" if b.second_name == "wynn" else "Maren's plain wash is in use", b.wash is BathTake if b.second_name == "wynn" else (b.wash is BathWash and not b.wash is BathTake))
	if not b.wash is BathTake:
		await plain_wash()
		print("BATH CHECK DONE, failures: ", bad)
		Slot.finish(self, bad)
		return
	ok("Elenwe wears her swimsuit", b.folk["elenwe"].find_child("Swimsuit", true, false) != null)
	var jf: Node3D = b.juniper_fig
	var jsuit: Node = jf.find_child("Swimsuit", true, false) if jf != null else null
	var jdress := jf != null and jf.find_children("*", "MeshInstance3D", true, false).all(func(m): return m == jsuit or m.mesh == null or not m.mesh.get_surface_count() or not (m.mesh.surface_get_material(0) != null and ("Tops" in m.mesh.surface_get_material(0).resource_name or "Bottoms" in m.mesh.surface_get_material(0).resource_name)) or not m.visible or (m.get_surface_override_material(0) != null and m.get_surface_override_material(0).has_meta("gone")))
	ok("Juniper (20) is in the bath in her teal bikini, her own clothes hidden", jsuit != null and jdress, [jf != null, jsuit != null])
	ok("Juniper stands on the tub floor, not inside the stone of the rim", jf != null and absf(jf.position.y - b._floor(Vector2(jf.position.x, jf.position.z))) < 0.05 and b._floor(Vector2(jf.position.x, jf.position.z)) < -0.5, [jf.position if jf != null else null])
	ok("Wynn wears her terry towel set and a turban", b.folk["second"].find_child("Towel", true, false) != null and b.folk["second"].find_child("Turban", true, false) != null)
	var wraps := [b.wash.you, b.body.root].map(func(n): return n.find_child("Wrap", true, false))
	ok("your own body wears a solid linen wrap", wraps.all(func(w): return w != null and w.visible and not "ALPHA =" in w.material_override.shader.code and w.get_parent().find_children("*", "MeshInstance3D", true, false).all(func(m): return m == w or not m.visible)), wraps)
	var with_cues := []
	for f in ["bath_lines", "pipe"]:
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % f))
		spoken(d.lines if f == "pipe" else d, with_cues)
	for t in b.wash.data.takes.values():
		for e in t.events:
			if e[1] == "note":
				spoken(e[2][0], with_cues)
	var left := with_cues.filter(func(l): return "[" in BathUse.clean(l) or "]" in BathUse.clean(l))
	ok("cleaning takes every stage cue out", not with_cues.is_empty() and left.is_empty(), [with_cues.size(), left])
	view(Vector2(1.0, 6.3), Vector2(3.4, 2.5))
	await wait(0.5)
	await shot("room")
	await clothing("standing")
	view(Vector2(1.6, 3.3), Vector2(3.2, 1.6))
	b.wash.enter()
	await play("sit")
	await clothing("rim")
	await yourself("rim")
	var i := 0
	while b.wash.step < b.wash.data.steps.size() - 1:
		b.wash.press()
		await play("step%d" % i)
		await clothing("after%d" % i)
		if b.wash.you.is_visible_in_tree():
			await yourself("after%d" % i)
		i += 1
	b.wash.leave()
	await play("finish")
	await wait(1.0)
	b.use.sinks_on[0] = true
	b.use.sinks_on[1] = true
	view(Vector2(1.9, 3.5), Vector2(0.3, 3.2), -0.2)
	await wait(5.0)
	await shot("basin_steam")
	ok("you can walk again", not b.use.locked and not b.wash.on)
	ok("no stage cue was printed", cued.is_empty(), cued)
	await shot("after")
	hair_checks()
	rail_checks()
	await hair_left_early()
	framing_checks()      # every wash above, the ones left early among them
	print("FPS ", Engine.get_frames_per_second())
	print("BATH CHECK DONE, failures: ", bad)
	Slot.finish(self, bad)


class Clip:
	extends Node
	## Nothing may pass through anything in the Lantern Bath. Plays one activity and, several times a second, measures every
	## body, dress, head of hair, hand and prop against every other and against the room:
	##   grid_run.py --path <here> --scene res://scenes/bath.tscn -- --bathcliptest --clip=wash [--second=maren] [--out=<folder>]
	## Activities: idle walk wash basin mirror pipe seats.
	## How: each vertex is asked whether something solid lies between it and the bone it hangs from; if so it has come out on
	## the other side, and how far is the depth of the clip. Cloth and hair, which hang beside their bones, are asked edge by
	## edge instead. Every new or much deeper hit is photographed twice from close by, with the moment frozen.

	# how deep (metres) before it counts: a body, dress or prop, its own dress over her, hair
	const LIMIT := {"room": 0.02, "figure": 0.02, "cloth": 0.006, "prop": 0.02, "prop_room": 0.012, "hair": 0.03, "skirt": 0.03}
	const EVERY := 0.2            # seconds of the game between two measurements
	const NEAR := 0.065           # the farthest corner of the camera's near plane

	var b
	var out := "res://shots/clip"
	var what := "idle"
	var room: TriangleMesh
	var room_label := PackedInt32Array()
	var labels: Array[String] = []
	var figs := {}                # name -> {root, skel, parts}
	var hits := {}                # key -> {depth, n, at, when, first, photo, shots}
	var clock := 0.0
	var since := 0.0
	var stage := ""
	var busy := false
	var film := 0
	var film_t := 0.0
	var samples := 0
	var cam_only := false
	var _now := {}

	func arg(n: String, d: String) -> String:
		for a in Slot.args(self):
			if a.begins_with("--%s=" % n):
				return a.substr(n.length() + 3)
		return d

	func wait(s: float) -> void:
		var until := clock + s
		while clock < until:
			await get_tree().process_frame

	func _ready() -> void:
		b = get_parent().get_parent()
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = 100
		out = arg("out", out)
		what = arg("clip", what)
		seed(4)
		DirAccess.make_dir_recursive_absolute(out)
		await get_tree().create_timer(2.0).timeout
		_learn_room()
		for who in b.folk:
			_learn(who if who == "elenwe" else b.second_name, b.folk[who])
		if b.wash is BathTake and b.wash.you != null:
			_learn("you", b.wash.you)
		if b.body.ready_ok:
			_learn("body", b.body.root)
		RenderingServer.frame_pre_draw.connect(_sample)
		await call("_do_" + what)
		RenderingServer.frame_pre_draw.disconnect(_sample)
		var keys := hits.keys()
		keys.sort_custom(func(x, y): return hits[x].depth > hits[y].depth)
		for k in keys:
			var h: Dictionary = hits[k]
			print("FAIL clip %s  depth %.1f cm, %d samples, first %s, worst %s at %s photo %s" % [k, h.depth * 100.0, h.n, h.first, h.when, h.at, h.photo])
			Slot.result(self, "clip " + k, false)
		if keys.is_empty():
			print("PASS nothing clips: ", what)
		Slot.result(self, "nothing clips", keys.is_empty())
		print("CLIP CHECK DONE, %s: %d measurements, %d kinds of clip" % [what, samples, keys.size()])
		Slot.finish(self, keys.size())

	func _process(dt: float) -> void:
		if not get_tree().paused:
			clock += dt
			since += dt
			film_t += dt

	# ---------------------------------------------------------------- what there is
	func _learn_room() -> void:
		var faces := PackedVector3Array()
		for mi: MeshInstance3D in b.room_node.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s)
				if m is ShaderMaterial or (m is BaseMaterial3D and not m.transparency in [BaseMaterial3D.TRANSPARENCY_DISABLED, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR]):
					continue          # water, steam, glass and glows are not solid
				var f := _faces(mi.mesh.surface_get_arrays(s), mi.global_transform)
				var c: Vector3 = mi.global_transform * mi.get_aabb().get_center()
				labels.append("%s %s (%.2f %.2f %.2f)" % [mi.name, m.resource_name if m else "", c.x, c.y, c.z])
				for k in f.size() / 3:
					room_label.append(labels.size() - 1)
				faces.append_array(f)
		room = TriangleMesh.new()
		room.create_from_faces(faces)
		print("room: ", faces.size() / 3, " triangles, ", labels.size(), " pieces")

	func _faces(a: Array, xf: Transform3D) -> PackedVector3Array:
		var v: PackedVector3Array = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		if a[Mesh.ARRAY_INDEX] == null or a[Mesh.ARRAY_INDEX].is_empty():
			return v
		var r := PackedVector3Array()
		for i in a[Mesh.ARRAY_INDEX]:
			r.append(v[i])
		return r

	func _learn(name_: String, root: Node3D) -> void:
		var skel := Folk._find_skel(root)
		var f := {"root": root, "skel": skel, "parts": [], "arms": {}}
		for i in skel.get_bone_count():
			for w in ["UpperArm", "LowerArm", "Hand", "Thumb", "Index", "Middle", "Ring", "Little", "Shoulder"]:
				if w in skel.get_bone_name(i):
					f.arms[i] = w
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			if mi.name in ["Swimsuit", "Shorts"] or mi.skin == null or not mi.visible:
				continue
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s)
				var mn := m.resource_name if m else ""
				var active := mi.get_active_material(s)
				if (active is BaseMaterial3D and active.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and active.albedo_color.a < 0.05) or (active != null and active.has_meta("gone")):
					continue
				var kind := ""
				if "Body_00_SKIN" in mn or mi.name == "Wrap":
					kind = "skin"
				elif "HAIR" in mn:
					kind = "hair"
				elif "Tops" in mn:
					kind = "cloth"
				elif "Face_00_SKIN" in mn:
					kind = "face"
				else:
					continue
				var a := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var bs: PackedInt32Array = a[Mesh.ARRAY_BONES]
				var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				var per := bs.size() / v.size()
				var own := PackedInt32Array()
				own.resize(v.size())
				for i in v.size():
					var best := 0
					for k in per:
						if ws[i * per + k] > ws[i * per + best]:
							best = k
					var bind := bs[i * per + best]
					var bn := mi.skin.get_bind_name(bind)
					own[i] = skel.find_bone(bn) if bn != "" else mi.skin.get_bind_bone(bind)
				f.parts.append({"mi": mi, "s": s, "kind": kind, "own": own, "index": a[Mesh.ARRAY_INDEX]})
				print("part ", name_, " ", mi.name, " ", mn, " ", kind, " ", v.size(), " vertices")
		figs[name_] = f

	# every figure as it stands this instant
	func _snap() -> Dictionary:
		var r := {}
		for n in figs:
			var f: Dictionary = figs[n]
			if not is_instance_valid(f.root) or not f.root.is_visible_in_tree():
				continue
			var skel: Skeleton3D = f.skel
			var at := PackedVector3Array()
			for i in skel.get_bone_count():
				at.append(skel.global_transform * skel.get_bone_global_pose(i).origin)
			var baked := {}
			var faces := PackedVector3Array()
			var cloth := PackedVector3Array()
			var bare := PackedVector3Array()
			var trunk := PackedVector3Array()      # all of her but her arms, for her hands to be tried against
			var parts := []
			for p in f.parts:
				if not baked.has(p.mi):
					baked[p.mi] = p.mi.bake_mesh_from_current_skeleton_pose()
				var v: PackedVector3Array = p.mi.global_transform * (baked[p.mi].surface_get_arrays(p.s)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
				var fs := PackedVector3Array()
				for i in p.index:
					fs.append(v[i])
				if p.kind == "skin":
					for t in range(0, p.index.size(), 3):
						if not (f.arms.has(p.own[p.index[t]]) or f.arms.has(p.own[p.index[t + 1]]) or f.arms.has(p.own[p.index[t + 2]])):
							for c in 3:
								trunk.append(fs[t + c])
				elif p.kind == "face":
					trunk.append_array(fs)
				parts.append({"kind": p.kind, "v": v, "own": p.own, "index": p.index})
				if p.kind != "hair":
					faces.append_array(fs)
				if p.kind == "cloth":
					cloth.append_array(fs)
				if p.kind in ["skin", "face"]:
					bare.append_array(fs)
			var d := {"at": at, "parts": parts, "skel": skel, "tri": TriangleMesh.new(), "cloth": null, "bare": TriangleMesh.new()}
			d.tri.create_from_faces(faces)
			d.bare.create_from_faces(bare)
			d.arms = f.arms
			d.trunk = TriangleMesh.new()
			d.trunk.create_from_faces(trunk)
			if cloth.size():
				d.cloth = TriangleMesh.new()
				d.cloth.create_from_faces(cloth)
			var box := AABB(at[0], Vector3.ZERO)
			for q in at:
				box = box.expand(q)
			d.box = box.grow(0.15)
			r[n] = d
		return r

	func _props() -> Array:
		var list := []
		if b.wash is BathTake:
			for i in b.wash.props.size():
				if b.wash.props[i] != null:
					list.append([b.wash.data.props[i], b.wash.cloth_mesh.get(i, b.wash.props[i])])
			for i in b.wash.cloth.size():
				list.append(["linen%d" % i, b.wash.cloth[i]])
		elif b.wash.get("towel") != null:
			list.append(["towel", b.wash.towel])
		for k in ["grinder", "pipe", "matchbox", "match_stick"]:
			list.append([k, b.pipe_ritual.get(k)])
		var r := []
		for e in list:
			if e[1] == null or not e[1].is_visible_in_tree():
				continue
			var faces := PackedVector3Array()
			var ms: Array = e[1].find_children("*", "MeshInstance3D", true, false)
			if e[1] is MeshInstance3D:
				ms.append(e[1])
			for mi: MeshInstance3D in ms:
				if mi.is_visible_in_tree() and mi.mesh != null and not (mi.material_override is ShaderMaterial):
					for s in mi.mesh.get_surface_count():
						faces.append_array(_faces(mi.mesh.surface_get_arrays(s), mi.global_transform))
			if faces.is_empty():
				continue
			var t := TriangleMesh.new()
			t.create_from_faces(faces)
			var box := AABB(faces[0], Vector3.ZERO)
			for q in faces:
				box = box.expand(q)
			r.append({"name": e[0], "tri": t, "faces": faces, "box": box})
		return r

	# ---------------------------------------------------------------- measuring
	func _hit(key: String, depth: float, at: Vector3, n: Vector3) -> void:
		if not _now.has(key) or depth > _now[key][0]:
			_now[key] = [depth, at, n]

	# from a bone out to the surface: anything in the way means the surface has come out behind it
	func _ray(tri: TriangleMesh, from: Vector3, to: Vector3) -> Array:
		var h := tri.intersect_segment(from, to)
		if h.is_empty():
			return []
		return [absf((to - h.position).dot(h.normal)), h.position, h.normal, h.get("face_index", -1)]

	func _core(d: Dictionary, bone: int, v: Vector3) -> Vector3:
		var skel: Skeleton3D = d.skel
		var i := bone
		var n := skel.get_bone_name(i)
		while (n.begins_with("J_Sec") or n.begins_with("J_Adj") or n.begins_with("J_Opt")) and skel.get_bone_parent(i) >= 0:
			i = skel.get_bone_parent(i)
			n = skel.get_bone_name(i)
		var best: Vector3 = d.at[i]
		for c in skel.get_bone_children(i):
			if skel.get_bone_name(c).begins_with("J_Bip"):
				var q := Geometry3D.get_closest_point_to_segment(v, d.at[i], d.at[c])
				if q.distance_squared_to(v) < best.distance_squared_to(v):
					best = q
		return best

	func _short(n: String) -> String:
		return n.trim_prefix("J_Bip_").trim_prefix("J_Sec_")

	func _past(h: Dictionary, a: Vector3, e: Vector3) -> float:
		return maxf(absf((a - h.position).dot(h.normal)), absf((e - h.position).dot(h.normal)))

	func _sample() -> void:
		if busy or get_tree().paused:
			return
		if film_t > 0.5:
			film_t = 0.0
			_film.call_deferred()
		if since < EVERY:
			return
		since = 0.0
		samples += 1
		_now = {}
		var snap := _snap()
		_camera(snap)
		if not cam_only:
			_bodies(snap, _props())
		var shoot := []
		for k in _now:
			var h: Array = _now[k]
			if not hits.has(k):
				hits[k] = {"depth": 0.0, "n": 0, "at": h[1], "when": "", "first": "%s %.1f" % [stage, clock], "photo": "", "shots": 0}
			var e: Dictionary = hits[k]
			e.n += 1
			if h[0] > e.depth:
				e.when = "%s %.1f" % [stage, clock]
				e.at = h[1]
				if h[0] > e.depth * 1.5 and e.shots < 2:
					e.shots += 1
					shoot.append([k, h[1], h[2]])
				e.depth = h[0]
		if shoot.size():
			_photograph.call_deferred(shoot)

	func _bodies(snap: Dictionary, props: Array) -> void:
		for n in snap:
			var d: Dictionary = snap[n]
			var skel: Skeleton3D = d.skel
			for p in d.parts:
				if p.kind in ["skin", "face"]:
					_skin(n, d, p, snap, props)
				else:
					_soft(n, d, p, snap)
			# whole limbs: the bone itself
			for i in skel.get_bone_count():
				var par := skel.get_bone_parent(i)
				if par < 0 or not skel.get_bone_name(i).begins_with("J_Bip") or not skel.get_bone_name(par).begins_with("J_Bip"):
					continue
				var h := room.intersect_segment(d.at[par], d.at[i])
				if not h.is_empty():
					_hit("%s BONE %s > room %s" % [n, _short(skel.get_bone_name(i)), labels[room_label[h.face_index]]], 0.05, h.position, h.normal)
				for o in snap:
					if o != n:
						h = snap[o].tri.intersect_segment(d.at[par], d.at[i])
						if not h.is_empty():
							_hit("%s BONE %s > %s" % [n, _short(skel.get_bone_name(i)), o], 0.05, h.position, h.normal)
		for q in props:
			var f: PackedVector3Array = q.faces
			var step := maxi(1, f.size() / 3 / 1500)
			var mid: Vector3 = q.box.get_center()
			for t in range(0, f.size() / 3, step):
				var h := room.intersect_segment(mid, f[t * 3])
				if not h.is_empty():
					var deep := absf((f[t * 3] - h.position).dot(h.normal))
					if deep > LIMIT.prop_room:
						_hit("prop:%s > room %s" % [q.name, labels[room_label[h.face_index]]], deep, h.position, h.normal)
			for o in props:
				if o.name == q.name or not o.box.intersects(q.box) or q.name.begins_with("linen") or o.name.begins_with("linen"):
					continue
				for t in range(0, f.size() / 3, step):
					var h: Dictionary = o.tri.intersect_segment(mid, f[t * 3])
					if not h.is_empty():
						var deep := absf((f[t * 3] - h.position).dot(h.normal))
						if deep > LIMIT.prop_room and deep < 0.2:
							_hit("prop:%s > prop:%s" % [q.name, o.name], deep, h.position, h.normal)

	func _skin(n: String, d: Dictionary, p: Dictionary, snap: Dictionary, props: Array) -> void:
		var v: PackedVector3Array = p.v
		var step := maxi(1, v.size() / 2600)
		for i in range(samples % step, v.size(), step):
			var bone: int = p.own[i]
			var at := v[i]
			var core := _core(d, bone, at)
			var tag: String = _short(d.skel.get_bone_name(bone))
			var h := _ray(room, core, at)
			if h.size() and h[0] > LIMIT.room:
				_hit("%s %s > room %s" % [n, tag, labels[room_label[h[3]]]], h[0], h[1], h[2])
			for o in snap:
				if o != n and snap[o].box.has_point(at):
					h = _ray(snap[o].tri, core, at)
					if h.size() and h[0] > LIMIT.figure:
						_hit("%s %s > %s" % [n, tag, o], h[0], h[1], h[2])
			if d.cloth != null and p.kind == "skin":
				h = _ray(d.cloth, core, at)
				if h.size() and h[0] > LIMIT.cloth:
					_hit("CLOTH %s %s through own dress" % [n, tag], h[0], h[1], h[2])
			if p.kind == "skin" and d.arms.has(bone) and not d.arms[bone] in ["UpperArm", "Shoulder"]:
				h = _ray(d.trunk, core, at)
				if h.size() and h[0] > 0.015:
					_hit("SELF %s %s in own %s" % [n, tag, _nearest(d, h[1])], h[0], h[1], h[2])
			for q in props:
				if q.box.grow(0.01).has_point(at) and not (q.name.begins_with("linen") and n == "you"):
					h = _ray(q.tri, core, at)
					if h.size() and h[0] > LIMIT.prop:
						_hit("prop:%s in %s %s" % [q.name, n, tag], h[0], h[1], h[2])

	# cloth and hair: edges against the room, the other figures, and (hair) her own body
	func _soft(n: String, d: Dictionary, p: Dictionary, snap: Dictionary) -> void:
		var skel: Skeleton3D = d.skel
		var v: PackedVector3Array = p.v
		var idx: PackedInt32Array = p.index
		var tris := idx.size() / 3
		var step := maxi(1, tris / 2200)
		for t in range(samples % step, tris, step):
			var a: Vector3 = v[idx[t * 3]]
			var e: Vector3 = v[idx[t * 3 + 1]]
			var bone: int = p.own[idx[t * 3]]
			var tag: String = p.kind + " " + _short(skel.get_bone_name(bone))
			var h := room.intersect_segment(a, e)
			if not h.is_empty():
				var deep := _past(h, a, e)
				# and how far the whole strand goes in, from where it hangs to its tip
				var tip: Vector3 = a
				for c in skel.get_bone_children(bone):
					tip = d.at[c]
				var h2 := room.intersect_segment(d.at[bone], tip)
				if not h2.is_empty():
					deep = maxf(deep, absf((tip - h2.position).dot(h2.normal)))
				if deep > LIMIT["hair" if p.kind == "hair" else "skirt"]:
					_hit("%s %s > room %s" % [n, tag, labels[room_label[h.face_index]]], deep, h.position, h.normal)
			for o in snap:
				if o == n or not snap[o].box.has_point(a):
					continue
				h = snap[o].tri.intersect_segment(a, e)
				if not h.is_empty() and _past(h, a, e) > 0.006:
					_hit("%s %s > %s" % [n, tag, o], _past(h, a, e), h.position, h.normal)
			if p.kind == "hair":
				h = d.bare.intersect_segment(a, e)
				if not h.is_empty() and _past(h, a, e) > LIMIT.hair:
					var on := _nearest(d, h.position)
					if not on in ["C_Head", "C_Neck"]:      # it grows from there
						_hit("%s hair > own %s" % [n, on], _past(h, a, e), h.position, h.normal)

	func _nearest(d: Dictionary, p: Vector3) -> String:
		var skel: Skeleton3D = d.skel
		var best := ""
		var far := 1e9
		for i in skel.get_bone_count():
			var n := skel.get_bone_name(i)
			if n.begins_with("J_Bip") and d.at[i].distance_squared_to(p) < far:
				far = d.at[i].distance_squared_to(p)
				best = _short(n)
		return best

	# your eye: nothing solid inside the near plane
	func _camera(snap: Dictionary) -> void:
		var c: Vector3 = b.cam.global_position
		for i in 26:
			var y := 1.0 - 2.0 * (i + 0.5) / 26.0
			var r := sqrt(1.0 - y * y)
			var dir := Vector3(cos(i * 2.4) * r, y, sin(i * 2.4) * r)
			var h := room.intersect_segment(c, c + dir * NEAR)
			if not h.is_empty():
				_hit("CAMERA near plane in room %s" % labels[room_label[h.face_index]], NEAR - c.distance_to(h.position) + 0.03, h.position, dir)
			for o in snap:
				h = snap[o].tri.intersect_segment(c, c + dir * NEAR)
				if not h.is_empty():
					_hit("CAMERA near plane in %s" % o, NEAR - c.distance_to(h.position) + 0.03, h.position, dir)

	# ---------------------------------------------------------------- pictures
	func _keep(file: String, wide: int) -> void:
		if DisplayServer.get_name() == "headless":
			return      # nothing is ever drawn there, so the wait below would never end
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(wide, int(float(wide) * img.get_height() / img.get_width()))
		img.save_jpg(file, 0.88)

	func _film() -> void:
		if busy:
			return
		busy = true
		await _keep("%s/film_%s_%04d.jpg" % [out, what, film], 640)
		film += 1
		busy = false

	func _photograph(list: Array) -> void:
		get_tree().paused = true      # the moment stays as it was measured
		while busy:
			await get_tree().process_frame
		busy = true
		get_tree().paused = true
		var cam := Camera3D.new()
		cam.fov = 55
		cam.near = 0.02
		b.add_child(cam)
		var cloud: GPUParticles3D = b.water.wynn_bubbles
		var shown := cloud != null and cloud.visible
		if cloud != null:
			cloud.visible = false
		for e in list:
			var view := _open_views(e[1], e[2].normalized())
			for i in mini(2, view.size()):
				cam.look_at_from_position(view[i], e[1], Vector3.UP if absf((view[i] - e[1]).normalized().y) < 0.98 else Vector3.RIGHT)
				cam.current = true
				await get_tree().process_frame
				var file: String = "%s/hit_%s_%s_%d%s.jpg" % [out, what, e[0].validate_filename().replace(" ", "_").left(70), hits[e[0]].shots, "ab"[i]]
				await _keep(file, 800)
				if i == 0:
					hits[e[0]].photo = file
		if cloud != null:
			cloud.visible = shown
		cam.queue_free()
		b.cam.current = true
		get_tree().paused = false
		busy = false

	# places to look at a spot from, with nothing of the room in between
	func _open_views(at: Vector3, n: Vector3) -> Array:
		var good := []
		for away in [0.5, 0.8]:
			for dir in [n, -n, n + Vector3.UP * 0.6, -n + Vector3.UP * 0.6, Vector3(1, 0.5, 0), Vector3(-1, 0.5, 0), Vector3(0, 0.5, 1), Vector3(0, 0.5, -1), Vector3(0.7, 0.2, 0.7), Vector3(-0.7, 0.2, 0.7)]:
				var d: Vector3 = dir.normalized()
				var p: Vector3 = at + d * away
				var in_tub := p.x > 2.1 and p.x < 4.3 and p.z > 1.4 and p.z < 4.4 and p.y > -0.4
				if p.x < 0.25 or p.x > 6.15 or p.z < 0.25 or p.z > 6.95 or (p.y < 0.05 and not in_tub):
					continue
				if not room.intersect_segment(p, at + d * 0.02).is_empty() or good.any(func(q): return (q - at).normalized().dot(d) > 0.6):
					continue
				good.append(p)
			if good.size() >= 2:
				break
		if good.is_empty():
			good.append(at + Vector3(0.4, 0.5, 0.3))
		return good

	# both of them from all round, for judging by eye
	func look_all(name_: String) -> void:
		while busy:
			await get_tree().process_frame
		busy = true
		get_tree().paused = true
		var cam := Camera3D.new()
		cam.fov = 50
		b.add_child(cam)
		var cloud: GPUParticles3D = b.water.wynn_bubbles
		var shown := cloud != null and cloud.visible
		if cloud != null:
			cloud.visible = false
		for who in b.folk:
			var skel := Folk._find_skel(b.folk[who])
			var hips: Vector3 = skel.global_transform * skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Hips")).origin
			var ahead: Vector3 = -b.folk[who].global_basis.z
			ahead.y = 0.0
			ahead = ahead.normalized()
			for k in 4:
				var p := hips + ahead.rotated(Vector3.UP, PI / 2 * k) * 1.35 + Vector3(0, 0.35, 0)
				p.x = clampf(p.x, 0.12, 6.28)
				p.z = clampf(p.z, 0.12, 7.08)
				cam.look_at_from_position(p, hips)
				cam.current = true
				await get_tree().process_frame
				await _keep("%s/look_%s_%s_%s_%d%s.jpg" % [out, what, name_, who, k, ["front", "left", "back", "right"][k]], 640)
		if cloud != null:
			cloud.visible = shown
		cam.queue_free()
		b.cam.current = true
		get_tree().paused = false
		busy = false

	func face(at: Vector2, to: Vector2, pitch := -0.15) -> void:
		b.pos = at
		var d := to - at
		b.yaw = atan2(-d.x, -d.y)
		b.pitch = pitch

	# ---------------------------------------------------------------- the activities
	func _do_idle() -> void:
		for v in [[Vector2(1.0, 6.3), Vector2(3.4, 2.5)], [Vector2(5.6, 5.4), Vector2(1.2, 3.9)], [Vector2(2.0, 5.3), Vector2(4.9, 1.4)]]:
			stage = "idle"
			face(v[0], v[1])
			await wait(4.0)
		await look_all("idle")

	# each of them in every pose she has, by turns, for close-ups: standing, on the rim with her legs in the water, on a
	# pouf, kneeling, and the recorded wash's tall kneel
	func _do_poses() -> void:
		face(Vector2(5.8, 6.6), Vector2(3.2, 3.0))
		var spots := {"stand": [Vector3(4.9, 0.0, 1.4), 1.42], "rimsit": [Vector3(3.92, 0.04, 1.62), PI - 0.25], "sitpouf": [Vector3(3.95, 0.42, 6.5), 1.92],
			"kneel": [Vector3(5.2, 0.0, 4.2), 1.57], "tallkneel": [Vector3(5.2, 0.0, 3.2), 1.57]}
		for pose in spots:
			for who in b.folk:
				var at: Vector3 = spots[pose][0] + (Vector3(-1.44, 0, 0) if who == "second" and pose in ["rimsit", "sitpouf"] else (Vector3(0, 0, 0.9) if who == "second" else Vector3.ZERO))
				var role := "elenwe" if who == "elenwe" else "second"
				b.actors.anim.spots[role]["check"] = {"x": at.x, "y": at.y, "z": at.z, "yaw": spots[pose][1] * (-1.0 if who == "second" and pose in ["rimsit", "sitpouf"] else 1.0), "pose": pose}
				b.actors.go(who, "check", true)
			stage = pose
			await wait(3.0)
			await look_all(pose)

	# only the towel step of the recorded wash: in, then straight to the third press
	func _do_towel() -> void:
		face(Vector2(1.6, 3.3), Vector2(3.2, 1.6))
		b.wash.enter()
		await _part("sit")
		b.wash.step = 1
		b.wash.press()
		face(Vector2(2.6, 4.2), Vector2(1.3, 3.0), -0.1)
		await _part("step2")

	func _do_walk() -> void:
		face(Vector2(5.8, 5.2), Vector2(2.5, 2.5))
		for leg in [["rim", "rim"], ["rimBack", "feet"], ["rim", "rim"], ["towel", "towel"], ["mirror", "mirror"], ["pouf", "pouf"], ["idle", "idle"]]:
			b.actors.go("elenwe", leg[0])
			b.actors.go("second", leg[1])
			stage = "to " + leg[0]
			await _until(func(): return b.actors.folk_ids.values().all(func(f): return f.move.is_empty()))
			stage = "at " + leg[0]
			await wait(2.0)
			await look_all("at_" + leg[0] + leg[1])

	func _do_wash() -> void:
		face(Vector2(1.6, 3.3), Vector2(3.2, 1.6))
		b.wash.enter()
		await _part("sit")
		var n: int = b.wash.data.steps.size() if b.wash is BathTake else 4
		for i in n:
			b.wash.press()
			await _part("step%d" % i)
		b.wash.leave()
		await _part("finish")
		await wait(6.0)

	func _part(name_: String) -> void:
		stage = name_
		var t := 0.0
		while b.wash.busy and t < 60.0:
			await wait(0.2)
			t += 0.2
			if fmod(t + 0.1, 4.0) < 0.2:
				await look_all("%s_%02d" % [name_, int(t)])
		stage = name_ + " rest"
		await wait(1.5)
		await look_all(name_ + "_rest")

	func _do_basin() -> void:
		face(Vector2(1.0, 2.9), Vector2(0.36, 2.85), -0.5)
		stage = "basin"
		b.play.basin()
		await wait(4.0)
		await look_all("basin")
		await wait(5.0)
		b.use._tap()
		await wait(2.0)

	func _do_mirror() -> void:
		face(Vector2(1.6, 3.5), Vector2(0.1, 3.5), 0.0)
		stage = "wipe"
		b.mirror.start_wipe()
		await wait(1.6)
		await look_all("wiping")
		await wait(4.4)
		b.use.sinks_on = [true, true]
		await wait(2.0)

	func _until(done: Callable, limit := 25.0) -> void:
		var t := 0.0
		while not done.call() and t < limit:
			await wait(0.2)
			t += 0.2

	func _do_pipe() -> void:
		var p = b.pipe_ritual
		for helped in [false, true]:
			var tag := "helped_" if helped else ""
			face(Vector2(3.2, 5.0), Vector2(3.2, 6.7), -0.5)
			stage = tag + "sit"
			p.start()
			await wait(1.5)
			await look_all(tag + "sit")
			p.pick_plant("moth_orchid")
			await wait(0.7)
			stage = tag + "grind"
			p.choose_(0)
			if helped:
				p.help_grind()
			else:
				p.fake_hold = true
			await _until(func(): return p.step != "grind")
			p.fake_hold = false
			for s in ["pinch", "pack"]:
				stage = tag + s
				for i in 12:
					if p.step == s:
						p.press()
						await wait(0.8)
			await wait(0.8)
			stage = tag + "strike"
			if helped:
				p.help_match()
			else:
				p.press()
			await wait(1.0)
			stage = tag + "light"
			p.fake_hold = true
			await _until(func(): return p.step != "light")
			p.fake_hold = false
			stage = tag + "lie back"
			await wait(2.5)
			await look_all(tag + "lying")
			for who in ["wynn", "", "elenwe"]:
				p.set_holder(who)
				stage = tag + "held by " + (who if who else "you")
				await wait(2.0)
				await look_all(tag + "held_" + who)
				p.fake_hold = true
				p.start_inhale()
				await wait(2.2)
				p.fake_hold = false
				p.end_inhale()
				await _until(func(): return p.exhale <= 0.0)
				await wait(1.0)
			for who in ["elenwe", "wynn"]:
				for coughing in [0.0, 1.0]:
					p.cough_chance = {"elenwe": coughing, "wynn": coughing}
					stage = "%s%s %s" % [tag, who, "coughs" if coughing else "puffs"]
					p.offer(who)
					await _until(func(): return p.guest.get("phase", "") == "draw")
					await wait(0.8)
					await look_all(stage.replace(" ", "_"))
					await _until(func(): return p.guest.get("phase", "") == "out")
					await wait(0.5)
					await look_all(stage.replace(" ", "_") + "_out")
					await _until(func(): return p.guest.is_empty())
			stage = tag + "stop"
			p.stop()
			await wait(6.0)

	func _do_seats() -> void:
		for r in b.use.RSEATS:
			b.use._sit(r)
			stage = "seat " + r.id
			for k in 8:
				b.yaw = r.yaw + TAU * k / 8
				b.pitch = [-0.2, -1.0, -1.35, 0.3][k % 4]
				await wait(0.5)
			b.use.stand()
			stage = "stood up from " + r.id
			await wait(0.6)
		# everywhere you can walk to: your eye against walls, furniture and the two of them
		stage = "walk about"
		cam_only = true
		for x in 18:
			for z in 20:
				b.pos = b._collide(Vector2(0.3 + x * 0.35, 0.3 + z * 0.35))
				b.floor_y = b._floor(b.pos)
				film_t = 0.0
				await get_tree().process_frame
				since = EVERY
				await get_tree().process_frame
		cam_only = false

# Your feet on the rail (design bible row 73), measured on the skin as it is posed. For each foot [gap, over, rests]: gap
# is the nearest any point of the foot or shin comes to the rail's face (below zero it is sunk into it), over is how high
# above the rail's middle the toes end, rests how high above it that nearest point is (above zero: it lies on the rail).
static func feet_on_rail(sk: Skeleton3D) -> Array:
	var out := []
	for sd in ["L", "R"]:
		var pts := skin_points(sk, ["J_Bip_%s_Foot" % sd, "J_Bip_%s_ToeBase" % sd, "J_Bip_%s_LowerLeg" % sd])
		var gap := 9.0
		var over := -9.0
		var rests := -9.0
		for p in pts:
			if p.x > 2.82 and p.x < 3.58:
				var g := Vector2(p.y - BathBody.RAIL.x, p.z - BathBody.RAIL.y).length() - BathBody.RAIL_R
				if g < gap:
					gap = g
					rests = p.y - BathBody.RAIL.x
			over = maxf(over, p.y - BathBody.RAIL.x)
		out.append([gap, over, rests])
	return out

# the posed world places of the skin that follows these bones more than any other
static func skin_points(sk: Skeleton3D, bones: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.visible:
			continue
		var to := []
		var names := []
		for i in mi.skin.get_bind_count():
			var n := String(mi.skin.get_bind_name(i))
			var bone := sk.find_bone(n) if n != "" else mi.skin.get_bind_bone(i)
			names.append(sk.get_bone_name(bone))
			to.append(sk.global_transform * sk.get_bone_global_pose(bone) * mi.skin.get_bind_pose(i))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := bi.size() / maxi(1, v.size())
			for k in v.size():
				var top := 0
				for j in per:
					if w[k * per + j] > w[k * per + top]:
						top = j
				if not bones.has(names[bi[k * per + top]]):
					continue
				var q := Vector3.ZERO
				var sum := 0.0
				for j in per:
					q += (to[bi[k * per + j]] as Transform3D) * v[k] * w[k * per + j]
					sum += w[k * per + j]
				out.append(q / sum)
	return out
