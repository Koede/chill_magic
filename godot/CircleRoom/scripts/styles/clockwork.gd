extends "res://scripts/style_kit.gd"
## CLOCKWORK BELL WORKS (style 11). A clockmaker headmaster tied the whole school to one great clock and built the bell
## works to drive it: everything in these rooms moves on the hour.
##
##   shape    a going train of meshing brass wheels on the best free stretch of wall (a 48-tooth great wheel, a dial that
##            tells the castle's hour, an escapement and a long pendulum, a wren's house, a row of bells on a headstock),
##            a second train of big slow wheels flat under the ceiling, and an iron grating walkway let into an oak floor
##   light    a lamp behind the great wheel: its spokes throw slow shadows round the room; the dial and the lamp
##            brighten as the hour strikes (and when you run the works)
##   sound    the escapement ticks where it stands, the train clunks when it runs, the bells strike the castle's hour
##   play     pull the lever (or the brass chain): the train runs fast, the bells ring a short change, the wren comes out.
##            On the hour it does it by itself. Off the grating your steps are on boards; on it they ring.
##
## Every pair of wheels passes one tooth a second, so each wheel's rate follows from its tooth count, and a wheel's angle
## is worked out from its driver's every frame: the teeth stay in mesh however long you watch.

const BOOST := 48.0           # teeth a pull of the lever runs the train on: the great wheel once round
const BOOST_S := 6.0
const HOUR_BOOST := 24.0
const BELL_HZ := [783.99, 659.26, 587.33, 523.25, 440.0]
const ROWS := [0, 1, 2, 3, 4, 1, 0, 3, 2, 4, 1, 3, 0, 4, 2, 0, 1, 2, 3, 4]      # a short change on five
const ROWS3 := [0, 1, 2, 1, 0, 2, 1, 2, 0, 0, 1, 2]                              # and on three
const LINES := [
	"The works run on ahead of themselves, just for you, and the wren comes out to see who asked.",
	"Every wheel hurries, the bells try a short change, and then the room remembers its manners.",
	"Somewhere behind the wall a weight drops a hand's width. The clock forgives you.",
	"The brass wren bows. It has waited all hour for someone to pull that."]
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var brass: StandardMaterial3D
var bronze: StandardMaterial3D
var steel: StandardMaterial3D
var iron: StandardMaterial3D
var blue: StandardMaterial3D
var oak: ShaderMaterial
var enamel: StandardMaterial3D
var _soft := []            # still pieces your eye may pass, to weld
var _hard := []            # still pieces it may not
var _cache := {}           # wheel meshes
var _obs: Array[AABB] = []
var _in := {}               # wall -> how far inside the room's nominal box its face really is

# the trains: wheel i turns from its driver (par >= 0), with another on its arbor (par <= -2), or is a first wheel (-1)
var _g: Array[Node3D] = []
var _gn := PackedFloat64Array()
var _gpar := PackedInt32Array()
var _gphi := PackedFloat64Array()
var _ga := PackedFloat64Array()
var _gat := PackedVector2Array()

var _clock := 0.0          # seconds the pendulum has swung
var _run := 0.0            # teeth run on by pulls and hours
var _boost_t := 9.0
var _boost_len := 1.0
var _boost_amt := 0.0
var _busy := 0.0
var _half := 0
var _weather
var _hour_seen := -1
var _strikes := 0
var _strike_t := 0.0
var _row_i := 999
var _row_t := 0.0
var _glow := 0.0
var _pulls := 0
var _said_hour := false
var _clunk_t := 0.0
var _dbg := -1
var _mode := ""
var _rmax := 1.25          # the great wheel's largest radius (more in a very tall hall)

var _pend: Node3D
var _pend_amp := 0.1
var _hand_h: Node3D
var _hand_m: Node3D
var _bells: Array[Node3D] = []
var _bell_at := PackedVector3Array()
var _kick := PackedFloat32Array()
var _wren: Node3D
var _wren_z := 0.0
var _wren_out := 0.1
var _wren_k := 0.0
var _wren_t := 0.0
var _hatch: Node3D
var _lever: Node3D
var _lever_k := 0.0
var _chain: Node3D
var _chain_y := 0.0
var _chain_pull := 0.2
var _lamp_a: OmniLight3D
var _lamp_a_e := 0.0
var _lamp_b: OmniLight3D
var _lamp_b_e := 0.0
var _gas: Array[OmniLight3D] = []
var _gas_e := PackedFloat32Array()
var _env: Environment
var _ceil_first := 0
var _ceil_m := 0.0
var _tick_p: AudioStreamPlayer3D
var _clunk_p: AudioStreamPlayer3D
var _at := Vector3.ZERO      # where the works are (sound)
var _strips := []            # [x0, z0, x1, z1] of grating, for footsteps
var _turn := []              # the room's own things this style moves: [node, base global xf, pivot, axis, kind]

# ------------------------------------------------------------------ the three calls

func shape() -> void:
	_mats()
	_gather()
	var made := false
	if hero or court:
		made = _stand()
	else:
		_floor()
		made = _plan()
		_ceiling(not made)
		if not made and _chain == null:      # no wall and no ceiling it could use: the works on a board, if there is floor
			made = _stand()
		_frame()
	_touches()
	if Slot.has(room, "--styledebug"):
		print("CLOCKWORK ", room.id, " works ", made, " wheels ", _g.size(), " bells ", _bells.size(), " lever ", _lever != null, " chain ", _chain != null, " at ", _at, " mode ", _mode, " strips ", _strips.size(), " still ", _soft.size() + _hard.size())
	if _soft.size() > 0:
		for i in Castle.merge(self, _soft, 8.0):
			i.set_meta("sight_skip", true)
	if _hard.size() > 0:
		Castle.merge(self, _hard, 8.0)

func start() -> void:
	if Slot.has(room, "--styledebug"):
		_dbg = 0
		var shown := 0
		for n in find_children("*", "MeshInstance3D", true, false):
			if n.is_visible_in_tree():
				shown += 1
		print("CLOCKWORK ", room.id, " draws ", shown, " lights ", find_children("*", "Light3D", true, false).size())
	_weather = load("res://scripts/weather.gd")
	_hour_seen = int(_weather.hour(room))
	if not hero and room.get("env") is Environment:
		_env = room.env
	_tick_p = _player(note("tick", 1400.0), -27.0)
	_clunk_p = _player(note("stone", 150.0), -21.0)
	if _lever != null and not _lever.has_meta("no_touch"):
		touch("lever", _lever, func(): return "" if _busy > 0.0 else "pull the lever", _pull, _lever.get_meta("grip", Vector3.ZERO))
	if _chain != null:
		touch("chain", _chain, func(): return "" if _busy > 0.0 else "pull the brass chain", _pull, _chain.get_meta("grip", Vector3.ZERO))

func light(c: Color) -> Color:      # gaslight on brass: a shade more gold than the style's plain tint
	return (c * st.tint).lerp(Color(1.0, 0.8, 0.5), 0.2)

func footstep(pos: Vector2) -> bool:      # the grating rings (the style's own step); the boards beside it do not
	if _strips.is_empty():
		return false
	for r in _strips:
		if pos.x >= r[0] and pos.x <= r[2] and pos.y >= r[1] and pos.y <= r[3]:
			return false
	room.sfx("foley/footstep_fir_%d" % randi_range(1, 4), 0, -14.0, randf_range(0.92, 1.06))
	return true

