extends Node3D
## The observatory's moving parts that depend on one another (web/towers/observatory.js): the telescope following the
## dome slot, looking through it, drizzle falling through the open dome, and the orrery coming to rest when solved.

const R := 4.5
const WALL_H := 3.3
const H := 6.0
const SLOT := 12.0
const PIVOT := Vector3(0, 1.65, -1.3)
# Wrenhaven's own sky: name, compass azimuth and altitude of its middle, stars as offsets in degrees
const CONS := [
	["the Heron", 0, 57, [[-6, 3], [-4, 6], [-1, 8], [1, 4], [2, 0], [3, -4], [5, -7]]],
	["the Kettle", 120, 40, [[-4, 0], [-2, 3], [2, 3], [4, 0], [2, -3], [-2, -3], [6, 2]]],
	["the Lantern", 195, 34, [[0, 6], [-3, 3], [3, 3], [-3, -3], [3, -3], [0, -6]]],
	["the Teacup", 250, 44, [[-4, 2], [-2, -2], [2, -2], [4, 2], [0, 2], [5, 0], [6, -2]]],
	["the Owl", 70, 60, [[-3, 3], [3, 3], [0, 0], [-2, -3], [2, -3], [0, 6]]],
	["the Wren", 305, 28, [[-5, 0], [-2, 2], [1, 1], [4, 3], [3, -2], [0, -3]]]]

const ObsDress := preload("res://scripts/observatory_dress.gd")

var room: Node3D
var dress: Node      # observatory_dress.gd, the room's real materials, glass and outside
var dome: Node3D
var tube: Node3D
var sky: Node3D
var slot := 0.0
var slot_goal := 0.0
var off := Vector2()       # nudges made at the eyepiece, degrees
var solved := false
var align := 0.0
var night := false
var drizzle := false
var dz := 0.0
var streaks := MeshInstance3D.new()
var streak_mat := StandardMaterial3D.new()
var drops := []
var fork: Node3D          # the telescope's two cheeks (wing_mend.gd), which turn with it
var clock := 0.0
var mask := ColorRect.new()
var info := Label.new()
var lever := -1
var scope_thing := -1

func setup(r: Node3D) -> void:
	room = r
	var n: Dictionary = room.data.named
	dome = room.nodes[n.dome]
	tube = room.nodes[n.tube]
	sky = room.nodes[n.skyG]
	fork = room.nodes[n.scope].get_node_or_null("fork")
	for i in room.data.ix.size():
		var label: String = room.data.ix[i].label
		if label.contains("dome slot") and not label.contains("telescope"):
			lever = i
		if label.begins_with("Look through"):
			scope_thing = i
	if not Slot.has(room, "--noobsdress"):
		dress = ObsDress.new()
		room.add_child(dress)
		dress.setup(room)
	if Slot.has(room, "--obsdump"):
		for k in room.nodes:
			var nd = room.nodes[k]
			if nd is MeshInstance3D and nd.mesh != null:
				var bb: AABB = nd.global_transform * nd.mesh.get_aabb()
				var mt = nd.get_active_material(0)
				var desc := ""
				if mt is BaseMaterial3D:
					desc = "%s %s tex=%s" % [mt.resource_name, mt.albedo_color.to_html(false), mt.albedo_texture.resource_path.get_file() if mt.albedo_texture != null else "-"]
				if mt is BaseMaterial3D:
					desc += " cull=%d tr=%d vis=%s ovr=%s" % [mt.cull_mode, mt.transparency, nd.is_visible_in_tree(), nd.material_override != null]
				print("OBS %s par=%s c=%s s=%s %s" % [k, nd.get_parent().name, bb.get_center().snapped(Vector3.ONE * 0.01), bb.size.snapped(Vector3.ONE * 0.01), desc])
	if Slot.has(room, "--obsdump"):
		var known := {}
		for k in room.nodes:
			known[room.nodes[k]] = true
		var stack: Array = [room]
		while not stack.is_empty():
			var q: Node = stack.pop_back()
			stack.append_array(q.get_children())
			if q is MeshInstance3D and not known.has(q) and (q as MeshInstance3D).mesh != null:
				var bb2: AABB = q.global_transform * q.mesh.get_aabb()
				var mt2 = q.get_active_material(0)
				print("XTRA %s c=%s s=%s %s" % [q.get_path(), bb2.get_center().snapped(Vector3.ONE * 0.01), bb2.size.snapped(Vector3.ONE * 0.01), mt2.albedo_color.to_html(false) if mt2 is BaseMaterial3D else str(mt2)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 220:
		drops.append([rng.randf_range(-1.0, 1.0) * SLOT * 0.9, 8.0 + rng.randf() * 70.0, rng.randf(), 0.7 + rng.randf() * 0.5])
	streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streaks.mesh = ImmediateMesh.new()
	streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.add_child(streaks)
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; uniform vec2 size = vec2(1280.0, 800.0);
void fragment() { float r = distance(UV * size, size * 0.5) / min(size.x, size.y); COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.31, 0.32, r)); }"
	var m := ShaderMaterial.new()
	m.shader = shader
	mask.material = m
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.visible = false
	room.ui.add_child(mask)
	room.ui.move_child(mask, 0)
	info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	info.grow_horizontal = Control.GROW_DIRECTION_BOTH
	info.offset_top = -60
	info.add_theme_font_size_override("font_size", 20)
	info.add_theme_color_override("font_shadow_color", Color.BLACK)
	room.ui.add_child(info)
	info.visible = false

