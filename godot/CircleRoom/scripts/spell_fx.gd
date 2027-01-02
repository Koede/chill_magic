extends RefCounted
## What every spell is made of (the looks are in shaders/magic_*.gdshader). In a room that looks real, magic has to behave
## like light: it is small, hot and brief, it really lights what it passes (and throws its shadows, on High), it leaves
## threads and sparks rather than balls and blobs, and it is gone when it is done. The pieces:
##   bead(...)    a spark that leaves your hand, threads behind it, and arrives with a small flare
##   motes(...)   a cloud of specks          burst(...)  the same once, freeing itself
##   ring(...)    a front going outward      glyph(...)  the sigil you drew, written where the spell lands
##   flash(...)   a light that swells and dies           shell(...)  an edge of light round a thing held
##   air(...)     a push of air, seen only by what it bends
##   ribbon: scripts/spell_ribbon.gd         reach(...)  a place short of any wall in the way

const Ribbon := preload("res://scripts/spell_ribbon.gd")
const MOTE := preload("res://shaders/magic_mote.gdshader")
const CORE := preload("res://shaders/magic_core.gdshader")
const RING := preload("res://shaders/magic_ring.gdshader")
const GLYPH := preload("res://shaders/magic_glyph.gdshader")
const SHELL := preload("res://shaders/magic_shell.gdshader")
const AIR := preload("res://shaders/magic_air.gdshader")
const FLIGHT := 0.45          # seconds for the bead to cross
const SIGIL_PTS := 40         # points a sigil is drawn with in the air (magic_glyph.gdshader holds up to 42)

## where the spell leaves you: the middle of the sigil you have just drawn (spell_cast.gd leaves it on the eye as
## "sigil_at"), or your hand, a little in front and to the right of your eye
static func hand(cam: Camera3D) -> Vector3:
	if cam.has_meta("sigil_at"):
		return cam.get_meta("sigil_at")
	return cam.global_position + (-cam.global_basis.z) * 0.5 + cam.global_basis.x * 0.18 - cam.global_basis.y * 0.2

## as far towards `to` as there is room for, `short` metres off whatever is in the way
static func reach(cam: Camera3D, to: Vector3, short := 0.25) -> Vector3:
	var from := cam.global_position
	var world := cam.get_world_3d()
	if world == null or from.is_equal_approx(to):
		return to
	var q := PhysicsRayQueryParameters3D.create(from, to + (to - from).normalized() * short)
	if cam.get_parent() is CollisionObject3D:
		q.exclude = [(cam.get_parent() as CollisionObject3D).get_rid()]
	var hit := world.direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return to
	var d := maxf(0.3, from.distance_to(hit.position) - short)
	return from + (to - from).normalized() * minf(d, from.distance_to(to))