func tick(dt: float) -> void:
	_clock += dt
	if _dbg >= 0:      # (--styledebug: the play rule and an hour, once each, so a headless run goes through them)
		_dbg += 1
		if _dbg == 20:
			_pull()
		elif _dbg == 140:
			_strike(3)
		elif _dbg == 240:
			print("CLOCKWORK ", room.id, " ran: pulls ", _pulls, " teeth run on ", snappedf(_run, 0.1), " strikes left ", _strikes, " glow ", snappedf(_glow, 0.01))
			_dbg = -1
	if _boost_t < _boost_len:
		var u0 := _boost_t / _boost_len
		_boost_t += dt
		var u1 := minf(1.0, _boost_t / _boost_len)
		_run += _boost_amt * (_ease(u1) - _ease(u0))
		_clunk_t -= dt
		if _clunk_t <= 0.0 and _clunk_p != null:
			_clunk_t = randf_range(0.16, 0.3)
			_clunk_p.pitch_scale = randf_range(0.8, 1.5)
			_clunk_p.play()
	if _busy > 0.0:
		_busy -= dt
	# the train: a tooth a second, a little quicker just after each tick
	var teeth := _clock + 0.09 * sin(TAU * (_clock - 0.6)) + _run
	for i in _g.size():
		var p := _gpar[i]
		var a := 0.0
		if p == -1:
			a = TAU * teeth / _gn[i]
		elif p <= -2:
			a = _ga[-2 - p]
		else:
			a = _gphi[i] + PI + (PI - _gn[p] * (_ga[p] - _gphi[i])) / _gn[i]
		_ga[i] = a
		_g[i].basis = Basis(Vector3.BACK, fposmod(a, TAU))
	var swing := sin(PI * _clock)
	if _pend != null:
		_pend.basis = Basis(Vector3.BACK, _pend_amp * swing)
	var half := int(_clock + 0.5)
	if half != _half:
		_half = half
		if _tick_p != null:
			_tick_p.pitch_scale = 1.0 if half % 2 == 0 else 0.82
			_tick_p.play()
	# the hour
	var h: float = _weather.hour(room) if _weather != null else 12.0
	if _hand_h != null:
		_hand_h.basis = Basis(Vector3.BACK, -TAU * fmod(h, 12.0) / 12.0)
		_hand_m.basis = Basis(Vector3.BACK, -TAU * (h - floorf(h)))
	var hh := int(h)
	if hh != _hour_seen:
		_hour_seen = hh
		_strike(hh)
	if _strikes > 0:
		_strike_t -= dt
		if _strike_t <= 0.0:
			_strikes -= 1
			_strike_t = 1.1
			_glow = 1.0
			_ring(_bells.size() - 1, 220.0, -19.0)
	if _row_i < ROWS.size():
		_row_t -= dt
		if _row_t <= 0.0:
			var five := _bells.size() >= 5
			var rows: Array = ROWS if five else ROWS3
			if _row_i < rows.size():
				var b: int = rows[_row_i]
				_ring(b, BELL_HZ[b] if five else BELL_HZ[[1, 3, 4][b]], -17.0)
				_row_i += 1
				_row_t = 0.52 if _row_i % (5 if five else 3) == 0 else 0.23
				_glow = maxf(_glow, 0.7)
			else:
				_row_i = 999
	for i in _bells.size():
		if _kick[i] > 0.002:
			_kick[i] *= maxf(0.0, 1.0 - 1.3 * dt)
			_bells[i].basis = Basis(Vector3.BACK, 0.3 * _kick[i] * sin(_clock * 8.0 + i))
	# the wren, the lever, the light
	if _wren != null:
		_wren_t -= dt
		_wren_k = move_toward(_wren_k, 1.0 if _wren_t > 0.0 else 0.0, dt * 2.2)
		var k := smoothstep(0.0, 1.0, _wren_k)
		_wren.position.z = _wren_z + _wren_out * k
		_wren.basis = Basis(Vector3.RIGHT, 0.32 * k * sin(_clock * 6.5))
		if _hatch != null:
			_hatch.basis = Basis(Vector3.UP, -1.9 * smoothstep(0.0, 0.6, _wren_k))
	if _lever != null:
		_lever_k = move_toward(_lever_k, 0.0, dt * 0.9)
		_lever.basis = Basis(Vector3.RIGHT, -0.6 + 1.0 * smoothstep(0.0, 1.0, _lever_k))
	if _chain != null:
		if _lever == null:
			_lever_k = move_toward(_lever_k, 0.0, dt * 0.9)
		_chain.position.y = _chain_y - _chain_pull * smoothstep(0.0, 1.0, _lever_k)
	_glow = move_toward(_glow, 0.0, dt * 0.45)
	var dark := clampf(maxf(smoothstep(18.0, 21.0, h), 1.0 - smoothstep(5.0, 7.5, h)), 0.0, 1.0)
	if _lamp_a != null:
		_lamp_a.light_energy = _lamp_a_e * (1.0 - 0.3 * dark) * (1.0 + 0.55 * _glow)
	if _lamp_b != null:
		_lamp_b.light_energy = _lamp_b_e * (1.0 + 2.2 * _glow)
		enamel.emission_energy_multiplier = 0.4 + 0.55 * _glow
	for i in _gas.size():
		_gas[i].light_energy = _gas_e[i] * (1.0 + 0.4 * _glow)
	if _env != null:      # brick drinks the light: more fill than a plastered room has (most by day, when the lamps are out), and more as the hour strikes
		_env.ambient_light_energy = 1.3 + 0.4 * (1.0 - dark) + 0.3 * _glow
	for e in _turn:
		_turn_one(e, h, swing)

static func _ease(u: float) -> float:
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)

# ------------------------------------------------------------------ what happens

func _pull() -> void:
	if _busy > 0.0:
		return
	_busy = BOOST_S + 1.5
	_boost_amt = BOOST
	_boost_len = BOOST_S
	_boost_t = 0.0
	_lever_k = 1.0
	_row_i = 0
	_row_t = 1.0
	_wren_t = BOOST_S + 1.0
	_glow = 1.0
	play(note("creak", 190.0), -18.0, 1.0, _at)
	say(LINES[_pulls % LINES.size()], 6.0)
	_pulls += 1

func _strike(hh: int) -> void:      # the castle's own hour: the works step on by themselves and the bell counts it
	var count := hh % 12
	if count == 0:
		count = 12
	_strikes = count
	_strike_t = 0.9
	var left := 0.0      # a pull still running: its teeth are not lost, they run on with the hour's
	if _boost_t < _boost_len:
		left = _boost_amt * (1.0 - _ease(_boost_t / _boost_len))
	_boost_amt = HOUR_BOOST + left
	_boost_len = 4.0 + BOOST_S * left / BOOST
	_boost_t = 0.0
	_busy = maxf(_busy, 4.5)
	_wren_t = count * 1.1 + 2.0
	_glow = 1.0
	if not _said_hour:
		_said_hour = true
		say("The hour turns, and every wheel in the room takes one step with it.", 5.0)

func _ring(b: int, hz: float, db: float) -> void:
	if _bells.is_empty():
		play(note("bell", hz), db, 1.0, _at)
		return
	b = clampi(b, 0, _bells.size() - 1)
	_kick[b] = 1.0
	play(note("bell", hz), db, 1.0, _bell_at[b])

func _player(stream: AudioStream, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.bus = &"Effects"
	p.max_distance = 14.0
	p.unit_size = 2.5
	p.position = _at
	add_child(p)
	return p

# ------------------------------------------------------------------ surfaces, and what is in the way

func _mats() -> void:
	brass = plain(Color(0.86, 0.64, 0.28), 0.38, 0.38)
	bronze = plain(Color(0.68, 0.44, 0.23), 0.45, 0.3)
	steel = plain(Color(0.66, 0.63, 0.58), 0.42, 0.25)
	iron = plain(Color(0.22, 0.22, 0.25), 0.62, 0.25)
	blue = plain(Color(0.14, 0.2, 0.36), 0.4, 0.4)
	oak = paint("timber", Color(0.4, 0.26, 0.14), 0.55)
	enamel = StandardMaterial3D.new()
	enamel.albedo_color = Color(0.95, 0.89, 0.74)
	enamel.roughness = 0.5
	enamel.emission_enabled = true
	enamel.emission = Color(1.0, 0.84, 0.56)
	enamel.emission_energy_multiplier = 0.4

func _gather() -> void:
	var back := global_transform.affine_inverse()
	if not hero and not court:
		for wall in ["n", "s", "w", "e"]:
			var wn := piece("n_wall_" + wall)
			if wn is MeshInstance3D and wn.mesh != null:
				var wb: AABB = (back * wn.global_transform) * wn.get_aabb()
				var gap := 0.0
				match wall:
					"n":
						gap = wb.end.z - o.z
					"s":
						gap = o.z + D - wb.position.z
					"w":
						gap = wb.end.x - o.x
					"e":
						gap = o.x + W - wb.position.x
				if absf(gap) < 0.3:
					_in[wall] = gap
	for n in room.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not n.is_visible_in_tree() or is_ancestor_of(n) or n.has_meta("style_part"):
			continue
		var nm := str(n.name)
		if nm.begins_with("n_wall") or nm.begins_with("n_floor") or nm.begins_with("n_ceil") or nm.begins_with("skirt") or nm.begins_with("cornice"):
			continue
		var b: AABB = (back * n.global_transform) * n.get_aabb()
		var thin := minf(b.size.x, minf(b.size.y, b.size.z)) < 0.09
		if thin and (b.size.x > W * 0.6 or b.size.z > D * 0.6):      # a lining (wainscot, a rail, a rug), not a thing
			continue
		_obs.append(b)
	for d in doors():
		if d.has("at"):
			var r: float = d.wide * 0.5 + 0.3
			if d.get("secret", false):      # no door to look at there: the boards run on under it
				_obs.append(AABB(Vector3(d.at.x - r, 1.05, d.at.y - r), Vector3(r * 2.0, d.high, r * 2.0)))
				continue
			_obs.append(AABB(Vector3(d.at.x - r, 0.0, d.at.y - r), Vector3(r * 2.0, d.high + 0.55, r * 2.0)))

## a point on a wall's real face (the walk grid, which the room's size is read from, can run a few centimetres past it)
func _on(wall: String, u: float, y: float, off := 0.0) -> Vector3:
	return on_wall(wall, u, y, off + float(_in.get(wall, 0.0)))

func _free(b: AABB) -> bool:
	for q in _obs:
		if q.intersects(b):
			return false
	return true

static func _span(a: Vector3, b: Vector3) -> AABB:
	return AABB(a.min(b), (a - b).abs())

func _wall_xf(wall: String, u: float) -> Transform3D:      # x along the wall (to your right as you face it), y up, z into the room
	var at := _on(wall, u, 0.0, 0.0)
	match wall:
		"n":
			return Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)), at)
		"s":
			return Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), at)
		"w":
			return Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), at)
	return Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), at)

## the stretches of a wall clear of everything between y0 and y1, `deep` into the room (and of doors, ways in and things
## to use, if the floor under them is to be taken)
func _runs(wall: String, y0: float, y1: float, deep: float, floor_too: bool) -> Array:
	var length := W if wall in ["n", "s"] else D
	var out := []
	var u := 0.3
	var from := -1.0
	while u <= length - 0.3 + 0.001:
		var ok := _free(_span(_on(wall, u - 0.1, y0, 0.02), _on(wall, u + 0.1, y1, deep)))
		if ok and floor_too:
			var p := _on(wall, u, 0.0, 0.3)
			ok = clear(Vector2(p.x, p.z), 0.65)
		if ok and from < 0.0:
			from = u - 0.1
		if not ok and from >= 0.0:
			out.append([from, u - 0.1])
			from = -1.0
		u += 0.2
	if from >= 0.0:
		out.append([from, length - 0.2])
	return out

# ------------------------------------------------------------------ small tools (pieces under a plate)

func _still(i: MeshInstance3D, solid := false) -> MeshInstance3D:
	i.cast_shadow = OFF
	if solid:
		_hard.append(i)
	else:
		_soft.append(i)
	return i

