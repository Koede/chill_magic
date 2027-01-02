extends Node
## Daylight and moonlight through a room's windows (castle clock, castle_time.gd).
##   the sky   each window is a soft lamp of its own size (an area light in the pane): cool and even by day, amber at the
##             two golden hours, blue by moonlight, so a room is never dark just because it is night
##   the sun   one real sun (by night, the moon) for the whole room. It goes round with the hour, east to south to west, and
##             comes in at the windows that face it, lays their bars across the floor and climbs the wall as the day goes.
##             The walls themselves let it by (many panes here have no opening behind them); what shuts it out is a wall and a
##             roof of our own, never seen, with a hole for each window and a bar for each bar of its glass
##   bounce    where the sun lands, the floor gives some of it back
## All follow the hour and weather the glass shows (WindowSky), and ease toward them so a change never snaps.
## Used by wing.gd (_hall_windows). Check: godot --path . -- --room=<id> --windowlighttest

const WindowSky := preload("res://scripts/window_sky.gd")
const RainyDay := preload("res://scripts/rainy_day.gd")
const LightLook := preload("res://scripts/light_look.gd")

const SHADOWED := 2           # the sky of this many windows throws shadows
const SUN := 4.5              # the sky's light from a window at noon
const MOON := 0.9             # and at full night, clear sky
const SUNLIGHT := 7.0         # the sun itself, and the moon
const MOONLIGHT := 0.5
const EASE := 2.5             # per second
const BOUNCES := 3
const PANE := 0.42            # metres between the glazing bars

var room: Node
var lights := []              # the sky's: {l: Light3D, k: 0..1 how much of the full energy this window gets, pane: its light goes out with it, or null}
var sun := 0.0                # what the hour asks for now (before easing), for the checks
var moon := 0.0
var beam: DirectionalLight3D  # the sun, or the moon
var walls := []               # {dir: into the room, at: plane, wins: [], area}
var facing := -1              # which wall the sun is coming in at
var bounces: Array[OmniLight3D] = []
var _shade: MeshInstance3D
var _beam_e := 0.0
var _roof := 3.0
var _list := []

## list: {at: window centre (room-local), dir: unit vector into the room (room-local), w, h, pane: only for a pane with a solid wall behind it}
func setup(r: Node, list: Array) -> void:
	room = r
	name = "WindowLight"
	_list = list.duplicate()
	_list.sort_custom(func(a, b): return a.w * a.h > b.w * b.h)
	var area_ok := RenderingServer.get_current_rendering_method() == "forward_plus"
	for i in _list.size():
		var e: Dictionary = _list[i]
		var s: Light3D
		if area_ok:
			s = AreaLight3D.new()
			s.area_size = Vector2(maxf(e.w, 0.1), maxf(e.h, 0.1))
			s.area_range = 11.0
			s.area_normalize_energy = true
		else:
			s = SpotLight3D.new()
			s.spot_range = 9.0
			s.spot_angle = 60.0
			s.spot_attenuation = 0.7
		s.name = "window_light"
		room.add_child(s)
		s.position = e.at + e.dir * (0.3 if e.has("pane") else 0.12)
		s.look_at(room.to_global(e.at + e.dir * 2.0 + Vector3.DOWN * 0.25), Vector3.UP)
		s.shadow_enabled = i < SHADOWED
		s.light_energy = 0.0
		s.visible = false
		s.light_specular = 0.6
		s.light_volumetric_fog_energy = 0.5
		lights.append({"l": s, "k": clampf(sqrt(e.w * e.h / 1.6), 0.35, 1.5), "pane": e.get("pane")})
	if area_ok and not room.lights.values().any(func(l): return l is DirectionalLight3D):
		_sun()
	set_process(not lights.is_empty())
	_step(10.0)      # a room opens at the right light

