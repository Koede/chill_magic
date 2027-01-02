extends "res://scripts/style_kit.gd"
## MOON-SILVER OBSERVATORY (style 12). An astronomer lined her rooms with silver so they would hold moonlight.
## On a full moon they shine; on a new moon they rest.
##
##   shape    round geometry inside the box: a raised round platform you step up onto, a ring of slim silver posts
##            carrying a ring beam and a shallow open dome of ribs with a moon hung at its crown, and a full-circle moon
##            gate standing inside every door. A room that already has its own ring of columns and ribbed dome (the
##            Moonwell Pavilion) keeps them, silvered, and gets the gates, the moon and the dial. Indoors the ribs sit
##            under the ceiling, with a slit of night sky in it.
##   surface  silvered stone, deep navy plaster with silver inlay lines and rings, a dark polished floor with ring inlay
##   light    there is a MOON here: a 29.5-day cycle from the castle's own day count (moon(), moon_age(), moon_name()).
##            The hung moon shows tonight's phase and is the lamp: its cool light, the glow of every inlay line and of the
##            silver itself follow phase x night. The floor's inlay also wakes a little under your feet.
##   play     silver writing in the floor that only shows by moonlight: readable at night when the moon is at least half
##            full, resting by day. The moon dial (E) lends the room a full-moon night for a little while.
##
## (to look at it: -- --moon=0.8 sets how full the moon is, --moondial has the dial already turned)

const SLUG := "moon-silver"
const MONTH := 29.53          # castle days from new moon to new moon
const DAY0 := 10.0            # the castle's first night has a moon well past half
const BORROW := 50.0          # seconds of full moon the dial lends
const SILVER := Color(0.74, 0.78, 0.85)
const MOONLIGHT := Color(0.72, 0.8, 1.0)
const LINES := [
	"Left out for the moon: one cup of tea, gone cold. She never minds.",
	"Whatever you lost by day, look for it again by moonlight.",
	"The astronomer stood here and stayed up far too late. So may you."]
const NOTES := [659.3, 784.0, 880.0]
const P_PULSE := &"pulse"
const P_NEAR := &"near_glow"
const P_FRAC := &"frac"
const P_ENERGY := &"energy"
const P_ALPHA := &"alpha"