func _moving(i: MeshInstance3D) -> MeshInstance3D:
	i.cast_shadow = OFF
	i.set_meta("sight_skip", true)
	return i

func _pbox(p: Node3D, a: Vector3, b: Vector3, m: Material, solid := false) -> MeshInstance3D:
	return _still(Castle.box(p, a, b, m), solid)

func _prod(p: Node3D, a: Vector3, b: Vector3, r: float, m: Material, sides := 14) -> MeshInstance3D:
	return _still(Castle.rod(p, a, b, r, m, sides))

func _ball(p: Node3D, at: Vector3, r: float, m: Material, squash := Vector3.ONE) -> MeshInstance3D:
	var s_ := SphereMesh.new()
	s_.radius = r
	s_.height = r * 2.0
	s_.radial_segments = 24
	s_.rings = 12
	var i := Castle.part(p, s_, m, at)
	i.scale = squash
	return i

func _disc(p: Node3D, at: Vector3, r: float, thick: float, m: Material) -> MeshInstance3D:      # a round plate facing out of the wall
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = thick
	c.radial_segments = 32
	c.rings = 1
	var i := Castle.part(p, c, m, at)
	i.rotation.x = PI * 0.5
	return i

func _ring_mesh(p: Node3D, at: Vector3, r: float, tube: float, m: Material) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = r - tube
	t.outer_radius = r + tube
	t.rings = 32
	t.ring_segments = 10
	var i := Castle.part(p, t, m, at)
	i.rotation.x = PI * 0.5
	return i

func _one(holder: Node3D, parts: Array) -> void:      # a moving thing's parts drawn as one (per material)
	for i in Castle.merge(holder, parts):
		_moving(i)

# ------------------------------------------------------------------ wheels

## a toothed wheel in the x-y plane, a tooth on +x: n teeth on a pitch circle rp, each `tooth` high above and below it
func _wheel(n: int, rp: float, tooth: float, thick: float, spokes: int, saw := false) -> ArrayMesh:
	var key := "%d %.4f %.4f %.3f %d %s" % [n, rp, tooth, thick, spokes, saw]
	if _cache.has(key):
		return _cache[key]
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var per := 3 if saw else 8
	var cnt := n * per
	var zf := thick * 0.5
	var pts := PackedVector2Array()
	for i in cnt:
		var a := TAU * float(i) / cnt
		var r := rp
		if saw:      # an escape wheel: a long ramp and a sharp drop
			var f := i % per
			r = rp - tooth * (2.4 if f == 0 else (1.3 if f == 1 else 0.0))
		else:
			r = rp - 0.1 * tooth + tooth * clampf(1.5 * cos(n * a), -1.0, 1.0)
		pts.append(Vector2(cos(a), sin(a)) * r)
	var root := rp - tooth * (2.4 if saw else 1.1)
	var hub := maxf(tooth * 2.4, rp * 0.17)
	var rin := root - maxf(tooth * 1.5, rp * 0.09)
	if spokes <= 0 or rin < hub * 1.4:
		spokes = 0
		rin = 0.0
	var f3 := Vector3(0, 0, zf)
	for i in cnt:
		var a := pts[i]
		var b := pts[(i + 1) % cnt]
		var a3 := Vector3(a.x, a.y, 0.0)
		var b3 := Vector3(b.x, b.y, 0.0)
		if rin > 0.0:
			var ia := Vector3(a.x, a.y, 0.0).normalized() * rin
			var ib := Vector3(b.x, b.y, 0.0).normalized() * rin
			Castle._quad(t, ia + f3, a3 + f3, b3 + f3, ib + f3, Vector3.BACK)
			Castle._quad(t, ia - f3, a3 - f3, b3 - f3, ib - f3, Vector3.FORWARD)
			Castle._quad(t, ia + f3, ib + f3, ib - f3, ia - f3, -(ia + ib).normalized())
		else:
			Castle._tri(t, f3, a3 + f3, b3 + f3, Vector3.BACK)
			Castle._tri(t, -f3, a3 - f3, b3 - f3, Vector3.FORWARD)
		var e := b - a
		var on := Vector2(e.y, -e.x).normalized()
		if on.dot(a + b) < 0.0:
			on = -on
		Castle._quad(t, a3 + f3, b3 + f3, b3 - f3, a3 - f3, Vector3(on.x, on.y, 0.0))
	var zs := Vector3(0, 0, zf * 0.7)
	for k in spokes:      # spokes, wider at the hub
		var a := TAU * (k + 0.5) / spokes
		var d := Vector3(cos(a), sin(a), 0.0)
		var q := Vector3(-sin(a), cos(a), 0.0)
		var w1 := maxf(tooth * 1.2, rp * 0.075)
		var w2 := w1 * 0.6
		var p1 := d * hub * 0.7
		var p2 := d * (rin + tooth * 0.4)
		Castle._quad(t, p1 + q * w1 + zs, p2 + q * w2 + zs, p2 - q * w2 + zs, p1 - q * w1 + zs, Vector3.BACK)
		Castle._quad(t, p1 + q * w1 - zs, p2 + q * w2 - zs, p2 - q * w2 - zs, p1 - q * w1 - zs, Vector3.FORWARD)
		Castle._quad(t, p1 + q * w1 + zs, p2 + q * w2 + zs, p2 + q * w2 - zs, p1 + q * w1 - zs, q)
		Castle._quad(t, p1 - q * w1 + zs, p2 - q * w2 + zs, p2 - q * w2 - zs, p1 - q * w1 - zs, -q)
	var zh := Vector3(0, 0, zf * 1.5)
	for k in 24:      # the hub
		var a0 := TAU * k / 24.0
		var a1 := TAU * (k + 1) / 24.0
		var h0 := Vector3(cos(a0), sin(a0), 0.0) * hub
		var h1 := Vector3(cos(a1), sin(a1), 0.0) * hub
		Castle._quad(t, h0 + zh, h1 + zh, h1 - zh, h0 - zh, (h0 + h1).normalized())
		Castle._tri(t, zh, h0 + zh, h1 + zh, Vector3.BACK)
		Castle._tri(t, -zh, h0 - zh, h1 - zh, Vector3.FORWARD)
	var mesh_: ArrayMesh = t.commit()
	_cache[key] = mesh_
	return mesh_

## a wheel of n teeth of module `mod` at `at` on the plate, z out from it. drv: the wheel it meshes with (-1 none; -2-k:
## it rides on wheel k's arbor)
func _gear(p: Node3D, n: int, mod: float, at: Vector2, z: float, thick: float, drv: int, look: Material, spokes: int, mesh_: Mesh = null) -> int:
	var i := MeshInstance3D.new()
	i.mesh = mesh_ if mesh_ != null else _wheel(n, mod * n * 0.5, mod, thick, spokes)
	i.material_override = look
	i.position = Vector3(at.x, at.y, z)
	p.add_child(i)
	_moving(i)
	_g.append(i)
	_gn.append(n)
	_gpar.append(drv)
	_ga.append(0.0)
	_gat.append(at)
	_gphi.append((at - _gat[drv]).angle() if drv >= 0 else 0.0)
	return _g.size() - 1

# ------------------------------------------------------------------ the floor: oak, with an iron grating walkway let in

func _floor() -> void:
	var wall := mat("wall")      # the brick a little bigger and flatter than the plain style's, so a long wall is calm
	wall.set_shader_parameter("scale", 1.3)
	wall.set_shader_parameter("bump", 0.55)
	wall.set_shader_parameter("tint", Color(0.42, 0.33, 0.25))      # and a shade lighter: by day, with the lamps out, brick must not go dim
	wall.set_shader_parameter("tint2", Color(0.25, 0.195, 0.15))
	var ceil_ := mat("ceil")      # the boards overhead a shade lighter, so a tall room's ceiling never drops to black
	ceil_.set_shader_parameter("tint", Color(0.34, 0.265, 0.2))
	ceil_.set_shader_parameter("tint2", Color(0.2, 0.15, 0.11))
	var trim := mat("trim")      # old brass, not new: a cornice next to a lamp must not shout
	trim.set_shader_parameter("tint", Color(0.56, 0.42, 0.2))
	trim.set_shader_parameter("metal", 0.4)
	trim.set_shader_parameter("rough", 0.5)
	var panel := paint("panel", Color(0.4, 0.27, 0.16), 0.55)      # the room's wainscot, if it has one, in oiled oak
	for nm in room.nodes:
		if str(nm).begins_with("wain") and room.nodes[nm] is MeshInstance3D:
			room.nodes[nm].material_override = panel
	var boards := paint("boards", Color(0.41, 0.285, 0.18), 0.5, {"tint2": Color(0.2, 0.13, 0.08), "stain": 0.3, "flip": 0.0 if W >= D else 1.0})
	var any := false
	for n in shell("floor"):
		n.material_override = boards
		any = true
	if not any:
		return
	var grate := paint("grate", Color(0.3, 0.3, 0.33), 0.5, {"metal": 0.35})
	var edge := plain(Color(0.7, 0.52, 0.24), 0.45, 0.4)
	var x_long := W >= D
	var short := D if x_long else W
	var wide := clampf(short * 0.3, 0.7, 1.6)
	var mid := short * 0.5
	for d in doors():      # a door in an end wall sets the walkway's line
		if d.has("at"):
			var across: float = (d.at.y - o.z) if x_long else (d.at.x - o.x)
			var along: float = (d.at.x - o.x) if x_long else (d.at.y - o.z)
			if along < 0.4 or along > (W if x_long else D) - 0.4:
				mid = clampf(across, wide * 0.5 + 0.2, short - wide * 0.5 - 0.2)
				break
	if x_long:
		_strip(grate, edge, 0.14, mid - wide * 0.5, W - 0.14, mid + wide * 0.5)
	else:
		_strip(grate, edge, mid - wide * 0.5, 0.14, mid + wide * 0.5, D - 0.14)
	for d in doors():      # and a spur to each door in a long wall
		if not d.has("at"):
			continue
		var w2: float = minf(d.wide * 0.7, wide)
		if x_long and (absf(d.at.y - o.z) < 0.3 or absf(d.at.y - o.z - D) < 0.3):
			var x: float = d.at.x - o.x
			if d.at.y - o.z < mid:
				_strip(grate, edge, x - w2 * 0.5, 0.14, x + w2 * 0.5, mid - wide * 0.5)
			else:
				_strip(grate, edge, x - w2 * 0.5, mid + wide * 0.5, x + w2 * 0.5, D - 0.14)
		elif not x_long and (absf(d.at.x - o.x) < 0.3 or absf(d.at.x - o.x - W) < 0.3):
			var z: float = d.at.y - o.z
			if d.at.x - o.x < mid:
				_strip(grate, edge, 0.14, z - w2 * 0.5, mid - wide * 0.5, z + w2 * 0.5)
			else:
				_strip(grate, edge, mid + wide * 0.5, z - w2 * 0.5, W - 0.14, z + w2 * 0.5)