func mood(id: String) -> void:
	night = id != "day"
	drizzle = id == "drizzle"
	if dress == null:      # dressed, the windows look on the rooftops' real sky and sea, on the castle clock
		room.Mend.outside(room, id)

func used(i: int, step: Dictionary) -> void:
	if i == lever:
		slot_goal = 0.0 if slot_goal > 0.5 else 1.0
	elif i == scope_thing:
		_look_through()

## what moves out of the way, or along, while thing i is used (for the clip check)
func steps_aside(_i: int) -> Array:
	return fork.get_children() if fork != null else []

func secret(_text: String) -> void:
	solved = true

func _look_through() -> void:
	var me = room.player
	me.held = true
	me.fov = 14
	mask.visible = true
	info.visible = true
	(room.nodes[room.data.named.scope] as Node3D).visible = false
	_big_stars(true)

func release() -> void:
	var me = room.player
	me.held = false
	Settings.home_view(me, room.data.fov)
	mask.visible = false
	info.visible = false
	(room.nodes[room.data.named.scope] as Node3D).visible = true
	_big_stars(false)

func nudge(rel: Vector2) -> void:
	off.x = clampf(off.x - rel.x * 0.02, -9.0, 9.0)
	off.y = clampf(off.y - rel.y * 0.02, -7.0, 7.0)

func _big_stars(big: bool) -> void:
	for c in sky.find_children("*", "MultiMeshInstance3D", true, false):
		var m: ShaderMaterial = c.material_override
		var s: float = m.get_shader_parameter("size")
		if not c.has_meta("size"):
			c.set_meta("size", s)
		m.set_shader_parameter("size", float(c.get_meta("size")) * (2.4 if big else 1.0))
	var moon: Node3D = room.nodes.get(room.data.named.get("moon", ""))
	if moon != null:
		if not moon.has_meta("scale"):
			moon.set_meta("scale", moon.scale)
		moon.scale = moon.get_meta("scale") * (4.0 if big else 1.0)

func dir_of(az: float, alt: float) -> Vector3:
	var a := deg_to_rad(az)
	var e := deg_to_rad(alt)
	return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))

# the middle of the open slot, wherever the dome has been turned
func slot_point() -> Vector3:
	var sr := (pow(R + 0.15, 2) + pow(H - WALL_H, 2)) / (2.0 * (H - WALL_H))
	var cy := H - sr
	var t := asin((R + 0.15) / sr) * 0.62
	return dome.global_basis.orthonormalized() * Vector3(0, cy + cos(t) * sr, -sin(t) * sr)

func _process(dt: float) -> void:
	clock += dt
	slot = move_toward(slot, slot_goal, dt / 2.6)
	var v := slot_point() - PIVOT
	var az0 := fposmod(rad_to_deg(atan2(v.x, -v.z)), 360.0)
	var alt0 := rad_to_deg(atan2(v.y, Vector2(v.x, v.z).length()))
	var open := smoothstep(0.0, 1.0, slot)
	var az := az0 + off.x
	var alt := lerpf(8.0, alt0, open) + off.y * open
	tube.rotation = Vector3(-deg_to_rad(alt), PI - deg_to_rad(az), 0)
	for id in room.lights:      # the stove's and the lamps' little flames waver
		var l: Light3D = room.lights[id]
		if l is OmniLight3D and room.plays.is_empty():
			l.light_energy = l.get_meta("energy", l.light_energy) * (1.0 + sin(clock * 11.0 + l.position.x) * 0.05 + sin(clock * 6.0 + l.global_position.x) * 0.04)
	if fork != null:
		fork.rotation.y = tube.rotation.y
	if solved:
		align = minf(1.0, align + dt)
		for n in room.data.named.get("planets", []):
			for s in room.spins.duplicate():
				if s.id == n:
					room.spins.erase(s)
			var arm: Node3D = room.nodes[n]
			arm.rotation.y = lerp_angle(arm.rotation.y, 0.0, minf(1.0, dt * align * 2.0))
	var lines: Node3D = room.nodes.get(room.data.named.get("conLines", ""))
	if lines != null:
		for c in lines.find_children("*", "MeshInstance3D", true, false):
			(c.material_override as StandardMaterial3D).albedo_color.a = 0.35 if solved and night else 0.0
	_drizzle(dt, open)
	if room.player.held:
		_eye()