## the moon as a ball: lit from the side the phase says, the same from wherever you look
const ORB := """shader_type spatial;
render_mode unshaded;
uniform float frac = 0.5;
uniform float energy = 0.5;
#include "res://shaders/magic_common.gdshaderinc"
varying vec3 own;
void vertex() { own = NORMAL; }
// the height of the ground at a place on the ball: wide smooth seas, rough land, and craters of three sizes with raised lips
float ground(vec3 p) {
	float h = mfbm3(p * 2.3 + 3.0) * 1.2;
	for (float k = 3.0; k < 20.0; k *= 2.2) {
		vec3 x = p * k - 0.5, c = floor(x);
		float d = 2.0;
		for (int i = 0; i < 8; i++) {
			vec3 q = c + vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1));
			vec3 at = q + 0.4 * (vec3(mh3(q), mh3(q + 7.1), mh3(q + 13.7)) - 0.5);
			d = min(d, length(x - at) / (0.16 + 0.26 * mh3(q + 3.3)));
		}
		h += (smoothstep(1.25, 0.95, d) * 0.5 - smoothstep(0.95, 0.6, d) * 0.9) / k;
	}
	return h;
}
void fragment() {
	float a = frac * 6.28318;
	vec3 s = vec3(sin(a), 0.0, -cos(a));
	vec3 o = normalize(own);
	vec3 sun = normalize(s * (mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX)));      // where its light comes from, as the ball has it
	float h = ground(o);
	float slope = (h - ground(normalize(o + sun * 0.02))) * 9.0;
	float face = dot(normalize(NORMAL), s);
	float lit = smoothstep(-0.06, 0.22, face + slope * 0.1 * smoothstep(-0.25, 0.1, face) * smoothstep(1.0, 0.2, face));
	float rim = pow(1.0 - clamp(NORMAL.z, 0.0, 1.0), 2.0);
	float seas = mix(0.5, 1.0, smoothstep(0.42, 0.6, mfbm3(o * 1.7 + 8.0))) * (0.88 + 0.2 * mnoise3(o * 24.0)) + slope * 0.12;
	vec3 dark = (vec3(0.07, 0.095, 0.17) + vec3(0.05, 0.065, 0.1) * rim) * (0.6 + 0.5 * seas);      // the night side, by earthshine
	vec3 bright = vec3(0.74, 0.82, 1.0) * (0.55 + 0.6 * energy) * seas;
	ALBEDO = mix(dark, bright, lit);
}
"""
## the moon drawn flat (the dial's face, the moon in the well): the phase in the middle, eight marks round it
const DISC := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float frac = 0.5;
uniform float energy = 0.5;
uniform float alpha = 1.0;
uniform float moon_r = 0.56;
uniform float marks = 1.0;
float phase(vec2 p, float f) {
	float r = length(p);
	if (r >= 1.0) { return 0.0; }
	vec3 n = vec3(p.x, p.y, sqrt(1.0 - r * r));
	float a = f * 6.28318;
	return smoothstep(-0.12, 0.12, dot(n, vec3(sin(a), 0.0, -cos(a))));
}
void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y) * 2.0 - 1.0;
	float r = length(p);
	vec3 navy = vec3(0.075, 0.1, 0.19);
	vec3 silver = vec3(0.8, 0.86, 1.0);
	vec3 col = navy;
	float a_out = smoothstep(1.0, 0.97, r) * marks;
	float m = smoothstep(moon_r, moon_r - 0.03, r);
	float lit = phase(p / moon_r, frac);
	col = mix(col, mix(navy * 1.7, silver * (0.55 + 0.5 * energy), lit), m);
	if (marks > 0.5) {
		float ang = atan(p.x, p.y) / 6.28318;
		float k = floor(fract(ang) * 8.0 + 0.5);
		float ka = k / 8.0 * 6.28318;
		vec2 c = vec2(sin(ka), cos(ka)) * 0.79;
		vec2 q = (p - c) / 0.105;
		float mm = smoothstep(1.0, 0.8, length(q));
		float ml = phase(q, k / 8.0);
		col = mix(col, mix(navy * 2.2, silver * 0.72, ml), mm);
		float pa = frac * 6.28318;
		vec2 pc = vec2(sin(pa), cos(pa)) * 0.79;
		float ring = smoothstep(0.03, 0.01, abs(length(p - pc) - 0.15));
		col = mix(col, silver * (0.7 + 0.4 * energy), ring);
		col = mix(col, silver * 0.6, smoothstep(0.02, 0.005, abs(r - 0.62)) * 0.8);
	} else {
		a_out = m * (0.25 + 0.75 * lit);
	}
	ALBEDO = col;
	ALPHA = a_out * alpha;
}
"""

var m_silver: StandardMaterial3D      # posts, ribs, gates: it holds a little moonlight
var m_inlay: StandardMaterial3D       # inlay lines: they glow with the moon
var m_stone: StandardMaterial3D       # silvered stone: it holds a little moonlight too, so it never goes black at night
var m_ring: StandardMaterial3D        # the hung moon's own rings: unshaded, so the lamp inside them cannot burn them white
var m_floor: ShaderMaterial
var m_orb: ShaderMaterial
var m_face: ShaderMaterial
var m_well: ShaderMaterial
var m_slit: StandardMaterial3D

var _soft := []                # still pieces your eye may pass
var _hard := []                # still pieces it may not
var _rects := []               # what already stands on the floor: [Rect2, round]
var _c := Vector2.ZERO         # the middle of the round things
var _dais_r := 0.0
var _dais_h := 0.14
var _orb_at := Vector3.ZERO
var _has_orb := false
var _dial_moon := false
var _dial: Node3D              # the pedestal's top (touch)
var _disc: Node3D              # the face that turns
var _dial_at := Vector2(-99, -99)
var _plaques: Array[Node3D] = []
var _labels: Array[Label3D] = []
var _lamp: OmniLight3D
var _lamp_e := 3.4
var _lamp2: OmniLight3D

var _t := 0.0
var _slow := 0.0
var _lit := 0.5                # how full the moon is, 0..1
var _frac := 0.3               # where in its month, 0..1 (0.5 = full)
var _night := 0.0
var _dusk := 0.0               # how dark it is to the eye: the night, or the dial's borrowed one
var _shine := 0.0              # what the silver does with it, 0..1
var _borrow_t := 0.0
var _borrow := 0.0
var _spin := 0.0
var _write := 0.0              # the writing's own fade
var _write_q := -1
var _eye := 0.0
var _force := -1.0             # --moon=
var _was_borrow := false
var _dbg := -1

# ------------------------------------------------------------------ the moon (there was none in the castle before)

## days since the castle's clock began, with the hour
func _days() -> float:
	var c: Node = room.get_node_or_null("/root/CastleTime") if room != null and room.is_inside_tree() else null
	var day := 0.0
	if c != null and c.has_method("at"):
		var k = c.at(room)
		day = float(k.get("day", 0)) if k is Dictionary else 0.0
	else:
		day = floor(Time.get_unix_time_from_system() / 86400.0)
	return day + hour() / 24.0

## the moon's age in days, 0 = new, 14.8 = full
func moon_age() -> float:
	if _force >= 0.0:
		return acos(clampf(1.0 - 2.0 * _force, -1.0, 1.0)) / TAU * MONTH
	return fposmod(_days() + DAY0, MONTH)

## how full the moon is tonight: 0 new .. 1 full
func moon() -> float:
	return 0.5 - 0.5 * cos(TAU * moon_age() / MONTH)

func moon_name() -> String:
	var k := int(floor(moon_age() / MONTH * 8.0 + 0.5)) % 8
	return ["new moon", "waxing crescent", "first quarter", "waxing gibbous", "full moon", "waning gibbous", "last quarter", "waning crescent"][k]

## what the silver is doing right now, 0 resting .. 1 a full-moon night (the dial's borrowed moon counts)
func shine() -> float:
	return _shine

# ------------------------------------------------------------------ shape

func shape() -> void:
	for a in Slot.args(room):
		if str(a).begins_with("--moon="):
			_force = clampf(float(str(a).trim_prefix("--moon=")), 0.0, 1.0)
	_mats()
	_gather()
	_c = Vector2(o.x + W * 0.5, o.z + D * 0.5)
	var own_dome := piece("rib0") != null and piece("column0") != null      # the Moonwell Pavilion's own ring and dome
	if own_dome and piece("poolrim") is MeshInstance3D:
		var b: AABB = _box(piece("poolrim"))
		_c = Vector2(b.get_center().x, b.get_center().z)
		m_floor.set_shader_parameter("centre", Vector3(_c.x, 0.0, _c.y))
	_silver_own()
	if hero:
		var p := _spot_near(_c, [1.2, 2.0, 2.8, 3.4, 0.4], 0.55, true)
		if p.x < -90.0:
			p = _spot_near(_c, [1.2, 2.0, 2.8, 3.4, 0.4], 0.4)
		_place_dial(p)
	else:
		_inlay_walls()
		_gates()
		if own_dome:
			_moon_at(Vector3(_c.x, 5.55, _c.y), 0.44, 7.9)
			_lamp_e = 4.6
			_well()
			_place_dial(_spot_near(_c + Vector2(-3.55, 1.75), [0.0, 0.4, 0.8, 1.3], 0.45))
		else:
			if minf(W, D) >= 5.0:      # (a passage is too narrow for a ring: it keeps the gates, the inlay and the dial)
				_dome()
			var p := _c
			if not _free(p, 0.5):
				p = _spot_near(_c, [1.0, 1.6, 2.4], 0.5)
			if p.x < -90.0:
				p = _spot_near(_c, [0.5, 1.0, 1.5, 2.0, 2.6, 3.2, 4.0], 0.36)
			if p.x < -90.0:
				p = _spot_near(_c, [0.5, 1.0, 1.5, 2.0, 2.6, 3.2, 4.0], 0.26)
			_place_dial(p)
	_writing(own_dome)
	if Slot.has(room, "--styledebug"):
		print("MOONSILVER ", room.id, " centre ", _c, " dais ", _dais_r, " dial ", _dial_at, " orb ", _orb_at, " writing ", _plaques.map(func(n): return n.position), " soft ", _soft.size(), " hard ", _hard.size())
	if _soft.size() > 0:
		for i in Castle.merge(self, _soft, 8.0):
			i.set_meta("sight_skip", true)
	if _hard.size() > 0:
		Castle.merge(self, _hard, 8.0)

func _mats() -> void:
	m_silver = StandardMaterial3D.new()
	m_silver.albedo_color = SILVER
	m_silver.roughness = 0.34
	m_silver.metallic = 0.3
	m_silver.metallic_specular = 0.5
	m_silver.emission_enabled = true
	m_silver.emission = Color(0.6, 0.7, 1.0)
	m_silver.emission_energy_multiplier = 0.05
	m_inlay = StandardMaterial3D.new()
	m_inlay.albedo_color = Color(0.8, 0.84, 0.92)
	m_inlay.roughness = 0.25
	m_inlay.metallic = 0.3
	m_inlay.emission_enabled = true
	m_inlay.emission = Color(0.66, 0.77, 1.0)
	m_inlay.emission_energy_multiplier = 0.1
	m_stone = StandardMaterial3D.new()
	m_stone.albedo_color = Color(0.62, 0.66, 0.74)
	m_stone.roughness = 0.55
	m_stone.metallic = 0.1
	m_stone.metallic_specular = 0.35
	m_stone.emission_enabled = true
	m_stone.emission = Color(0.5, 0.58, 0.8)
	m_stone.emission_energy_multiplier = 0.02
	m_ring = StandardMaterial3D.new()
	m_ring.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_ring.albedo_color = SILVER
	m_floor = mat("floor")
	m_floor.set_shader_parameter("rough", 0.24)      # a mirror, but a soft one: a lantern's reflection should not burn
	wake(m_floor, 1.0, 0.12, 3.2)
	m_orb = ShaderMaterial.new()
	m_orb.shader = _shader(ORB)
	m_face = ShaderMaterial.new()
	m_face.shader = _shader(DISC)
	m_slit = glowing(Color(0.2, 0.3, 0.6), 1.0)

func _p(a: Array) -> Array:      # [[radius, height], ...] as the lathe wants it
	var out := []
	for e in a:
		out.append(Vector2(e[0], e[1]))
	return out

func _shader(code: String) -> Shader:
	var sh := Shader.new()
	sh.code = code
	return sh

func _box(n: Node3D) -> AABB:
	var mi := n as MeshInstance3D
	return (room.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()

## what already stands on the floor (the room's own things and the polish's), so nothing of ours is put through it
func _gather() -> void:
	var big := maxf(W, D) * 0.6
	for n in room.find_children("*", "MeshInstance3D", true, false):
		if st.is_ancestor_of(n) or not n.is_visible_in_tree() or n.mesh == null:
			continue
		var b := _box(n)
		if b.position.y > 1.4 or b.end.y < 0.07 or b.size.x > big or b.size.z > big:
			continue
		var round_ := b.size.x > 2.0 and absf(b.size.x - b.size.z) < 0.1 * b.size.x
		_rects.append([Rect2(b.position.x, b.position.z, b.size.x, b.size.z), round_])

## is there r metres of open, unused floor round p?
func _free(p: Vector2, r: float) -> bool:
	if not open(p.x, p.y) or not clear(p, r):
		return false
	for k in 6:
		var q := p + Vector2.from_angle(TAU * k / 6.0) * r
		if not open(q.x, q.y):
			return false
	for e in _rects:
		var rc: Rect2 = e[0]
		if e[1]:
			if p.distance_to(rc.get_center()) < rc.size.x * 0.5 + r:
				return false
		elif rc.grow(r).has_point(p):
			return false
	if p.distance_to(_dial_at) < r + 0.6:
		return false
	return true

## is p on open floor with nothing standing within r of it? (for things that lie flat: writing)
func _bare(p: Vector2, r: float) -> bool:
	if not open(p.x, p.y) or not clear(p, 0.3):
		return false
	for e in _rects:
		var rc: Rect2 = e[0]
		if e[1]:
			if p.distance_to(rc.get_center()) < rc.size.x * 0.5 + r:
				return false
		elif rc.grow(r).has_point(p):
			return false
	return p.distance_to(_dial_at) > r + 0.5

func _bare_writing(p: Vector2) -> bool:
	var u := (_c - p).normalized()
	var side := Vector2(-u.y, u.x)
	return _bare(p, 0.28) and _bare(p + u * 0.42, 0.3) and _bare(p + u * 0.42 + side * 0.42, 0.2) and _bare(p + u * 0.42 - side * 0.42, 0.2)

## is p in the middle of what you see as you arrive?
func _in_view(p: Vector2) -> bool:
	var sp: Dictionary = room.data.spawn
	var from := Vector2(float(sp.x), float(sp.z))
	var yaw := float(sp.get("yaw", 0.0))
	var to := p - from
	return to.length() < 4.5 and to.normalized().dot(Vector2(-sin(yaw), -cos(yaw))) > 0.8

## would a post here stand in your face as you come in?
func _in_the_way(p: Vector2) -> bool:
	var sp: Dictionary = room.data.spawn
	if p.distance_to(Vector2(float(sp.x), float(sp.z))) < 2.7:
		return true
	for d in doors():
		if d.has("arrive") and p.distance_to(d.arrive) < 2.7:
			return true
	return false

## the nearest free spot to p at one of these distances (p itself at 0), or (-99, -99)
func _spot_near(p: Vector2, radii: Array, r: float, shy := false) -> Vector2:
	for rad in radii:
		var n := 1 if rad <= 0.01 else 16
		for k in n:
			var q := p + Vector2.from_angle(TAU * (k + 0.5) / 16.0 + 2.2) * float(rad)      # (2.2: begin towards the south-west)
			if _free(q, r) and not (shy and _in_view(q)):
				return q
	return Vector2(-99, -99)

## the room's own round things take the style's silver: columns and pool rims in silvered stone, rails and ribs in silver
func _silver_own() -> void:
	if hero:
		return
	var stone := ["column", "base", "capital", "poolrim", "poolstep", "pil", "lampplinth", "lampfoot", "planter", "bench"]
	var silver := ["beam", "rib", "hoop", "crown", "finial", "baluster", "rail", "lamppost", "lampcollar", "lampbase", "lampbar", "lampcap", "lampfinial", "tealeg"]
	for n in room.get_child(0).find_children("*", "MeshInstance3D", true, false):
		var name_ := str(n.name)
		for k in silver:
			if name_.begins_with(k):
				n.material_override = m_silver
				name_ = ""
				break
		for k in stone:
			if name_.begins_with(k):
				n.material_override = m_stone
				break

func _torus(r: float, tube: float, at: Vector3, m: Material, upright := false, yaw := 0.0) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = r - tube
	tm.outer_radius = r + tube
	tm.rings = 56
	tm.ring_segments = 12
	var i := mesh(tm, at, m)
	if upright:
		i.rotation = Vector3(PI * 0.5, yaw, 0.0)
	_soft.append(i)
	return i

## silver lines let into the navy plaster, and a ring every few metres where the wall is tall enough to carry one
func _inlay_walls() -> void:
	for w in ["n", "s", "w", "e"]:
		var wall := piece("n_wall_" + w)
		if wall == null or not wall.visible:
			continue
		var tall := H >= 2.4
		var y := 1.02 if tall else H * 0.62
		for run in wall_runs(w, 1.0):
			var a: float = run[0] + 0.12
			var b: float = run[1] - 0.12
			_soft.append(box(on_wall(w, a, y - 0.015, 0.0), on_wall(w, b, y + 0.015, 0.02), m_inlay, "", false))
			if not tall:
				continue
			_soft.append(box(on_wall(w, a, 2.5 - 0.012, 0.0), on_wall(w, b, 2.5 + 0.012, 0.02), m_inlay, "", false))
			var n := int((b - a) / 3.0)
			for k in n:
				var u := a + (b - a) * (k + 0.5) / n
				var yaw := 0.0 if w in ["n", "s"] else PI * 0.5
				_torus(0.46, 0.022, on_wall(w, u, 1.76, 0.03), m_inlay, true, yaw)
				_torus(0.3, 0.012, on_wall(w, u + 0.13, 1.76, 0.03), m_inlay, true, yaw)      # a moon inside a moon: a crescent in outline

## a moon gate, a full circle of silver, standing just inside every door: you walk in through a ring
func _gates() -> void:
	for d in doors():
		if not d.has("at"):
			continue
		var at: Vector2 = d.at
		var inw := Vector2.ZERO
		if absf(at.y - o.z) < 0.4:
			inw = Vector2(0, 1)
		elif absf(at.y - (o.z + D)) < 0.4:
			inw = Vector2(0, -1)
		elif absf(at.x - o.x) < 0.4:
			inw = Vector2(1, 0)
		elif absf(at.x - (o.x + W)) < 0.4:
			inw = Vector2(-1, 0)
		else:
			continue
		var r := clampf(float(d.wide) * 0.5 + 0.4, 1.25, 1.7)
		var tube := 0.1
		var cy := r - 0.26
		var p := at + inw * 0.5
		var yaw := 0.0 if inw.x == 0.0 else PI * 0.5
		_torus(r, tube, Vector3(p.x, cy, p.y), m_silver, true, yaw)
		_torus(r + tube + 0.035, 0.016, Vector3(p.x, cy, p.y), m_inlay, true, yaw)
		var half := sqrt(maxf(0.0, r * r - cy * cy))      # where the ring meets the floor
		var side := Vector2(inw.y, -inw.x)
		for sx in [-1.0, 1.0]:
			var f: Vector2 = p + side * sx * (half + 0.03)
			_soft.append(lathe(_p([[0.2, 0.0], [0.2, 0.1], [0.15, 0.2], [0.13, 0.34], [0.0, 0.4]]), Vector3(f.x, 0.0, f.y), m_stone, 24, "", false))

## the generic bones: a raised round platform, a ring of slim posts, a ring beam and a shallow open dome of ribs
func _dome() -> void:
	var least := minf(W, D)
	var big_r := clampf(least * 0.5 - (1.2 if least > 7.0 else 0.75), 1.6, 5.0)
	var top := 5.0 if court else H - 0.1
	var ph := 3.3 if court else maxf(2.05, H - 1.05)
	var n := 12 if big_r > 3.4 else 8
	# the platform: a silvered kerb and a polished top; you step up onto it (tick lifts your eye)
	var room_for := true
	for k in 12:
		var q := _c + Vector2.from_angle(TAU * k / 12.0) * big_r * 0.3
		if not open(q.x, q.y):
			room_for = false
	if room_for:
		_dais_r = clampf(big_r * 0.5, 1.2, 2.6)
		var at := Vector3(_c.x, 0.0, _c.y)
		_hard.append(lathe(_p([[_dais_r, 0.0], [_dais_r, _dais_h - 0.03], [_dais_r - 0.03, _dais_h], [_dais_r - 0.3, _dais_h]]), at, m_stone, 48, "", false))
		_hard.append(lathe(_p([[_dais_r - 0.3, _dais_h - 0.004], [0.0, _dais_h - 0.004]]), at, m_floor, 48, "", false))
		_soft.append(lathe(_p([[_dais_r - 0.3, _dais_h + 0.002], [_dais_r - 0.34, _dais_h + 0.002]]), at, m_inlay, 48, "", false))
	# the posts: slim, turned, each one only where the floor is free
	var fit := 0
	for k in n:
		var p := _c + Vector2.from_angle(TAU * (k + 0.5) / n) * big_r
		if _free(p, 0.3) and not _in_the_way(p):
			fit += 1
	var hung := fit < 3 and not court      # a furnished room: the ring hangs from the ceiling on short rods instead
	if hung:
		ph = H - 0.62
	var stood := 0
	for k in n:
		var p := _c + Vector2.from_angle(TAU * (k + 0.5) / n) * big_r
		if hung:
			_soft.append(rod(Vector3(p.x, ph, p.y), Vector3(p.x, H, p.y), 0.016, m_silver, 8))
			continue
		if fit < 3 or not _free(p, 0.3) or _in_the_way(p) or not block_round(p.x, p.y, 0.1, 0.1):
			continue
		stood += 1
		_hard.append(lathe(_p([[0.15, 0.0], [0.15, 0.07], [0.08, 0.2], [0.062, 0.5], [0.055, ph - 0.22], [0.1, ph - 0.1], [0.12, ph - 0.07], [0.12, ph]]),
			Vector3(p.x, 0.0, p.y), m_silver, 20))
		_soft.append(lathe(_p([[0.085, 1.1], [0.085, 1.14]]), Vector3(p.x, 0.0, p.y), m_inlay, 16, "", false))
	if Slot.has(room, "--styledebug"):
		print("MOONSILVER ", room.id, " posts ", stood, " of ", n, " ring ", big_r)
	if stood < 3 and not hung:
		return
	# the ring beam and the dome: ribs to a crown ring, two hoops, the sky (or the ceiling) showing between
	_torus(big_r, 0.075, Vector3(_c.x, ph + 0.05, _c.y), m_silver)
	_torus(big_r, 0.016, Vector3(_c.x, ph - 0.04, _c.y), m_inlay)
	var rc := 0.42
	var crown_y := top - 0.1
	for k in n:
		var a := TAU * (k + 0.5) / n
		var pts := PackedVector3Array()
		for j in 13:
			var u := float(j) / 12.0 * PI * 0.5
			var rr := rc + (big_r - rc) * cos(u)
			pts.append(Vector3(cos(a) * rr, ph + 0.05 + (crown_y - ph - 0.05) * sin(u), sin(a) * rr))
		_soft.append(mesh(Castle.tube(pts, 0.038, 10), Vector3(_c.x, 0.0, _c.y), m_silver))
	for u in [PI * 0.17, PI * 0.33]:
		_torus(rc + (big_r - rc) * cos(u), 0.026, Vector3(_c.x, ph + 0.05 + (crown_y - ph - 0.05) * sin(u), _c.y), m_silver)
	_torus(rc, 0.05, Vector3(_c.x, crown_y, _c.y), m_silver)
	if not court:      # the slit: a strip of night sky let into the ceiling over the dome, north to south
		var half := minf(big_r * 0.9, D * 0.5 - 0.4)
		box(Vector3(_c.x - 0.22, H - 0.035, _c.y - half), Vector3(_c.x + 0.22, H - 0.02, _c.y + half), m_slit, "slit", false)
		for sx in [-1.0, 1.0]:
			_soft.append(box(Vector3(_c.x + sx * 0.22 - 0.025, H - 0.06, _c.y - half), Vector3(_c.x + sx * 0.22 + 0.025, H - 0.015, _c.y + half), m_silver, "", false))
	if not court:
		_lamp_e = 1.5      # close under a ceiling: a gentler moon
	var orb_r := 0.36 if court else 0.22
	_moon_at(Vector3(_c.x, crown_y - (0.95 if court else 0.42), _c.y), orb_r, crown_y)

## the hung moon: a ball that shows tonight's phase, in a silver ring, on a rod from the crown. It is the lamp.
func _moon_at(at: Vector3, r: float, hang_y: float) -> void:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 32
	sm.rings = 16
	mesh(sm, at, m_orb, "moon")
	_torus(r + 0.1, 0.022, at, m_ring, true, 0.0)
	_torus(r + 0.1, 0.022, at, m_ring, true, PI * 0.5)
	if hang_y > at.y + r + 0.15:
		_soft.append(rod(Vector3(at.x, at.y + r + 0.1, at.z), Vector3(at.x, hang_y, at.z), 0.014, m_silver, 8))
	_orb_at = at
	_has_orb = true

## the moon lying in the Moonwell's water
func _well() -> void:
	var water := piece("poolwater")
	if not (water is MeshInstance3D):
		return
	var b := _box(water)
	m_well = ShaderMaterial.new()
	m_well.shader = m_face.shader
	m_well.set_shader_parameter("marks", 0.0)
	m_well.set_shader_parameter("moon_r", 0.96)
	m_well.render_priority = 1
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.3, 1.3)
	mesh(pm, Vector3(b.get_center().x - 0.15, b.end.y + 0.006, b.get_center().z + 0.25), m_well, "moon_in_well")

## the moon dial on its pedestal: the phase tonight on a tilted silver face, to turn
func _place_dial(p: Vector2) -> void:
	if p.x < -90.0:
		return
	if not block_round(p.x, p.y, 0.24, 0.12):
		return
	_dial_at = p
	var y0 := _dais_h if _dais_r > 0.0 and p.distance_to(_c) < _dais_r - 0.3 else 0.0
	var at := Vector3(p.x, y0, p.y)
	_hard.append(lathe(_p([[0.27, 0.0], [0.27, 0.06], [0.17, 0.14], [0.115, 0.3], [0.095, 0.74], [0.13, 0.8], [0.2, 0.84], [0.2, 0.9], [0.0, 0.9]]), at, m_stone, 28))
	_soft.append(lathe(_p([[0.125, 0.5], [0.125, 0.54]]), at, m_inlay, 24, "", false))
	# it faces the way you come from: the door you start by, else the middle of the room
	var sp: Dictionary = room.data.spawn
	var f := Vector2(float(sp.x), float(sp.z)) - p
	if f.length() < 0.8 or f.length() > 9.0:
		f = _c - p if _c.distance_to(p) > 0.5 else Vector2(0, 1)
	f = f.normalized()
	_dial = Node3D.new()
	_dial.name = "moon_dial"
	_dial.position = at + Vector3(0.0, 1.16, 0.0)
	_dial.rotation = Vector3(deg_to_rad(45.0), atan2(f.x, f.y), 0.0)
	add_child(_dial)
	_disc = Node3D.new()
	_dial.add_child(_disc)
	var rim := MeshInstance3D.new()
	rim.mesh = Castle.lathe(_p([[0.0, -0.035], [0.27, -0.035], [0.29, -0.015], [0.29, 0.012], [0.265, 0.022], [0.25, 0.006]]), 32)
	rim.material_override = m_silver
	rim.set_meta("sight_skip", true)
	_disc.add_child(rim)
	var face := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.52, 0.52)
	face.mesh = pm
	face.material_override = m_face
	face.position.y = 0.008
	face.set_meta("sight_skip", true)
	_disc.add_child(face)
	for k in 3:      # three small grips on the rim, so it looks like a thing to turn
		var g := MeshInstance3D.new()
		var s3 := SphereMesh.new()
		s3.radius = 0.03
		s3.height = 0.06
		s3.radial_segments = 16
		s3.rings = 8
		g.mesh = s3
		g.material_override = m_inlay
		g.position = Vector3(cos(TAU * k / 3.0 + 0.5) * 0.29, 0.0, sin(TAU * k / 3.0 + 0.5) * 0.29)
		g.set_meta("sight_skip", true)
		_disc.add_child(g)
	_soft.append(rod(at + Vector3(0, 0.88, 0), at + Vector3(0, 1.1, 0), 0.04, m_silver, 16))
	if not _has_orb:      # no hung moon here (a room that is its own shape): a small one on a stem behind the dial
		var back := Vector3(-f.x, 0.0, -f.y) * 0.16
		_soft.append(rod(at + back + Vector3(0, 0.86, 0), at + back + Vector3(0, 1.62, 0), 0.012, m_silver, 8))
		_moon_at(at + back + Vector3(0, 1.78, 0), 0.13, 0.0)
		_lamp_e = 0.9      # a small moon at head height: a small light
		_dial_moon = true

## three small silver crescents let into the floor, and the writing beside each that only moonlight shows
func _writing(own_dome: bool) -> void:
	var spots := []
	if _dais_r > 0.0:      # on the platform, round the dial
		for k in 3:
			var p := _c + Vector2.from_angle(TAU * k / 3.0 + PI * 0.5) * _dais_r * 0.56
			if open(p.x, p.y):
				spots.append(p)
	else:
		var least := minf(W, D)
		var radii := [4.3, 4.0, 4.6] if own_dome else [least * 0.3, least * 0.2, least * 0.4]
		for rad in radii:
			for k in 48:
				var p := _c + Vector2.from_angle(TAU * k / 48.0 + PI * 0.5) * float(rad)
				if spots.size() >= 3 or not _bare_writing(p):
					continue
				var far := true
				for q in spots:
					if p.distance_to(q) < 3.0:
						far = false
				if far:
					spots.append(p)
	var font: Font = load("res://art/fonts/EBGaramond-Italic-Variable.ttf") if ResourceLoader.exists("res://art/fonts/EBGaramond-Italic-Variable.ttf") else null
	for i in spots.size():
		var p: Vector2 = spots[i]
		var y := _dais_h if _dais_r > 0.0 else 0.0
		var u := (_c - p).normalized() if _c.distance_to(p) > 0.3 else Vector2(0, -1)      # the writing's top is towards the middle
		var mark := Node3D.new()
		mark.name = "moon_writing%d" % i
		mark.position = Vector3(p.x, y, p.y)
		mark.rotation.y = atan2(-u.x, -u.y)
		add_child(mark)
		_plaques.append(mark)
		# the crescent: a silver disc with a navy one set off-centre in it
		var a := MeshInstance3D.new()
		a.mesh = Castle.lathe(_p([[0.17, 0.0], [0.17, 0.008], [0.0, 0.008]]), 28)
		a.material_override = m_inlay
		a.set_meta("sight_skip", true)
		mark.add_child(a)
		var b := MeshInstance3D.new()
		b.mesh = Castle.lathe(_p([[0.135, 0.0], [0.135, 0.011], [0.0, 0.011]]), 28)
		b.material_override = m_floor
		b.position = Vector3(0.055, 0.0, 0.0)
		b.set_meta("sight_skip", true)
		mark.add_child(b)
		var l := Label3D.new()
		l.text = LINES[i % LINES.size()]
		if font != null:
			l.font = font
		l.font_size = 64
		l.pixel_size = 0.0021
		l.outline_size = 0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.width = 1.5 / l.pixel_size
		l.line_spacing = -6.0
		l.shaded = false
		l.double_sided = false
		l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		l.modulate = Color(0.86, 0.91, 1.0, 0.0)
		l.rotation.x = -PI * 0.5
		l.position = Vector3(0.0, 0.012, -0.46)
		l.visible = false
		l.set_meta("sight_skip", true)
		mark.add_child(l)
		_labels.append(l)

# ------------------------------------------------------------------ light and play

func light(c: Color) -> Color:      # lanterns go pale and cool here: silver takes the gold out of a flame
	var k := c.get_luminance() / maxf(0.05, MOONLIGHT.get_luminance())
	return (c * st.tint).lerp(Color(MOONLIGHT.r * k, MOONLIGHT.g * k, MOONLIGHT.b * k), 0.35)

func start() -> void:
	if _has_orb:
		_lamp = lamp(_orb_at - Vector3(0.0, 0.1, 0.0), MOONLIGHT, 0.1, clampf(_orb_at.y * 3.2, 5.0, 15.0), false)
		_lamp.light_specular = 0.7
	if _dial != null and not _dial_moon:      # (a dial that carries its own small moon is lit by that)
		_lamp2 = lamp(_dial.position + Vector3(0.0, 0.45, 0.0), MOONLIGHT, 0.1, 3.2, false)
	if _dial != null:
		touch("dial", _dial, func(): return "" if _borrow_t > 0.0 else "turn the moon dial to full", _turn, Vector3(0, 0.05, 0))
	for i in _plaques.size():
		touch("writing%d" % i, _plaques[i], func(): return "read the moon writing" if _readable() else "touch the dull silver crescent",
			_read.bind(i), Vector3(0, 0.05, -0.2))
	if Slot.has(room, "--styledebug"):
		_dbg = 0
	_lit = moon()
	_frac = moon_age() / MONTH
	_night = night()
	_shine = _lit * _night
	if Slot.has(room, "--moondial"):
		_borrow_t = 600.0
		_borrow = 1.0
		_shine = 1.0
		_write = 1.0
	_apply(0.0)

func _readable() -> bool:
	return _borrow > 0.6 or (_night > 0.6 and _lit >= 0.5)

func _turn() -> void:
	var full := _night > 0.6 and _lit > 0.93
	_borrow_t = BORROW
	_spin = 1.0
	var at = _dial.global_position if _dial != null else null
	play(note("tick", 900.0), -16.0, 1.0, at)
	play(note("chime", 523.3), -15.0, 1.0, at)
	if full:
		say("The moon is full already. The dial hums, rather pleased with itself.")
	else:
		say("You turn the dial to full. For a little while, the silver remembers its brightest night.", 6.0)

func _read(i: int) -> void:
	var at = _plaques[i].global_position if i < _plaques.size() else null
	if _readable():
		play(note("glass", NOTES[i % NOTES.size()]), -15.0, 1.0, at)
		say(LINES[i % LINES.size()], 7.0)
	elif _night > 0.6:
		play(note("stone", 220.0), -22.0, 1.0, at)
		say("Only a sliver of moon tonight, and the writing sleeps. The moon dial could lend you a full one.", 6.0)
	else:
		play(note("stone", 220.0), -22.0, 1.0, at)
		say("The silver is resting. Its writing only wakes by moonlight, though the moon dial might coax it.", 6.0)

func tick(dt: float) -> void:
	_t += dt
	if _dbg >= 0:      # (--styledebug: the play rule once, so a headless run goes through it)
		_dbg += 1
		if _dbg == 10:
			for i in _plaques.size():
				_read(i)
		elif _dbg == 20 and _dial != null:
			_turn()
		elif _dbg == 80:
			for i in _plaques.size():
				_read(i)
			var shown := 0
			for n in find_children("*", "MeshInstance3D", true, false):
				if n.is_visible_in_tree():
					shown += 1
			print("MOONSILVER ", room.id, " ran: ", moon_name(), " lit ", snappedf(_lit, 0.01), " night ", snappedf(_night, 0.01), " shine ", snappedf(_shine, 0.01),
				" readable ", _readable(), " draws ", shown, " lights ", find_children("*", "Light3D", true, false).size())
			_dbg = -1
	_slow -= dt
	if _slow <= 0.0:      # the moon and the hour move slowly: ask a few times a second
		_slow = 0.3
		_lit = moon()
		_frac = moon_age() / MONTH
		_night = night()
	if _borrow_t > 0.0:
		_borrow_t -= dt
		_borrow = minf(1.0, _borrow + dt / 2.2)
		_was_borrow = true
	else:
		_borrow = maxf(0.0, _borrow - dt / 5.0)
		if _was_borrow:      # the borrowed moon is given back
			_was_borrow = false
			play(note("glass", 392.0), -20.0)
	var b := smoothstep(0.0, 1.0, _borrow)
	_shine = lerpf(_shine, lerpf(_lit * _night, 1.0, b), 1.0 - exp(-dt * 2.5))
	_write = move_toward(_write, 1.0 if _readable() else 0.0, dt / 1.8)
	if _spin > 0.0 and _disc != null:
		_spin = maxf(0.0, _spin - dt / 1.6)
		_disc.rotation.y = TAU * smoothstep(0.0, 1.0, 1.0 - _spin)
	# the step up onto the platform
	var up := 0.0
	if _dais_r > 0.0:
		up = _dais_h * smoothstep(_dais_r + 0.12, _dais_r - 0.12, here().distance_to(_c))
	_eye = lerpf(_eye, up, 1.0 - exp(-dt * 12.0))
	st.eye_offset = _eye
	_apply(b)

func _apply(b: float) -> void:
	var breath := 1.0 + 0.07 * sin(_t * 0.55)      # the slow shimmer
	var sh := _shine * breath
	_dusk = maxf(_night, b * 0.5)
	var shown := lerpf(_frac, 0.5, b)                # the moon the room is showing (the dial's full one, while lent)
	m_floor.set_shader_parameter(P_PULSE, 0.5 * sh)
	m_floor.set_shader_parameter(P_NEAR, 0.1 + 0.5 * _shine)
	m_silver.emission_energy_multiplier = 0.03 + 0.15 * sh
	m_stone.emission_energy_multiplier = 0.02 + 0.24 * sh * _dusk
	var rk := 0.92 - 0.42 * _dusk * (1.0 - clampf(sh, 0.0, 1.0))      # the rings: bright silver by day and by moon, dim on a dark night
	m_ring.albedo_color = Color(SILVER.r * rk, SILVER.g * rk, SILVER.b * rk)
	m_inlay.emission_energy_multiplier = 0.08 + 0.8 * sh
	m_slit.albedo_color = Color(0.1, 0.14, 0.3).lerp(Color(0.34, 0.46, 0.85), _shine)
	m_orb.set_shader_parameter(P_FRAC, shown)
	m_orb.set_shader_parameter(P_ENERGY, sh)
	m_face.set_shader_parameter(P_FRAC, shown)
	m_face.set_shader_parameter(P_ENERGY, 0.35 + 0.65 * sh)
	if m_well != null:
		m_well.set_shader_parameter(P_FRAC, shown)
		m_well.set_shader_parameter(P_ENERGY, sh)
		m_well.set_shader_parameter(P_ALPHA, 0.1 + 0.8 * _shine)
	if _lamp != null:
		_lamp.light_energy = 0.08 + _lamp_e * sh
	if _lamp2 != null:
		_lamp2.light_energy = 0.12 + 0.75 * sh
	var q := int(_write * (0.55 + 0.45 * _shine) * 20.0)
	if q != _write_q:
		_write_q = q
		for l in _labels:
			l.visible = q > 0
			l.modulate.a = float(q) / 20.0

# ------------------------------------------------------------------ the great stair

func _num(d: Dictionary, key: String, fallback: float) -> float:
	var v = d.get(key)
	return float(v) if (v is float or v is int) else fallback

## one band of the great stair in moon-silver: silvered treads, navy walls, a polished landing with ring inlay, a moon
## gate round each door, and on the landing wall a silver inlay line, a ring of moon phases and two slim silver ribs
func dress_band(band: Dictionary) -> void:
	if not (band.get("root") is Node3D):
		return
	var root: Node3D = band.get("root")
	var sp: Dictionary = Style.spec(SLUG)
	if sp.is_empty():
		return
	var centre: Vector3 = band.get("centre") if band.get("centre") is Vector3 else Vector3.ZERO
	var y0 := _num(band, "y0", 0.0)
	var y1 := maxf(_num(band, "y1", y0 + 3.0), y0 + 2.2)
	var rw := _num(band, "wall_r_in", 4.8)
	var acc: Color = Style.col(sp.get("accent")) if sp.get("accent") != null else Color(0.87, 0.91, 1.0)
	var b_silver := plain(SILVER, 0.34, 0.3)
	b_silver.emission_enabled = true
	b_silver.emission = Color(0.6, 0.7, 1.0)
	b_silver.emission_energy_multiplier = 0.12
	var b_inlay := plain(Color(0.8, 0.84, 0.92), 0.25, 0.3)
	b_inlay.emission_enabled = true
	b_inlay.emission = acc
	b_inlay.emission_energy_multiplier = 0.7
	var b_stone := paint("plaster", Color(0.62, 0.66, 0.74), 0.5, {"metal": 0.12, "tint2": Color(0.36, 0.42, 0.56), "stain": 0.5})
	var b_navy := Style.surface(sp.get("wall", {}))
	var b_floor := Style.surface(sp.get("floor", {}), {"centre": Vector3(centre.x, y0, centre.z), "accent": acc, "glow": 1.0, "pulse": 0.3})
	var b_ceil := Style.surface(sp.get("ceil", {}), {"accent": acc, "glow": 0.8})
	var looks := {"tread": b_stone, "riser": b_navy, "soffit": b_navy, "string": b_silver, "rail": b_silver, "wall": b_navy,
		"floor": b_floor, "ceiling": b_ceil}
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
				var w := 1.6
				var h := 2.7
				for k in ["wide", "w", "width"]:
					w = _num(d, k, w)
				for k in ["high", "h", "height"]:
					h = _num(d, k, h)
				var fr := MeshInstance3D.new()
				fr.mesh = Style.arch_mesh(SLUG, w, h, 0.2, 0.42)
				fr.material_override = b_silver
				fr.transform = d.get("transform")
				fr.set_meta("sight_skip", true)
				root.add_child(fr)
	var ws = band.get("windows", [])
	if ws is Array:
		for w_ in ws:
			if w_ is Dictionary and (w_.get("bearing") is float or w_.get("bearing") is int):
				taken.append(float(w_.get("bearing")))
	var a0 := _num(band, "u0", 0.0)
	var a1 := a0 + 40.0
	var arc = band.get("landing_arc", [])
	if arc is Array and arc.size() >= 2 and (arc[0] is float or arc[0] is int) and (arc[1] is float or arc[1] is int):
		a0 = float(arc[0])
		a1 = float(arc[1])
	if a1 < a0:
		a1 += 360.0
	if a1 - a0 < 4.0:
		return
	var free := func(bearing: float, half: float) -> bool:
		for t in taken:
			if absf(wrapf(bearing - float(t), -180.0, 180.0)) < half + 11.0:
				return false
		return true
	var at := func(bearing: float, r: float, y: float) -> Vector3:      # bearings run clockwise from north (-z)
		var a := deg_to_rad(bearing)
		return centre + Vector3(sin(a) * r, y, -cos(a) * r)
	var add := func(m: Mesh, mat_: Material) -> MeshInstance3D:
		var i := MeshInstance3D.new()
		i.mesh = m
		i.material_override = mat_
		i.set_meta("sight_skip", true)
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(i)
		return i
	# bone 1: a silver inlay line round the landing wall at hand height, broken at doors and windows
	var pts := PackedVector3Array()
	var steps := maxi(2, int((a1 - a0) / 3.0))
	for k in steps + 1:
		var bearing := lerpf(a0, a1, float(k) / steps)
		if free.call(bearing, 0.0):
			pts.append(at.call(bearing, rw - 0.02, y0 + 1.05))
		else:
			if pts.size() >= 2:
				add.call(Castle.tube(pts, 0.016, 6), b_inlay)
			pts = PackedVector3Array()
	if pts.size() >= 2:
		add.call(Castle.tube(pts, 0.016, 6), b_inlay)
	# bone 2: slim silver ribs up the wall at the ends of the landing, bending in under the flight above
	var rise := y1 - y0
	for bearing in [a0 + 2.0, a1 - 2.0, (a0 + a1) * 0.5]:
		if not free.call(bearing, 2.0):
			continue
		var rib := PackedVector3Array()
		for j in 11:
			var u := float(j) / 10.0
			var inn := 0.05 + 0.5 * pow(maxf(0.0, u - 0.6) / 0.4, 2.0)
			rib.append(at.call(bearing, rw - inn, y0 + (rise - 0.12) * u))
		add.call(Castle.tube(rib, 0.04, 10), b_silver)
		add.call(Castle.lathe(_p([[0.13, 0.0], [0.13, 0.08], [0.06, 0.2]]), 20), b_stone).position = at.call(bearing, rw - 0.06, y0)
	# bone 3: the moon's phases in a row on the wall, new to full to new, each a small silver-rimmed disc
	var orb := Shader.new()
	orb.code = DISC
	var n := clampi(int((a1 - a0) / 9.0), 3, 8)
	for k in n:
		var bearing := lerpf(a0, a1, (k + 0.5) / n)
		if not free.call(bearing, 3.0):
			continue
		var m := ShaderMaterial.new()
		m.shader = orb
		m.set_shader_parameter("marks", 0.0)
		m.set_shader_parameter("moon_r", 0.96)
		m.set_shader_parameter("frac", (k + 0.5) / n)
		m.set_shader_parameter("energy", 0.5)
		m.set_shader_parameter("alpha", 1.0)
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.44, 0.44)
		var p: Vector3 = at.call(bearing, rw - 0.035, y0 + 1.75)
		var inward := (Vector3(centre.x, p.y, centre.z) - p).normalized()
		var side := Vector3.UP.cross(inward).normalized()
		var disc: MeshInstance3D = add.call(pm, m)
		disc.transform = Transform3D(Basis(side, inward, -Vector3.UP), p)      # the plane's top faces into the stair, its picture upright
		var tm := TorusMesh.new()
		tm.inner_radius = 0.215
		tm.outer_radius = 0.245
		tm.rings = 32
		tm.ring_segments = 8
		var ring: MeshInstance3D = add.call(tm, b_inlay)
		ring.transform = Transform3D(Basis(side, inward, -Vector3.UP), p - inward * 0.005)