func _strip(grate: Material, edge: Material, x0: float, z0: float, x1: float, z1: float) -> void:
	if x1 - x0 < 0.2 or z1 - z0 < 0.2:
		return
	_strips.append([o.x + x0, o.z + z0, o.x + x1, o.z + z1])
	var nx := maxi(1, int(ceil((x1 - x0) / 7.9)))      # in lengths, so a long walkway is not one draw the size of the room
	var nz := maxi(1, int(ceil((z1 - z0) / 7.9)))
	for i in nx:
		for j in nz:
			var a := Vector3(lerpf(x0, x1, float(i) / nx), -0.004, lerpf(z0, z1, float(j) / nz))
			var b := Vector3(lerpf(x0, x1, float(i + 1) / nx), 0.007, lerpf(z0, z1, float(j + 1) / nz))
			_pbox(self, o + a, o + b, grate)
	var long_x := x1 - x0 >= z1 - z0
	for s_ in [0, 1]:      # a brass kerb down each side
		if long_x:
			var z := z0 - 0.035 if s_ == 0 else z1
			_pbox(self, o + Vector3(x0, 0.0, z), o + Vector3(x1, 0.02, z + 0.035), edge)
		else:
			var x := x0 - 0.035 if s_ == 0 else x1
			_pbox(self, o + Vector3(x, 0.0, z0), o + Vector3(x + 0.035, 0.02, z1), edge)

# ------------------------------------------------------------------ where the works go

func _plan() -> bool:
	var big := W * D >= 60.0
	var best := []
	var best_score := 0.0
	for wall in ["n", "s", "w", "e"]:
		var modes := []
		if H >= 3.6:
			modes.append([2.35, minf(H - 0.3, 5.15), false])
		elif H >= 2.85:      # a low room: a small movement over your head
			modes.append([1.9, H - 0.2, false])
		if H >= 4.4:
			modes.append([2.9, minf(H - 0.3, 5.7), false])
		if H >= 7.0:      # a hall as high as a house: the works are sized to it
			modes.append([2.6, minf(H - 1.5, 6.9), false])
		if big and H >= 2.9:
			modes.append([1.2, minf(H - 0.35, 3.8), true])
		for md in modes:
			var ya: float = md[0]
			var yb: float = md[1]
			var low: bool = md[2]
			if yb - ya < 0.85:
				continue
			for run in _runs(wall, 0.74 if low else ya, yb, 0.56, low):
				var len_: float = minf(run[1] - run[0], 9.4 if yb - ya > 3.4 else 6.6)
				if len_ < 1.5:
					continue
				var score: float = minf((yb - ya) / 2.3, len_ / 4.95) + 0.02 * len_ + (0.0 if low else 0.03)
				if score > best_score:
					best_score = score
					var c: float = (run[0] + run[1]) * 0.5
					best = [wall, c - len_ * 0.5, c + len_ * 0.5, ya, yb, low]
	if best.is_empty():
		return false
	var bw: String = best[0]
	_mode = "%s wall %.1f-%.1f m, %.2f-%.2f up%s" % [bw, best[1], best[2], best[3], best[4], ", at eye height" if best[5] else ""]
	var p := Node3D.new()
	p.name = "works"
	p.transform = _wall_xf(bw, (best[1] + best[2]) * 0.5)
	add_child(p)
	if best[5]:      # at eye height: nobody walks into the wheels
		var u: float = best[1] + 0.3
		while u < best[2] - 0.25:
			var q := _on(bw, u, 0.0, 0.3)
			block_rect(q.x, q.z, 0.3, 0.3, 0.15)
			u += 0.5
	_rmax = 1.8 if best[4] - best[3] > 3.4 else 1.25
	_build(p, best[2] - best[1], best[3], best[4], best[5], 0.78 if best[5] else (1.05 if big else (1.55 if best[3] > 2.0 else 1.8)))
	_obs.append(_span(_on(bw, best[1], best[3] - 0.2, 0.0), _on(bw, best[2], H, 0.7)))      # (the iron frame keeps off it)
	return true

## a room with no walls of its own to hang them on (a web room, a court): the works on an oak board on the floor
func _stand() -> bool:
	var g: Dictionary = room.data.grid
	var sp := Vector2(room.data.spawn.x, room.data.spawn.z)
	var best := Vector2.ZERO
	var best_score := -1.0
	var x: float = g.x0 + 0.6
	while x < g.x0 + W - 0.6:
		var z: float = g.z0 + 0.6
		while z < g.z0 + D - 0.6:
			var at := Vector2(x, z)
			var ring := true      # open floor all round it, or at least beside it with nothing standing in the way
			for k in 8:
				var q := at + Vector2.RIGHT.rotated(TAU * k / 8.0) * 0.8
				ring = ring and open(q.x, q.y)
			var cross := open(x + 0.5, z) and open(x - 0.5, z) and open(x, z + 0.5) and open(x, z - 0.5)
			if open(x, z) and clear(at, 1.0) and (ring or (cross and _free(AABB(Vector3(x - 0.9, 0.1, z - 0.9), Vector3(1.8, 2.3, 1.8))))):
				var edge := 0.0      # the further into a corner the better: count the closed cells round it
				for k in 8:
					var q := at + Vector2.RIGHT.rotated(TAU * k / 8.0) * 1.4
					if not open(q.x, q.y):
						edge += 1.0
				var score := edge - absf(at.distance_to(sp) - 4.0) * 0.3
				if score > best_score:
					best_score = score
					best = at
			z += 0.5
		x += 0.5
	if best_score < 0.0:
		return false
	if not block_round(best.x, best.y, 0.45, 0.1):
		return false
	var p := Node3D.new()
	p.name = "works"
	var to := (sp - best).normalized()
	p.position = Vector3(best.x, 0.0, best.y) - Vector3(to.x, 0.0, to.y) * 0.12
	p.rotation.y = atan2(to.x, to.y)
	add_child(p)
	_pbox(p, Vector3(-0.8, 0.7, -0.07), Vector3(0.8, 2.36, 0.0), oak, true)
	_pbox(p, Vector3(-0.74, 0.0, -0.09), Vector3(-0.64, 0.7, 0.02), oak, true)
	_pbox(p, Vector3(0.64, 0.0, -0.09), Vector3(0.74, 0.7, 0.02), oak, true)
	_pbox(p, Vector3(-0.8, 0.0, -0.3), Vector3(0.8, 0.07, 0.3), iron, true)
	_build(p, 1.5, 0.9, 2.3, true, 0.5)
	return true

# ------------------------------------------------------------------ the works on a wall