static func _mat(shader: Shader, col: Color, more := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("tint", col)
	for k in more:
		m.set_shader_parameter(k, more[k])
	return m

static func _card(room: Node3D, at: Vector3, size: float, m: ShaderMaterial) -> MeshInstance3D:
	var c := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	c.mesh = q
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(c)
	c.global_position = at
	c.scale = Vector3.ONE * size
	return c

static func _lamp(at: Node3D, col: Color, far: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 0.0
	l.omni_range = far
	l.omni_attenuation = 1.4
	l.light_size = 0.02
	l.shadow_enabled = shadow
	if shadow:
		l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID      # two drawings of the room, not six
	at.add_child(l)
	return l

static func _fine(n: Node) -> bool:      # High picture quality: the spark throws shadows as it goes
	var s := n.get_tree().root.get_node_or_null("Settings")
	return s != null and int(s.values.get("quality", 2)) >= 2 and RenderingServer.get_current_rendering_method() != "gl_compatibility"

## a bead of `col` from `a` to `b` along a lifted curve; `then` (may be empty) is called where it lands. `trail` is the
## wish-star: straight, with arms and a long tail
static func bead(room: Node3D, a: Vector3, b: Vector3, col: Color, then: Callable, flight := FLIGHT, trail := false) -> void:
	var lift := Vector3(0, 0.1 + a.distance_to(b) * 0.06, 0) if not trail else Vector3.ZERO
	var side := (b - a).cross(Vector3.UP).normalized() * (0.0 if trail else randf_range(-0.12, 0.12) * minf(1.0, a.distance_to(b)))
	var way := func(s: float) -> Vector3:
		var k := clampf(s / flight, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k) if not trail else k
		return a.lerp(b, k) + (lift + side) * sin(k * PI)
	var m := _mat(CORE, col, {"points": 4.0 if trail else 0.0})
	var bead := Node3D.new()      # never scaled itself: its light and sparks keep their own size
	room.add_child(bead)
	bead.global_position = a
	var sun := _card(bead, a, 0.01, m)
	var glow := _lamp(bead, col, 3.2, _fine(room))
	bead.add_child(motes(col, 70 if trail else 26, 1.3 if trail else 0.6, 0.01))
	Ribbon.run(room, way, flight, col, 0.03 if trail else 0.016, 0.8 if trail else 0.3)
	# a second, finer thread winding round the first
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	var wind := 0.02 if trail else 0.028
	Ribbon.run(room, func(s: float) -> Vector3:
		var w := s * (24.0 if trail else 30.0)
		return way.call(s) + (u * cos(w) + v * sin(w)) * wind * sin(clampf(s / flight, 0.0, 1.0) * PI), flight, col, 0.008, 0.6 if trail else 0.25, 0.8)
	var size := 0.15 if trail else 0.09
	var tw := room.create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(bead):
			return
		bead.global_position = way.call(t * flight)
		sun.scale = Vector3.ONE * maxf(0.001, size * smoothstep(0.0, 0.18, t) * (1.0 + 0.12 * sin(t * 70.0)))
		glow.light_energy = 0.55 * smoothstep(0.0, 0.2, t) * (0.9 + 0.1 * sin(t * 53.0)), 0.0, 1.0, flight)
	tw.tween_callback(func():
		if is_instance_valid(bead):      # the last of its sparks finish after it
			sun.queue_free()
			glow.queue_free()
			for c in bead.get_children():
				if c is CPUParticles3D:
					c.emitting = false
			bead.get_tree().create_timer(1.4).timeout.connect(bead.queue_free)
			flash(room, b, col, 0.9, 2.6, 0.05, 0.45)
			ring(room, b, col, 0.16 if not trail else 0.3, 0.4)
			burst(room, b, col, 16, 0.7, 0.02, 0.5)
		if then.is_valid():
			then.call())

## a light at `at` that swells to `energy` and dies
static func flash(room: Node3D, at: Vector3, col: Color, energy := 1.0, far := 3.0, up := 0.08, down := 0.6) -> OmniLight3D:
	var l := _lamp(room, col, far)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", energy, up).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "light_energy", 0.0, down).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)
	return l

## a front of light going out to `size` metres: turned to you, or lying flat
static func ring(room: Node3D, at: Vector3, col: Color, size := 0.4, secs := 0.6, flat := false, rings := 1, power := 1.0) -> MeshInstance3D:
	var m := _mat(RING, col, {"facing": not flat, "rings": float(rings), "power": power, "age": 0.0})
	var c := _card(room, at, size, m)
	if flat:
		c.rotation.x = -PI / 2.0
	var tw := c.create_tween()
	tw.tween_method(func(k: float): m.set_shader_parameter("age", k), 0.0, 1.0, secs)
	tw.tween_callback(c.queue_free)
	return c

## a push of air, `size` metres across at its widest
static func air(room: Node3D, at: Vector3, size := 2.0, secs := 0.9, bend := 0.03) -> void:
	var m := _mat(AIR, Color(0.8, 0.92, 1.0), {"bend": bend, "age": 0.0})
	var c := _card(room, at, size, m)
	var tw := c.create_tween()
	tw.tween_method(func(k: float): m.set_shader_parameter("age", k), 0.0, 1.0, secs)
	tw.tween_callback(c.queue_free)

## the sigil of spell `id` written at `at`, `size` metres to its rim, its face to `face` (a direction); it is drawn in
## `write` seconds, stays `hold`, and goes out in flakes. `turn` radians its rings turn in all. Returns its card
static func glyph(room: Node3D, at: Vector3, face: Vector3, col: Color, id: String, size := 0.3, write := 0.35, hold := 0.25, out := 0.5, turn := 0.5) -> MeshInstance3D:
	var pts := sigil_points(id)
	var m := _mat(GLYPH, col, {"pts": pts, "count": pts.size(), "drawn": 0.0, "gone": 0.0, "turn": 0.0})
	var c := _card(room, at, size, m)
	if face.length() > 0.001:
		var up := Vector3.UP if absf(face.normalized().y) < 0.95 else Vector3.FORWARD
		c.global_basis = Basis.looking_at(-face.normalized(), up).scaled(Vector3.ONE * size)
	var tw := c.create_tween()
	tw.tween_method(func(k: float): m.set_shader_parameter("drawn", k), 0.0, 1.0, write).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_method(func(k: float): m.set_shader_parameter("turn", k), 0.0, turn, write + hold + out).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_method(func(k: float): m.set_shader_parameter("gone", k), 0.0, 1.0, out).set_delay(write + hold)
	tw.tween_callback(c.queue_free)
	return c

## the spell's sigil as evenly spaced points about its middle, fitting inside the glyph's inner ring (y down, as drawn)
static func sigil_points(id: String) -> PackedVector2Array:
	var raw := []
	for q in preload("res://scripts/spells.gd").defs().get(id, {}).get("sigil", []):
		raw.append(Vector2(q[0], q[1]))
	var out := PackedVector2Array()
	if raw.size() < 2:
		return out
	var lo := Vector2(INF, INF)
	var hi := -lo
	for q in raw:
		lo = lo.min(q)
		hi = hi.max(q)
	var mid := (lo + hi) / 2.0
	var far := 0.001
	for q in raw:
		far = maxf(far, q.distance_to(mid))
	# a shape of few corners keeps them exactly; a curve is evened out
	for q in (raw if raw.size() <= SIGIL_PTS else preload("res://scripts/spell_trace.gd").resample(raw, SIGIL_PTS)):
		out.append((q - mid) / far * 0.56)
	return out

## the edge of light round `m`, off at first: set its "power" (or tween it); take it away with unshell
static func shell(m: MeshInstance3D, col: Color) -> ShaderMaterial:
	var s := _mat(SHELL, col, {"power": 0.0})
	m.material_overlay = s
	return s

## a cloud of small bright motes in `col` (world space, so a moving one leaves a trail), one-shot when `once`
static func motes(col: Color, amount: int, life: float, spread: float, once := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.lifetime_randomness = 0.5
	p.local_coords = false
	p.one_shot = once
	p.explosiveness = 0.92 if once else 0.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = maxf(0.006, spread)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.03
	p.initial_velocity_max = 0.4 if once else 0.14
	p.damping_min = 0.25 if once else 0.02
	p.damping_max = 0.6 if once else 0.08
	p.gravity = Vector3(0, 0.03, 0)
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.3
	var size := Curve.new()
	size.add_point(Vector2(0, 0.25))
	size.add_point(Vector2(0.12, 1.0))
	size.add_point(Vector2(1, 0.15))
	p.scale_amount_curve = size
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	q.material = _mat(MOTE, col)
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.add_point(0.08, Color(1, 1, 1, 1.0))
	g.add_point(0.6, Color(1, 1, 1, 0.75))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
	p.color_ramp = g
	p.emitting = true
	return p

## motes thrown once from `at` at up to `speed` metres a second, falling at `fall`; they clear themselves away
static func burst(room: Node3D, at: Vector3, col: Color, amount := 20, life := 0.9, spread := 0.03, speed := 0.5, fall := -0.25) -> CPUParticles3D:
	var p := motes(col, amount, life, spread, true)
	p.initial_velocity_max = speed
	p.initial_velocity_min = speed * 0.2
	p.gravity = Vector3(0, fall, 0)
	p.emitting = false
	room.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p

## a fine star that crosses a small thing now and then (`eager` 1: every second or so). Put it in the thing, at `at`
static func glint(at: Vector3, col: Color, size := 0.06, eager := 0.0) -> MeshInstance3D:
	var g := MeshInstance3D.new()
	g.name = "Glint"
	var q := QuadMesh.new()
	q.size = Vector2(2, 2) * size
	g.mesh = q
	g.material_override = _mat(preload("res://shaders/magic_glint.gdshader"), col, {"eager": eager})
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.position = at
	return g