func _sun() -> void:
	var st = room.get("style")
	if st != null and st.size.y > 1.0:
		_roof = st.origin.y + st.size.y
	for e in _list:
		_roof = maxf(_roof, e.at.y + e.h * 0.5 + 0.1)
		var plane: float = e.at.dot(e.dir)
		var into := false
		for w in walls:
			if w.dir == e.dir and absf(w.at - plane) < 0.35:
				w.wins.append(e)
				w.area += e.w * e.h
				into = true
				break
		if not into:
			walls.append({"dir": e.dir, "at": plane, "wins": [e], "area": e.w * e.h})
	beam = DirectionalLight3D.new()
	beam.name = "sun_through_windows"
	beam.shadow_enabled = true
	beam.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	beam.directional_shadow_max_distance = 26.0
	beam.directional_shadow_fade_start = 1.0
	beam.light_angular_distance = 0.8
	beam.shadow_bias = 0.03
	beam.light_volumetric_fog_energy = 1.6
	beam.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	beam.visible = false
	room.add_child(beam)
	_shade = MeshInstance3D.new()
	_shade.name = "sun_shade"
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_shade.extra_cull_margin = 50.0
	room.add_child(_shade)
	for i in mini(BOUNCES, _list.size()):
		var o := OmniLight3D.new()
		o.name = "sun_bounce"
		o.add_to_group(LightLook.BOUNCE)
		o.omni_range = 6.5
		o.omni_attenuation = 1.0
		o.light_specular = 0.0
		o.light_volumetric_fog_energy = 0.0
		o.visible = false
		room.add_child(o)
		bounces.append(o)
	_open_walls()

## a wall with a pane laid on it and no opening behind would keep the sun out: such a wall throws no shadow
func _open_walls() -> void:
	await get_tree().create_timer(0.15).timeout      # the room's own script has cut its bays, and fewer_draws.gd has not joined the pieces yet
	if not is_inside_tree():
		return
	var back: Transform3D = room.global_transform.affine_inverse()
	for m: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m == _shade or m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			continue
		var b: AABB = (back * m.global_transform) * m.get_aabb()
		for e in _list:
			if b.intersects_segment(e.at - e.dir * 1.2, e.at + e.dir * 0.1):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				break

func _process(dt: float) -> void:
	_step(dt)

func _hour() -> float:
	return float(CastleTime.at(room).get("hour", 12.0))

## what daylight and moonlight the hour asks for: {sun, moon, colour}
static func asks(h: float, raining: bool) -> Dictionary:
	var s: Dictionary = WindowSky.at(h, raining)
	var day: float = s.day
	var gold: float = s.gold
	var sun_ := clampf(day + gold * 0.6, 0.0, 1.0) * (0.45 if raining else 1.0)
	# moon: whatever the sun leaves, strongest in the small hours; cloud hides it
	var dark := (1.0 - clampf(day + gold, 0.0, 1.0))
	var moon_ := dark * (0.45 if raining else 1.0)
	var col := Color(1.0, 0.8, 0.62).lerp(Color(0.84, 0.92, 1.0), clampf(day * 1.4 - 0.2, 0.0, 1.0))
	col = col.lerp(Color(0.5, 0.64, 1.0), dark)
	return {"sun": sun_, "moon": moon_, "energy": SUN * sun_ + MOON * moon_, "colour": col}

## the sun's way (from it to you), its strength and colour; the moon takes the same road by night. South is +z, east +x
static func sunbeam(h: float, raining: bool) -> Dictionary:
	h = fposmod(h, 24.0)
	var day := h > 6.0 and h < 19.6
	var a := (h - 6.0) / 13.6 * PI if day else fposmod(h - 19.6, 24.0) / 10.4 * PI
	var up := deg_to_rad(9.0 + 39.0 * sin(a))
	var to := Vector3(cos(a) * cos(up), sin(up), sin(a) * cos(up))
	var rise := smoothstep(0.0, 0.16, sin(a))
	var col := Color(1.0, 0.56, 0.27).lerp(Color(1.0, 0.94, 0.85), smoothstep(0.12, 0.7, sin(a))) if day else Color(0.56, 0.7, 1.0)
	return {"to": to, "energy": (SUNLIGHT if day else MOONLIGHT) * rise * (0.0 if raining else 1.0), "colour": col, "day": day}

func _step(dt: float) -> void:
	var w := asks(_hour(), RainyDay.raining())
	sun = w.sun
	moon = w.moon
	var a := clampf(1.0 - exp(-EASE * dt), 0.0, 1.0)
	for e in lights:
		var l: Light3D = e.l
		l.light_energy = lerpf(l.light_energy, w.energy * e.k, a)
		l.light_color = l.light_color.lerp(w.colour, a)
		l.visible = l.light_energy > 0.01 and (e.pane == null or (is_instance_valid(e.pane) and e.pane.is_visible_in_tree()))
	if beam != null:
		_step_sun(a)