## on plate p (x along the wall, y the height above the floor, z out of the wall): pw wide, between ya and yb
func _build(p: Node3D, pw: float, ya: float, yb: float, low: bool, bob_y: float) -> void:
	var band := yb - ya
	var nb := 5 if pw >= 2.4 else 3
	var bh := clampf(minf(pw * 0.085, band * 0.16), 0.13, 0.34)      # the biggest bell's height
	var row := nb * bh * 1.25 + 0.25
	var r_full := minf((band - 0.06) / 2.3, _rmax)
	var side := pw - 4.95 * r_full >= row      # a low band: the bells hang beside the train, not over it
	var yg := yb if side else yb - bh - 0.24
	var tw := pw - (row if side else 0.0)
	var r_band := minf((yg - ya - 0.04) / 2.3, _rmax)
	var ext := tw >= 6.3 * r_band
	var r0 := clampf(minf(r_band, tw / (6.3 if ext else 4.95)), 0.16, _rmax)
	var m := r0 / 24.0
	var th := clampf(m * 1.7, 0.03, 0.07)
	var z0 := 0.26
	var right := (94.7 if ext else 61.9)      # the train's reach either side of the great wheel, in modules
	var mid := (row * 0.5 if side else 0.0)
	var c0 := Vector2(mid - m * (right - 53.2) * 0.5, ya + (yg - ya) * 0.5 - 2.0 * m)
	_at = p.transform * Vector3(c0.x, c0.y, 0.3)
	# the going train
	var g0 := _gear(p, 48, m, c0, z0, th, -1, brass, 6)
	_g[g0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON      # the one wheel the lamp throws shadows from
	var l1 := _gear(p, 30, m, c0 + Vector2(-36.65, 13.34) * m, z0, th, g0, bronze, 5)
	var r1 := _gear(p, 16, m, c0 + Vector2(27.71, 16.0) * m, z0, th, g0, steel, 0)
	var last := r1
	var r2_at := c0 + Vector2(45.33, 1.22) * m
	if ext:
		var x1 := _gear(p, 26, m, c0 + Vector2(44.91, 3.95) * m, z0, th, r1, brass, 5)
		last = _gear(p, 14, m, c0 + Vector2(61.29, 15.42) * m, z0, th, x1, steel, 0)
		r2_at = c0 + Vector2(78.14, 1.28) * m
	var r2 := _gear(p, 30, m, r2_at, z0, th, last, bronze, 5)
	var ze := z0 + th * 0.5 + 0.02 + th * 0.3
	_gear(p, 15, m, r2_at, ze, th * 0.6, -2 - r2, brass, 5, _wheel(15, 11.0 * m, m * 1.3, th * 0.6, 5, true))
	# iron behind it: a strap through the great wheel's arbor, a stay to each of the others, the arbors themselves
	_pbox(p, Vector3(c0.x - 53.0 * m, c0.y - 0.035, 0.0), Vector3(c0.x + right * m, c0.y + 0.035, 0.022), iron)
	for k in range(g0, _g.size()):
		if _gpar[k] <= -2:
			continue
		var at := _gat[k]
		if k != g0:
			_pbox(p, Vector3(at.x - 0.026, minf(at.y, c0.y), 0.0), Vector3(at.x + 0.026, maxf(at.y, c0.y), 0.02), iron)
		_prod(p, Vector3(at.x, at.y, 0.0), Vector3(at.x, at.y, z0 + th * (1.6 if k == r2 else 1.0) + (0.05 if k == r2 else 0.0)), maxf(0.011, 1.0 * m), brass)
		_still(_disc(p, Vector3(at.x, at.y, 0.014), maxf(0.03, 2.6 * m), 0.028, iron))
	# the lamp behind the great wheel, off its middle so the spokes cross it one at a time
	var la := c0 + Vector2.RIGHT.rotated(deg_to_rad(215.0)) * r0 * 0.56
	var rg := clampf(0.09 * r0, 0.035, 0.065)
	_prod(p, Vector3(la.x, la.y - rg * 1.6, 0.0), Vector3(la.x, la.y - rg * 1.6, 0.11), 0.01, brass)
	_still(Castle.part(p, Castle.lathe([Vector2(0.0, 0.0), Vector2(rg * 0.9, 0.0), Vector2(rg * 1.1, rg * 0.5), Vector2(rg * 0.7, rg * 0.7)], 20), brass, Vector3(la.x, la.y - rg * 1.75, 0.11)))
	var globe := _ball(p, Vector3(la.x, la.y, 0.11), rg, glowing(Color(1.0, 0.86, 0.6), 1.0))
	_moving(globe)
	_lamp_a_e = 2.3
	_lamp_a = lamp(p.transform * Vector3(la.x, la.y, 0.11), Color(1.0, 0.8, 0.5), _lamp_a_e, clampf(maxf(W, D) * 0.55, 4.5, 9.0), false, true)
	_lamp_a.shadow_bias = 0.04
	# the dial rides the 30-wheel's arbor and tells the castle's hour
	var dc := _gat[l1]
	var rd := 12.4 * m
	var zd := z0 + th * 0.5 + 0.035
	_moving(_disc(p, Vector3(dc.x, dc.y, zd), rd, 0.016, enamel))
	_still(_ring_mesh(p, Vector3(dc.x, dc.y, zd + 0.004), rd, maxf(0.012, 0.75 * m), brass))
	for k in 12:
		var a := TAU * k / 12.0
		var long_ := k % 3 == 0
		var bm := BoxMesh.new()
		bm.size = Vector3(rd * (0.07 if long_ else 0.045), rd * (0.2 if long_ else 0.13), 0.006)
		var tk := Castle.part(p, bm, blue, Vector3(dc.x + sin(a) * rd * 0.8, dc.y + cos(a) * rd * 0.8, zd + 0.011))
		tk.rotation.z = -a
		_still(tk)
	_hand_h = _hand(p, Vector3(dc.x, dc.y, zd + 0.02), rd * 0.52, rd * 0.085)
	_hand_m = _hand(p, Vector3(dc.x, dc.y, zd + 0.032), rd * 0.8, rd * 0.055)
	_still(_disc(p, Vector3(dc.x, dc.y, zd + 0.03), rd * 0.09, 0.03, brass))
	_lamp_b_e = 0.4
	_lamp_b = lamp(p.transform * Vector3(dc.x, dc.y, zd + 0.3), Color(1.0, 0.86, 0.62), _lamp_b_e, clampf(rd * 9.0, 2.2, 5.0), false, false)
	# the escapement: an anchor over the escape wheel, and the pendulum it lets swing
	var pv := r2_at + Vector2(0.0, 13.4 * m)
	var rbob := clampf(5.0 * m, 0.05, 0.17)
	var by := c0.y - 20.0 * m      # the bob's height: as low as there is room for
	for yt: float in [bob_y, bob_y + 0.4, bob_y + 0.8, bob_y + 1.2]:
		if yt + rbob < by and _free(p.transform * AABB(Vector3(pv.x - 0.32, yt - rbob, 0.03), Vector3(0.64, pv.y - yt - 16.0 * m, 0.42))):
			by = yt + rbob
			break
	var len_ := pv.y - by
	_pend = Node3D.new()
	_pend.position = Vector3(pv.x, pv.y, ze + 0.035)
	p.add_child(_pend)
	_pend_amp = clampf(0.17 / len_, 0.045, 0.13)
	var bits := []
	bits.append(Castle.rod(_pend, Vector3.ZERO, Vector3(0, -len_, 0), maxf(0.007, 0.32 * m), steel, 10))
	for sx: float in [-1.0, 1.0]:      # the anchor's two arms and their pallets
		var tip := Vector3(sx * 8.6 * m, -5.4 * m, 0.0)
		bits.append(_bar(_pend, Vector3.ZERO, tip, 1.5 * m, th * 0.5, steel))
		bits.append(_bar(_pend, tip, tip + Vector3(-sx * 2.2 * m, -2.6 * m, 0.0), 1.3 * m, th * 0.5, steel))
	bits.append(_ball(_pend, Vector3(0, -len_, 0), rbob, brass, Vector3(1.0, 1.0, 0.32)))
	bits.append(_ball(_pend, Vector3.ZERO, maxf(0.016, 1.4 * m), brass))
	_one(_pend, bits)
	_still(_disc(p, Vector3(pv.x, pv.y, 0.014), maxf(0.026, 2.0 * m), 0.028, iron))
	_prod(p, Vector3(pv.x, pv.y, 0.0), Vector3(pv.x, pv.y, ze + 0.03), maxf(0.009, 0.7 * m), brass)
	# the wren's house, low on the left under the dial
	var hx := c0.x - 45.2 * m
	var hy := c0.y - 25.0 * m
	var hw := 12.0 * m
	var hd := clampf(8.0 * m, 0.13, 0.22)
	_still(Castle.soft_box(p, Vector3(hx - hw * 0.5, hy, 0.0), Vector3(hx + hw * 0.5, hy + hw, hd), minf(0.02, hw * 0.08), oak))
	for sx: float in [-1.0, 1.0]:      # a copper roof
		_still(_bar(p, Vector3(hx + sx * hw * 0.62, hy + hw - 0.5 * m, hd * 0.5 + 0.01), Vector3(hx, hy + hw + 4.2 * m, hd * 0.5 + 0.01), 0.9 * m, hd + 0.05, bronze))
	_pbox(p, Vector3(hx - 2.7 * m, hy + 1.6 * m, hd - 0.004), Vector3(hx + 2.7 * m, hy + 8.6 * m, hd + 0.004), plain(Color(0.1, 0.065, 0.05), 0.9))
	_hatch = Node3D.new()
	_hatch.position = Vector3(hx - 2.7 * m, hy + 5.1 * m, hd + 0.01)
	p.add_child(_hatch)
	_moving(Castle.box(_hatch, Vector3(0.0, -3.5 * m, -0.006), Vector3(5.4 * m, 3.5 * m, 0.006), brass))
	_wren = Node3D.new()
	_wren_z = hd - 5.0 * m
	_wren_out = 10.5 * m
	_wren.position = Vector3(hx, hy + 4.4 * m, _wren_z)
	p.add_child(_wren)
	var rb := 1.9 * m
	var copper := plain(Color(0.8, 0.5, 0.26), 0.42, 0.4)
	var bird := []
	bird.append(_ball(_wren, Vector3.ZERO, rb, copper, Vector3(0.9, 0.85, 1.25)))
	bird.append(_ball(_wren, Vector3(0, rb * 0.62, rb * 0.82), rb * 0.6, copper))
	var beak := CylinderMesh.new()
	beak.top_radius = 0.0
	beak.bottom_radius = rb * 0.16
	beak.height = rb * 0.6
	beak.radial_segments = 12
	var bk := Castle.part(_wren, beak, copper, Vector3(0, rb * 0.6, rb * 1.6))
	bk.rotation.x = PI * 0.5
	bird.append(bk)
	bird.append(_bar(_wren, Vector3(0, rb * 0.3, -rb * 0.9), Vector3(0, rb * 1.45, -rb * 1.75), rb * 0.55, rb * 0.16, copper))      # the cocked tail
	bird.append(Castle.rod(_wren, Vector3(0, -rb * 0.8, 0), Vector3(0, -rb * 0.8, -rb * 5.0), rb * 0.12, copper, 8))
	bird.append(Castle.rod(_wren, Vector3(0, -rb * 0.8, 0), Vector3(0, -rb * 0.2, 0), rb * 0.1, copper, 8))
	_one(_wren, bird)
	# the lever, between the house and the great wheel
	var lx := c0.x - 31.0 * m
	var ly := c0.y - 21.5 * m
	var ll := clampf(14.0 * m, 0.24, 0.42)
	_pbox(p, Vector3(lx - 0.05, ly - 0.09, 0.0), Vector3(lx + 0.05, ly + 0.09, 0.05), iron)
	_lever = Node3D.new()
	_lever.position = Vector3(lx, ly, 0.05)
	p.add_child(_lever)
	_one(_lever, [Castle.rod(_lever, Vector3.ZERO, Vector3(0, 0, ll), 0.014, brass, 12), _ball(_lever, Vector3(0, 0, ll), 0.034, brass), _ball(_lever, Vector3.ZERO, 0.03, brass)])
	_lever.set_meta("grip", Vector3(0, 0, ll))
	_lever.basis = Basis(Vector3.RIGHT, -0.6)
	if not low and ly > 1.75:      # too high to reach: a brass chain down from the lever's end to your hand
		var tip := Vector3(lx, ly + ll * sin(0.6), 0.05 + ll * cos(0.6))
		var drop := tip.y - 1.42
		_chain = Node3D.new()
		_chain.position = tip
		_chain_y = tip.y
		p.add_child(_chain)
		var ring := _ring_mesh(_chain, Vector3(0, -drop - 0.045, 0), 0.045, 0.009, brass)
		_one(_chain, [Castle.rod(_chain, Vector3.ZERO, Vector3(0, -drop, 0), 0.006, brass, 8), ring])
		_chain.set_meta("grip", Vector3(0, -drop - 0.045, 0))
		_chain_pull = ll * 0.95
		_lever.set_meta("no_touch", true)      # the lever still tips; the chain is what you take hold of
	# the bells: a row on an oak headstock, the smallest on the left
	var bx := (-pw * 0.5 + row * 0.5) if side else c0.x + (right - 53.2) * 0.5 * m
	var sp := bh * 1.25
	var top := yb - 0.1
	_pbox(p, Vector3(bx - sp * nb * 0.5 - 0.04, top, 0.3), Vector3(bx + sp * nb * 0.5 + 0.04, top + 0.075, 0.42), oak)
	for sx: float in [-1.0, 1.0]:
		var ex := bx + sx * (sp * nb * 0.5 - 0.02)
		_pbox(p, Vector3(ex - 0.02, top + 0.012, 0.0), Vector3(ex + 0.02, top + 0.06, 0.3), iron)
		_still(_bar(p, Vector3(ex, top - 0.2, 0.01), Vector3(ex, top + 0.02, 0.3), 0.03, 0.03, iron))
	for k in nb:
		var h := bh * (1.0 - 0.085 * (nb - 1 - k))
		_bell(p, Vector3(bx + (k - (nb - 1) * 0.5) * sp, top, 0.36), h)

func _hand(p: Node3D, at: Vector3, long_: float, wide: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	_moving(Castle.box(n, Vector3(-wide * 0.5, -long_ * 0.16, -0.004), Vector3(wide * 0.5, long_, 0.004), blue))
	return n

## a flat bar from a to b (any lean): `wide` across it in the plate's plane, `high` out from the plate
func _bar(p: Node3D, a: Vector3, b: Vector3, wide: float, high: float, m: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = Vector3(wide, high, a.distance_to(b))
	var i := Castle.part(p, bm, m, (a + b) * 0.5)
	var d := (b - a).normalized()
	i.basis = Basis.looking_at(d, Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP)
	i.cast_shadow = OFF
	return i

## a bell h high hanging from `at` (its own node, so it can swing when it is struck)
func _bell(p: Node3D, at: Vector3, h: float) -> void:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	var r := h * 0.46
	var y := -h - h * 0.14
	var prof := [Vector2(0.0, y + h * 0.1), Vector2(r * 0.84, y + h * 0.1), Vector2(r * 0.93, y), Vector2(r, y + h * 0.035), Vector2(r * 0.86, y + h * 0.2),
		Vector2(r * 0.66, y + h * 0.48), Vector2(r * 0.56, y + h * 0.74), Vector2(r * 0.47, y + h * 0.9), Vector2(r * 0.28, y + h * 0.985), Vector2(0.0, y + h)]
	var parts := [Castle.part(n, Castle.lathe(prof, 28), brass)]
	parts.append(Castle.rod(n, Vector3(0, y + h, 0), Vector3.ZERO, h * 0.045, brass, 10))
	parts.append(_ball(n, Vector3(0, y - h * 0.03, 0), h * 0.085, brass))
	_one(n, parts)
	_bells.append(n)
	_bell_at.append(p.transform * (at + Vector3(0, y * 0.5, 0)))
	_kick.append(0.0)

# ------------------------------------------------------------------ the train under the ceiling

func _ceiling(alone: bool) -> void:
	if court:
		return
	var x_long := W >= D
	var long_ := W if x_long else D
	var short := D if x_long else W
	var rb := minf(clampf(minf(short * 0.2, long_ / 9.0), 0.3, 2.0), short * 0.5 - 0.3)      # sized to the room, and small enough for four in a row
	var m := rb / 20.0
	var th := clampf(m * 1.3, 0.035, 0.09)
	var teeth := [40, 20, 32, 16]
	var most := clampi(int(long_ / 2.0), 3, 9)
	var best := []      # [drop, [ [n, Vector2(long, lat)] ... ]]
	for drop: float in ([0.3, 0.5, 0.75] if H >= 3.2 else [0.28, 0.4]):
		for lat: float in [0.5, 0.32, 0.68, 0.22, 0.78]:
			var chain := []
			var at := Vector2(0.4 + rb + m, short * lat)
			var up := true
			for k in most:
				var n: int = teeth[k % 4]
				var r := m * n * 0.5
				if k > 0:
					var d: float = m * (n + teeth[(k - 1) % 4]) * 0.5
					var ang := 0.5 if up else -0.5
					var nxt: Vector2 = at + Vector2(cos(ang), sin(ang)) * d
					if nxt.y - r - m < 0.25 or nxt.y + r + m > short - 0.25:
						nxt = at + Vector2(cos(ang), -sin(ang)) * d
						if nxt.y - r - m < 0.25 or nxt.y + r + m > short - 0.25:
							nxt = at + Vector2(d, 0.0)
					else:
						up = not up
					at = nxt
				if at.x + r + m > long_ - 0.4:
					break
				chain.append([n, at])
			if chain.is_empty():
				continue
			var slack: float = (long_ - 0.4 - (chain[-1][1].x + m * chain[-1][0] * 0.5 + m)) * 0.5      # centred along the room
			var run := []
			var longest := []
			for e in chain:
				e[1] = e[1] + Vector2(slack, 0.0)
				var c: Vector2 = e[1]
				var r: float = m * e[0] * 0.5 + m
				var w3 := o + (Vector3(c.x, H - drop, c.y) if x_long else Vector3(c.y, H - drop, c.x))
				if _free(AABB(w3 - Vector3(r, th, r), Vector3(r * 2.0, th * 2.0, r * 2.0))):
					run.append(e)
					if run.size() > longest.size():
						longest = run.duplicate()
				else:
					run = []
			if longest.size() > (best[1].size() if not best.is_empty() else 0):
				best = [drop, longest]
	if best.is_empty():
		if not alone:
			return
		best = [0.3 if H >= 3.2 else 0.28, [[32, Vector2(long_ * 0.5, short * 0.5)]]]      # (nothing reads as clear: one wheel in the middle all the same, so the room has its lamp and its chain)
	var dr: float = best[0]
	var p := Node3D.new()      # x and y the floor's x and z, z down from the wheels
	p.name = "ceiling_train"
	p.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), o + Vector3(0, H - dr, 0))
	add_child(p)
	var looks := [brass, bronze, steel, bronze]
	var prev := -1
	var first := _g.size()
	_ceil_first = first
	_ceil_m = m
	for k in best[1].size():
		var n: int = best[1][k][0]
		var c: Vector2 = best[1][k][1]
		var at := c if x_long else Vector2(c.y, c.x)
		prev = _gear(p, n, m, at, 0.0, th, prev, looks[teeth.find(n)], (6 if n >= 32 else (5 if n >= 20 else 0)))
		_prod(p, Vector3(at.x, at.y, -dr), Vector3(at.x, at.y, th * 0.9), maxf(0.014, 0.9 * m), iron)
	if not alone:
		# a tall room is dark up there: a gas globe under the hub of two of the big wheels, which light them from below
		var want := [0.3, 0.7]
		for w in want:
			var pick := -1
			for k in range(first, _g.size()):
				if _gn[k] >= 32 and not _g[k].has_meta("globe"):
					var along: float = (_gat[k].x if x_long else _gat[k].y) / long_
					if pick < 0 or absf(along - w) < absf((_gat[pick].x if x_long else _gat[pick].y) / long_ - w):
						pick = k
			if pick < 0 or H < 3.4:
				break
			_g[pick].set_meta("globe", true)
			var c: Vector2 = _gat[pick]
			var rg := clampf(rb * 0.11, 0.06, 0.15)
			_prod(p, Vector3(c.x, c.y, th), Vector3(c.x, c.y, th + 0.2), 0.012, brass)
			_moving(_ball(p, Vector3(c.x, c.y, th + 0.2 + rg), rg, glowing(Color(1.0, 0.86, 0.6), 1.0)))
			var l := lamp(p.transform * Vector3(c.x, c.y, th + 0.2 + rg), Color(1.0, 0.8, 0.52), clampf(H * 0.24, 0.9, 1.9), clampf(H * 1.15, 5.0, 11.0), false, false)
			_gas.append(l)
			_gas_e.append(l.light_energy)
		return
	# a small room with no wall for the works: the lamp, the bells and the chain hang from the ceiling train instead
	var big := first
	for k in range(first, _g.size()):
		if _gn[k] > _gn[big] or (_gn[k] == _gn[big] and _gat[k].distance_to(Vector2(W, D) * 0.5) < _gat[big].distance_to(Vector2(W, D) * 0.5)):
			big = k
	var c0 := _gat[big]
	var r0: float = m * _gn[big] * 0.5
	_at = o + Vector3(c0.x, H - dr, c0.y)
	_g[big].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var la := c0 + Vector2.RIGHT.rotated(deg_to_rad(215.0)) * r0 * 0.56
	var lz := -dr + 0.1
	_prod(p, Vector3(la.x, la.y, -dr), Vector3(la.x, la.y, lz - 0.04), 0.008, brass)
	_moving(_ball(p, Vector3(la.x, la.y, lz), 0.042, glowing(Color(1.0, 0.86, 0.6), 1.0)))
	_lamp_a_e = 1.05
	_lamp_a = lamp(p.transform * Vector3(la.x, la.y, lz), Color(1.0, 0.8, 0.5), _lamp_a_e, clampf(maxf(W, D) * 0.9, 4.0, 7.0), false, true)
	_lamp_a.shadow_bias = 0.04
	# three bells on a little headstock, and the chain, wherever by the train there is air for them and floor under the chain
	var spots := []
	for k in range(first, _g.size()):
		var r: float = m * _gn[k] * 0.5 + m + 0.2
		for a in 8:
			spots.append(_gat[k] + Vector2.RIGHT.rotated(TAU * a / 8.0 + 0.4) * r)
	var bells_done := false
	for q: Vector2 in spots:
		if q.x < 0.5 or q.y < 0.5 or q.x > W - 0.5 or q.y > D - 0.5:
			continue
		var near := false
		for k in range(first, _g.size()):
			if _gat[k].distance_to(q) < m * _gn[k] * 0.5 + m + 0.12:
				near = true
		if near:
			continue
		var w3 := o + Vector3(q.x, 0.0, q.y)
		if not bells_done and _free(AABB(w3 + Vector3(-0.32, H - 0.4, -0.12), Vector3(0.64, 0.4, 0.24))):
			bells_done = true
			var hp := Node3D.new()
			hp.position = w3 + Vector3(0, H, 0)
			add_child(hp)
			_pbox(hp, Vector3(-0.3, -0.1, -0.04), Vector3(0.3, -0.04, 0.04), oak)
			for sx: float in [-1.0, 1.0]:
				_prod(hp, Vector3(sx * 0.26, 0.0, 0.0), Vector3(sx * 0.26, -0.05, 0.0), 0.012, iron)
			for k in 3:
				_bell(hp, Vector3((k - 1) * 0.2, -0.1, 0.0), 0.15 * (1.0 - 0.085 * (2 - k)))
		elif _chain == null and _chain_ok(w3):
			_hang_chain(w3)
		if bells_done and _chain != null:
			break
	if _chain == null:      # nowhere by the wheels: the nearest open floor to them, anywhere in the room
		var spot := Vector3.ZERO
		var spot_d := 1e9
		var x := 0.4
		while x < W - 0.3:
			var z := 0.4
			while z < D - 0.3:
				var w3 := o + Vector3(x, 0.0, z)
				var dd := Vector2(x, z).distance_to(c0)
				if dd < spot_d and _chain_ok(w3):
					spot_d = dd
					spot = w3
				elif dd + 100.0 < spot_d and _chain_ok(w3, false):      # (second best: floor to stand on, whatever the air above seems to hold)
					spot_d = dd + 100.0
					spot = w3
				z += 0.3
			x += 0.3
		if spot_d < 1e8:
			_hang_chain(spot)

func _chain_ok(w3: Vector3, strict := true) -> bool:
	for k in range(_ceil_first, _g.size()):      # not down through a wheel
		if _gat[k].distance_to(Vector2(w3.x - o.x, w3.z - o.z)) < _ceil_m * (_gn[k] * 0.5 + 1.0) + 0.07:
			return false
	return open(w3.x, w3.z) and clear(Vector2(w3.x, w3.z), 0.12) and (not strict or _free(AABB(w3 + Vector3(-0.08, 1.3, -0.08), Vector3(0.16, H - 1.32, 0.16))))

func _hang_chain(w3: Vector3) -> void:
	_chain = Node3D.new()
	_chain.position = w3 + Vector3(0, H, 0)
	_chain_y = H
	add_child(_chain)
	var dropc := H - 1.5
	var ring := _ring_mesh(_chain, Vector3(0, -dropc - 0.045, 0), 0.045, 0.009, brass)
	_one(_chain, [Castle.rod(_chain, Vector3.ZERO, Vector3(0, -dropc, 0), 0.006, brass, 8), ring])
	_chain.set_meta("grip", Vector3(0, -dropc - 0.045, 0))

# ------------------------------------------------------------------ the iron frame of a long room

## riveted iron posts up the long walls, a quarter-round knee at the head of each, and a girder across the room on every
## pair: a works is built like a bridge. Only where a wall is clear, and only in a room long enough to have bays.
func _frame() -> void:
	var x_long := W >= D
	var long_ := W if x_long else D
	var short := D if x_long else W
	if long_ < 8.0 or H < 3.2:
		return
	var n := maxi(2, roundi(long_ / 3.6))
	var deep := 0.16
	var rr := minf(0.8, short * 0.2)
	var rivet := SphereMesh.new()
	rivet.radius = 0.018
	rivet.height = 0.03
	rivet.radial_segments = 10
	rivet.rings = 5
	for k in n:
		var u := long_ * (k + 0.5) / n
		var feet := 0
		for side in 2:
			var wall := ("n" if side == 0 else "s") if x_long else ("w" if side == 0 else "e")
			if not _free(_span(_on(wall, u - 0.09, 0.7, 0.0), _on(wall, u + 0.09, H - 0.2, 0.12))):
				continue
			feet += 1
			_pbox(self, _on(wall, u - 0.07, 0.0, 0.0), _on(wall, u + 0.07, H - deep, 0.09), iron)
			_pbox(self, _on(wall, u - 0.1, 0.0, 0.0), _on(wall, u + 0.1, 0.24, 0.125), iron)
			var pts := PackedVector3Array()
			for j in 9:
				var t := PI * 0.5 * j / 8.0
				pts.append(_on(wall, u, H - deep - rr + sin(t) * rr - 0.03, 0.08 + (1.0 - cos(t)) * rr))
			_still(Castle.part(self, Castle.tube(pts, 0.03, 10), iron))
			var y := 0.5
			while y < H - 0.5:
				_still(Castle.part(self, rivet, brass, _on(wall, u, y, 0.094)))
				y += 0.7
		if feet == 0:
			continue
		var a := _on("n" if x_long else "w", u - 0.06, H - deep, 0.0)
		var b := _on("s" if x_long else "e", u + 0.06, H - 0.015, 0.0)
		if _free(_span(a, b)):
			_pbox(self, a, b, iron)

# ------------------------------------------------------------------ a room's own things

func _touches() -> void:
	match room.id:
		"hall-of-hours":      # the great clock keeps the castle's hour, and its pendulum swings with the others
			var boss := _box_of("dialboss")
			if boss.size != Vector3.ZERO:
				_claim("hand", boss.get_center(), "hour")
				_claim("hand2", boss.get_center(), "minute")
			var rod := _box_of("gc_rod")
			if rod.size != Vector3.ZERO:
				var top := Vector3(rod.position.x + 0.02, rod.end.y, rod.get_center().z)
				_claim("gc_rod", top, "swing")
				_claim("gc_bob", top, "swing")
		"bell-gallery":      # the hour is counted on the gallery's own great bell too: it rocks on its yoke
			var yoke := _box_of("bellyoke3")
			if yoke.size != Vector3.ZERO:
				for nm in ["bell3", "bellrim3", "bellclapper3", "bellcrown3"]:
					_claim(nm, yoke.get_center(), "toll")

func _box_of(nm: String) -> AABB:
	var n := piece(nm)
	if n == null or not (n is MeshInstance3D) or n.mesh == null:
		return AABB()
	return n.global_transform * n.get_aabb()

func _claim(nm: String, pivot: Vector3, kind: String) -> void:
	var n := piece(nm)
	if n == null or not (n is MeshInstance3D) or n.mesh == null:
		return
	var c: Vector3 = (n.global_transform * n.get_aabb()).get_center()
	var base := atan2(c.y - pivot.y, c.x - pivot.x)      # which way it points on the wall now
	if kind == "swing":
		base = atan2(c.x - pivot.x, pivot.y - c.y) if nm == "gc_bob" else 0.0
	_turn.append([n, n.global_transform, pivot, kind, base])
	if kind == "swing" and _turn.size() >= 2 and _turn[-2][3] == "swing":      # the rod leans with its bob
		_turn[-2][4] = base
	n.set_meta("sight_skip", true)

func _turn_one(e: Array, h: float, swing: float) -> void:
	var n: Node3D = e[0]
	if not is_instance_valid(n):
		return
	var ang := 0.0
	var axis := Vector3.BACK
	match e[3]:
		"hour":
			ang = PI * 0.5 - TAU * fmod(h, 12.0) / 12.0 - e[4]
		"minute":
			ang = PI * 0.5 - TAU * (h - floorf(h)) - e[4]
		"swing":
			ang = 0.1 * swing - e[4]
		"toll":
			axis = Vector3.RIGHT
			ang = 0.1 * _kick[_kick.size() - 1] * sin(_clock * 4.0) if _kick.size() > 0 else 0.0
	var b := Basis(axis, ang)
	var pv: Vector3 = e[2]
	n.global_transform = Transform3D(b, pv - b * pv) * e[1]

# ------------------------------------------------------------------ the great stair (FWI-319)

## one band of the great stair in this style: brick and brass, a grating underfoot, the doors in riveted segmental
## arches, and on the landing wall a pair of meshing wheels that turn, a bell on a bracket and two riveted iron stays.
## Nothing here uses the room (the stair is not a styled room): only the band, and Style's static helpers.
func dress_band(band: Dictionary) -> void:
	if not (band.get("root") is Node3D):
		return
	var root: Node3D = band.get("root")
	var sp: Dictionary = Style.spec("clockwork")
	if sp.is_empty():
		return
	var b_brass := plain(Color(0.86, 0.64, 0.28), 0.36, 0.5)
	var b_iron := plain(Color(0.2, 0.2, 0.23), 0.62, 0.3)
	var b_bronze := plain(Color(0.66, 0.43, 0.22), 0.45, 0.45)
	var b_oak := paint("timber", Color(0.4, 0.26, 0.14), 0.55)
	var looks := {
		"tread": paint("grate", Color(0.3, 0.3, 0.33), 0.5, {"metal": 0.35}),
		"riser": b_iron,
		"soffit": Style.surface(sp.get("ceil", {})),
		"string": b_brass,
		"rail": b_brass,
		"wall": Style.surface(sp.get("wall", {})),
		"floor": paint("boards", Color(0.43, 0.29, 0.17), 0.5, {"tint2": Color(0.2, 0.13, 0.08), "stain": 0.3}),
		"ceiling": Style.surface(sp.get("ceil", {}))}
	var parts = band.get("parts", {})
	if parts is Dictionary:
		for key in looks:
			var list = parts.get(key, [])
			if list is Array:
				for n in list:
					if n is MeshInstance3D and is_instance_valid(n):
						n.material_override = looks[key]
	var taken := []      # bearings with a door or a window in them
	var ds = band.get("doors", [])
	if ds is Array:
		for d in ds:
			if not (d is Dictionary):
				continue
			if d.get("bearing") is float or d.get("bearing") is int:
				taken.append(float(d.get("bearing")))
			if d.get("transform") is Transform3D:
				var w := _num(d, ["wide", "w", "width"], 1.6)
				var h := _num(d, ["high", "h", "height"], 2.7)
				var fr := MeshInstance3D.new()
				fr.mesh = Style.arch_mesh("clockwork", w, h, 0.2, 0.42)
				fr.material_override = b_brass
				fr.transform = d.get("transform")
				fr.set_meta("sight_skip", true)
				root.add_child(fr)
	var ws = band.get("windows", [])
	if ws is Array:
		for w_ in ws:
			if w_ is Dictionary and (w_.get("bearing") is float or w_.get("bearing") is int):
				taken.append(float(w_.get("bearing")))
	# the landing wall
	var centre: Vector3 = band.get("centre") if band.get("centre") is Vector3 else Vector3.ZERO
	var y0 := _num(band, ["y0"], 0.0)
	var y1 := maxf(_num(band, ["y1"], y0 + 3.0), y0 + 2.2)
	var rw := _num(band, ["wall_r_in"], 4.8)
	var arc = band.get("landing_arc", [])
	var a0 := _num(band, ["u0"], 0.0)
	var a1 := a0 + 40.0
	if arc is Array and arc.size() >= 2 and (arc[0] is float or arc[0] is int) and (arc[1] is float or arc[1] is int):
		a0 = float(arc[0])
		a1 = float(arc[1])
	if a1 < a0:
		a1 += 360.0
	var best := (a0 + a1) * 0.5
	var best_gap := -1.0
	for k in 9:      # the bearing on the landing furthest from any door or window
		var a := lerpf(a0, a1, (k + 0.5) / 9.0)
		var gap := 999.0
		for t in taken:
			gap = minf(gap, absf(wrapf(a - t, -180.0, 180.0)))
		gap = minf(gap, minf(a - a0, a1 - a) * 2.0 + 4.0)
		if gap > best_gap:
			best_gap = gap
			best = a
	var out := Vector3(sin(deg_to_rad(best)), 0.0, -cos(deg_to_rad(best)))      # a bearing runs clockwise from north (-z)
	var plate := Node3D.new()
	plate.name = "clockwork_bones"
	var zb := -out
	plate.transform = Transform3D(Basis(Vector3.UP.cross(zb).normalized(), Vector3.UP, zb), centre + out * (rw - 0.02) + Vector3(0, y0, 0))
	root.add_child(plate)
	var size := clampf((y1 - y0) * 0.16, 0.3, 0.55)      # the big wheel's radius
	var m := size / 18.0
	var cy := minf(y1 - y0 - size - 0.25, 2.15)
	var mesh_a := _wheel(36, m * 18.0, m, 0.05, 6)
	var mesh_b := _wheel(18, m * 9.0, m, 0.05, 0)
	var at_a := Vector3(-m * 9.0, cy, 0.2)
	var at_b := at_a + Vector3(cos(0.45), sin(0.45), 0.0) * m * 27.0
	for e in [[mesh_a, at_a, b_brass, 36.0, 0.0], [mesh_b, at_b, b_bronze, -18.0, 3.0 * 0.45 + PI + PI / 18.0]]:
		var gi := MeshInstance3D.new()
		gi.mesh = e[0]
		gi.material_override = e[2]
		gi.position = e[1]
		gi.rotation.z = e[4]
		gi.cast_shadow = OFF
		gi.set_meta("sight_skip", true)
		plate.add_child(gi)
		_band_part(plate, Castle.rod(plate, Vector3(e[1].x, e[1].y, 0.0), Vector3(e[1].x, e[1].y, 0.24), 0.014, b_brass, 12))
		if gi.is_inside_tree():
			_spin(gi, e[3])
		else:
			gi.tree_entered.connect(_spin.bind(gi, e[3]), CONNECT_ONE_SHOT)
	_band_part(plate, Castle.box(plate, Vector3(at_a.x - size - 0.1, cy - 0.03, 0.0), Vector3(at_b.x + size * 0.5 + 0.1, cy + 0.03, 0.02), b_iron))
	# a bell on a bracket, and a riveted iron stay each side
	var bell_at := Vector3(at_b.x + size * 0.5 + 0.45, cy + size * 0.6, 0.3)
	_band_part(plate, Castle.box(plate, Vector3(bell_at.x - 0.02, bell_at.y, 0.0), Vector3(bell_at.x + 0.02, bell_at.y + 0.04, 0.34), b_iron))
	var bh := 0.26
	var r := bh * 0.46
	var yb := -bh * 1.1
	var prof := [Vector2(0.0, yb + bh * 0.1), Vector2(r * 0.84, yb + bh * 0.1), Vector2(r * 0.93, yb), Vector2(r, yb + bh * 0.035), Vector2(r * 0.86, yb + bh * 0.2),
		Vector2(r * 0.66, yb + bh * 0.48), Vector2(r * 0.56, yb + bh * 0.74), Vector2(r * 0.47, yb + bh * 0.9), Vector2(r * 0.28, yb + bh * 0.985), Vector2(0.0, yb + bh)]
	_band_part(plate, Castle.part(plate, Castle.lathe(prof, 28), b_brass, bell_at))
	_band_part(plate, Castle.rod(plate, bell_at + Vector3(0, yb + bh, 0), bell_at, 0.012, b_brass, 10))
	var half := maxf(size * 2.6, 1.3)
	var rivet := SphereMesh.new()
	rivet.radius = 0.016
	rivet.height = 0.026
	rivet.radial_segments = 12
	rivet.rings = 6
	for sx: float in [-1.0, 1.0]:
		var x := sx * half + (at_a.x + at_b.x) * 0.5
		_band_part(plate, Castle.box(plate, Vector3(x - 0.06, 0.05, 0.0), Vector3(x + 0.06, y1 - y0 - 0.08, 0.035), b_iron))
		var kmax := int((y1 - y0 - 0.3) / 0.4)
		for k in kmax:
			_band_part(plate, Castle.part(plate, rivet, b_brass, Vector3(x, 0.25 + k * 0.4, 0.038)))
	_band_part(plate, Castle.box(plate, Vector3(-half + (at_a.x + at_b.x) * 0.5, y1 - y0 - 0.2, 0.0), Vector3(half + (at_a.x + at_b.x) * 0.5, y1 - y0 - 0.1, 0.05), b_oak))
	if plate.is_inside_tree():
		_weld_band(plate)
	else:
		plate.ready.connect(_weld_band.bind(plate), CONNECT_ONE_SHOT)

static func _band_part(_plate: Node3D, i: MeshInstance3D) -> void:
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.set_meta("sight_skip", true)
	i.set_meta("band_still", true)

## the band's still pieces drawn as one per material (once the band is in the tree: merging needs their places)
static func _weld_band(plate: Node3D) -> void:
	if not is_instance_valid(plate) or not plate.is_inside_tree():
		return
	var list := []
	for c in plate.get_children():
		if c is MeshInstance3D and c.has_meta("band_still") and c.visible:
			list.append(c)
	if list.size() < 2:
		return
	for i in load("res://scripts/castle.gd").merge(plate, list):
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.set_meta("sight_skip", true)

## a wheel that turns for ever at the stair's one tooth a second (teeth < 0: the other way)
static func _spin(g: Node3D, teeth: float) -> void:
	if not is_instance_valid(g) or not g.is_inside_tree():
		return
	var tw := g.create_tween()
	tw.set_loops()
	tw.tween_property(g, "rotation:z", TAU * signf(teeth), absf(teeth)).as_relative()

static func _num(d: Dictionary, keys: Array, fallback: float) -> float:
	for k in keys:
		var v = d.get(k)
		if v is float or v is int:
			return float(v)
	return fallback