func _drizzle(dt: float, open: float) -> void:
	dz += ((1.0 if drizzle else 0.0) - dz) * minf(1.0, dt * 1.5)
	var alpha := 0.5 * dz * minf(1.0, open * 1.4)
	streaks.visible = alpha > 0.01
	var im: ImmediateMesh = streaks.mesh
	im.clear_surfaces()
	if not streaks.visible:
		return
	streak_mat.albedo_color = Color(0.72, 0.78, 0.88, alpha)
	im.surface_begin(Mesh.PRIMITIVE_LINES, streak_mat)
	for q in drops:
		var ph := fmod(clock * q[3] * 0.5 + q[2], 1.0)
		var e := deg_to_rad(q[1])
		var hr := (R + 0.1) * cos(e) * 0.96
		var top := WALL_H + sin(e) * (H - WALL_H) * 1.1
		var y := lerpf(top, 0.4, ph)
		var len_ := 0.0 if y < WALL_H and ph > 0.35 else 0.35
		var a := deg_to_rad(q[0])
		var at := Vector3(sin(a) * hr, y, -cos(a) * hr)
		im.surface_add_vertex(at)
		im.surface_add_vertex(at - Vector3(0, len_, 0))
	im.surface_end()

func _eye() -> void:
	var me = room.player
	var d := tube.global_basis.z.normalized()
	me.global_position = tube.global_position - d * 0.5
	me.look_at(tube.global_position + d * 10.0)
	(mask.material as ShaderMaterial).set_shader_parameter("size", mask.size)
	var alt := rad_to_deg(asin(d.y))
	var az := fposmod(rad_to_deg(atan2(d.x, -d.z)), 360.0)
	var text := "Az %d°  Alt %d°" % [roundi(az), roundi(alt)]
	if slot < 0.5:
		text = "Only copper. Open the dome slot to see the sky. (%s)" % text
	else:
		var turn := sky.global_basis.orthonormalized()
		var best := ""
		var near_ := 9.0
		for c in CONS:
			for p in c[3]:
				var w: Vector3 = turn * dir_of(c[1] + p[0] / cos(deg_to_rad(c[2])), c[2] + p[1])
				var ang := rad_to_deg(w.angle_to(d))
				if ang < near_:
					near_ = ang
					best = c[0]
		if rad_to_deg((turn * dir_of(135, 36)).angle_to(d)) < 5.0:
			text = "The Moon, a shy old crescent. " + text
		elif not night and rad_to_deg((turn * dir_of(160, 46)).angle_to(d)) < 6.0:
			text = "The Sun. Do not stare. (Juniper has put a smoked lens on, thankfully.) " + text
		elif near_ < 7.0:
			text = ("Tonight’s guide: " if best == CONS[0][0] else "In view: ") + best + ". " + text
	info.text = text + "\nMouse to nudge the telescope  ·  E to look away"

# the self-check's own look at what only this room does (scripts/wing_check.gd)
func check(t: Node) -> void:
	room.set_mood(1)
	if slot_goal < 0.5:
		room.cursor[lever] = 0
		room.use(lever)
	await t.settle()
	await t.wait(0.5)
	var me = room.player
	me.pos = Vector2(-0.4, 0.9)
	me.yaw = 0.0
	me.pitch = 0.75
	await t.wait(0.5)
	await t.shot("slot_open_night")
	var up := rad_to_deg(asin(tube.global_basis.z.normalized().y))
	t.ok("the telescope swings up to the open slot", up > 30.0, up)
	if scope_thing >= 0:
		room.cursor[scope_thing] = 0
		room.use(scope_thing)
		await t.wait(1.0)
		t.ok("the eyepiece shows the sky", me.held and not info.text.begins_with("Only copper"), info.text.split("
")[0])
		await t.shot("eye_open")
		var before := tube.global_basis.z
		nudge(Vector2(200, 100))
		await t.frames(3)
		t.ok("the mouse nudges the telescope", before.angle_to(tube.global_basis.z) > 0.02)
		await t.tap(KEY_E)
		t.ok("E leaves the eyepiece", not me.held and absf(me.fov - Settings.view_fov(room.data.fov)) < 0.01)
	room.set_mood(2)
	me.pitch = 0.9
	await t.wait(2.0)
	t.ok("drizzle falls through the slot", streaks.visible)
	await t.shot("slot_drizzle")
	room.set_mood(0)