func _step_sun(a: float) -> void:
	var s := sunbeam(_hour(), RainyDay.raining())
	var to: Vector3 = s.to
	var flat := Vector3(to.x, 0, to.z).normalized()
	var best := -1
	var most := 0.0
	for i in walls.size():
		var d: float = flat.dot(-walls[i].dir)
		if d < -0.25:
			continue      # the sun is behind the house
		var k: float = (d + 0.45) * sqrt(walls[i].area) * (1.15 if i == facing else 1.0)
		if k > most:
			most = k
			best = i
	var goal: float = s.energy if best >= 0 else 0.0
	if best != facing:
		if _beam_e > 0.02 and a < 0.99:
			goal = 0.0      # out at one wall before it comes in at the next
		else:
			facing = best
			_build_shade()
	_beam_e = lerpf(_beam_e, goal, a)
	beam.visible = _beam_e > 0.02 and facing >= 0
	beam.light_energy = _beam_e
	beam.light_color = s.colour
	if not beam.visible:
		for o in bounces:
			o.visible = false
		return
	# a sun that only grazes the wall is brought round far enough to come in
	var n: Vector3 = -walls[facing].dir
	var off := n.signed_angle_to(flat, Vector3.UP)
	flat = n.rotated(Vector3.UP, clampf(off, -1.0, 1.0))
	var up := asin(clampf(to.y, 0.0, 1.0))
	to = (flat * cos(up) + Vector3.UP * sin(up)).normalized()
	beam.global_basis = Basis.looking_at(room.global_basis * -to, Vector3.UP)
	_land(to, s)

## the floor (or the wall, when the sun is low) gives back what falls on it
func _land(to: Vector3, s: Dictionary) -> void:
	var wins: Array = walls[facing].wins
	var st = room.get("style")
	for i in bounces.size():
		var o := bounces[i]
		o.visible = i < wins.size()
		if not o.visible:
			continue
		var e: Dictionary = wins[i]
		var t := minf((e.at.y - 0.02) / maxf(to.y, 0.05), 9.0)
		if st != null:      # no further than the far wall
			var far: Vector3 = st.size
			var reach: float = far.x if absf(e.dir.x) > 0.5 else far.z
			t = minf(t, (reach - 0.3) / maxf(absf(to.dot(e.dir)), 0.05))
		var at: Vector3 = e.at - to * t
		o.position = at + Vector3.UP * 0.7 + e.dir * -0.3
		o.light_color = s.colour * Color(1.0, 0.86, 0.68)
		o.light_energy = _beam_e * 0.11 * clampf(e.w * e.h, 0.3, 3.0) * absf(to.dot(e.dir))

func _build_shade() -> void:
	if facing < 0:
		_shade.mesh = null
		return
	var w: Dictionary = walls[facing]
	var along := Vector3(absf(w.dir.z), 0, absf(w.dir.x))
	var base: Vector3 = w.dir * (w.at - 0.06)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var holes: Array[Rect2] = []
	for e in w.wins:
		holes.append(Rect2(e.at.dot(along) - e.w * 0.5, e.at.y - e.h * 0.5, e.w, e.h))
	var xs := [-60.0, 60.0]
	var ys := [-20.0, _roof]
	for h in holes:
		xs.append_array([h.position.x, h.end.x])
		ys.append_array([h.position.y, h.end.y])
	xs.sort()
	ys.sort()
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (ys[j] + ys[j + 1]) * 0.5)
			if xs[i + 1] - xs[i] < 0.001 or ys[j + 1] - ys[j] < 0.001 or holes.any(func(h): return h.has_point(c)):
				continue
			_slab(st, base, along, xs[i], xs[i + 1], ys[j], ys[j + 1])
	for h in holes:      # the glazing bars, one finger wide
		var nx := maxi(1, roundi(h.size.x / PANE))
		var ny := maxi(1, roundi(h.size.y / PANE))
		for i in range(1, nx):
			var x := h.position.x + h.size.x * i / nx
			_slab(st, base, along, x - 0.016, x + 0.016, h.position.y, h.end.y)
		for j in range(1, ny):
			var y := h.position.y + h.size.y * j / ny
			_slab(st, base, along, h.position.x, h.end.x, y - 0.016, y + 0.016)
	# the roof, from that wall back over the house
	var p := [base + along * -60.0, base + along * 60.0, base + along * 60.0 + w.dir * 70.0, base + along * -60.0 + w.dir * 70.0]
	for k in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(p[k] + Vector3.UP * _roof)
	_shade.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shade.material_override = m

static func _slab(st: SurfaceTool, base: Vector3, along: Vector3, x0: float, x1: float, y0: float, y1: float) -> void:
	var p := [base + along * x0 + Vector3.UP * y0, base + along * x1 + Vector3.UP * y0, base + along * x1 + Vector3.UP * y1, base + along * x0 + Vector3.UP * y1]
	for k in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(p[k])
