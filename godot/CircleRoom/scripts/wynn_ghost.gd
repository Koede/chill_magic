class_name WynnGhost
extends Node3D
## Makes Wynn a living ghost in the bath. A child of her figure's root; it runs after everything that poses her.
## Look: shaders/wynn_ghost.gdshader (one solid shell, rim light, pulse, mist below the knees only).
## Motion: she floats with weight, leans into where she goes and swings past as she stops; hair, hems and sleeves trail
## behind her and drift as if weightless; her feet dangle. Mist follows her, spreads on the bath water, and her light
## answers her talking and the pipe. Her voice is a few soft chimes: one on a word as she speaks, three quick ones for
## a laugh, a held note for a hum or a sigh, her light and a spray of motes peaking on each. Her root, her collisions and
## the recorded wash's places are never moved.

const SHADER := preload("res://shaders/wynn_ghost.gdshader")
const MOVING := "^HairJoint|J_Sec_[LR]_(Skirt|TopsUpperArm|LowerSleeve|TipSleeve)|J_Sec_Hood"
const SKIN_TINT := Color(0.64, 0.79, 0.93)
const SKIN_GLOW := Color(0.07, 0.20, 0.27)
const OWN_LAYER := 1 << 18         # her meshes sit on their own layer, so her own small light never shines on her dress
const Tunes := preload("res://scripts/music.gd")      # her chimes are the soundtrack's own music box and flute
const CHIME_DB := -30.0          # under their speaking notes and the music's melody, at any distance
const HUM_DB := -34.0
const WORD_GAP := 0.36           # seconds between two chimes of one line, at the least
const LETTERS := 36.0            # a second, as the web page writes a line: she speaks as long as that takes
const SCALE := [4, 6, 8, 11, 13, 16]      # semitones above the sample: a soft pentatonic
const LAP_RATE := 12.0            # radians a second at the most, for a joint of the skirt on her lap
const LAP_REACH := 2.2            # and never further than this from the way it was modelled
const HOVER := 0.1                # how far her own float holds her model above where the room stands her

var bath
var root: Node3D
var body: Node3D                 # her model under the root: the part that bobs and leans
var skel: Skeleton3D
var materials := {}              # kind -> ShaderMaterial
var chains := []                 # {bone, kind, depth, swing, speed, base, out}
var lap := []                    # her front and side skirt panels, laid over her thighs when they are raised
var fold := 0.0                  # how far her shins are folded back under her, 0 to 1 (FWI-166)
var lap_k := 0.0                 # how far the skirt is lying on her lap, 0 to 1
var _lap_set := []               # {bone, base, out}: what the lap changed last frame
var limbs := {}                  # bone -> {base, out}
var mist: GPUParticles3D
var motes: GPUParticles3D
var lamp: OmniLight3D
var knee := 0.45                 # rest height of her knees
var velocity := Vector3.ZERO     # her root's, smoothed, metres a second
var lean := Vector2.ZERO         # x forward, y to the side (radians); springs, so she swings past and settles
var lean_speed := Vector2.ZERO
var drop := 0.0                  # how far her body hangs behind her root, up or down
var drop_speed := 0.0
var float_k := 1.0               # 1 afloat, 0 seated, kneeling or busy with her hands
var energy := 1.0
var _last := Vector3.INF
var _home = null                  # her model's own place under the root, taken once the room has set her size
var _t := 0.0
var _act := ""
var chimes := []                 # players for her notes, used in turn
var hummer: AudioStreamPlayer3D
var sparks := []                 # a spray of motes for each note, used in turn
var rang := []                   # {t, kind}: the latest notes (the check reads them)
var notes := 0
var speaking := 0.0              # seconds of her present line still to come
var _beats := []                 # {at, kind, step}: chimes still to sound
var _flash := 0.0                # what a note adds to her light, falling away
var _hum := -1.0                 # seconds into a hum, below zero when she is not humming
var _hum_secs := 1.4
var _hum_fall := 0.0             # a sigh sinks as it goes
var _said := ""
var _talk := 0.0
var _take := ""
var _take_t := 0.0
var _calm := 1.0
var ribbon := 0                  # corners of the bow at her waist, drawn pale (the check reads it)
var spent := 0                   # microseconds of her own script work, and the frames it covered (the check reads them)
var frames := 0

func _init(b, figure: Node3D) -> void:
	bath = b
	root = figure
	name = "Ghost"
	process_priority = 60

func _ready() -> void:
	body = root.get_child(0)
	skel = Folk._find_skel(root)
	if skel == null:
		set_process(false)
		return
	knee = skel.get_bone_global_rest(skel.find_bone("J_Bip_L_LowerLeg")).origin.y
	_dress()
	_find_bones()
	_find_lap()
	_effects()

# ---------------------------------------------------------------- the look
func _material(kind: String, from: Material) -> ShaderMaterial:
	var old := from as BaseMaterial3D
	var key := kind + (str(old.albedo_texture.get_rid().get_id()) if old != null and old.albedo_texture != null else "")
	if materials.has(key):
		return materials[key]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	if kind == "skinmist":
		m.shader = _mist_shader()
		m.render_priority = -1      # before the water and the steam, so they lie over her feet as they should
	m.resource_name = from.resource_name
	if old != null and old.albedo_texture != null:
		m.set_shader_parameter("albedo_map", old.albedo_texture)
	match kind:
		"shorts":
			m.set_shader_parameter("shorts", true)
		"skin", "skinmist", "face":
			m.set_shader_parameter("tint", SKIN_TINT)
			m.set_shader_parameter("glow", SKIN_GLOW)
			m.set_shader_parameter("rim_strength", 0.45 if kind == "face" else 0.7)
		"hair":
			m.set_shader_parameter("tint", Color(0.72, 0.88, 1.0))
			m.set_shader_parameter("glow", Color(0.12, 0.30, 0.40))
			m.set_shader_parameter("rim_strength", 0.85)
			m.set_shader_parameter("cut", 0.45)
			m.set_shader_parameter("two_sided", true)
		"cloth":
			# her dress keeps its solid deep blue (a colour no skin has); only its edge catches the light
			m.set_shader_parameter("tint", old.albedo_color if old != null else Folk.WRAP_COLOUR)
			m.set_shader_parameter("garment", true)
			m.set_shader_parameter("two_sided", true)
	if kind == "skinmist":
		m.set_shader_parameter("mist_top", knee - 0.03)
		m.set_shader_parameter("mist_bottom", 0.04)
	materials[key] = m
	return m

# the one see-through thing about her: the same shader with alpha written, for the legs below her knees only
static func _mist_shader() -> Shader:
	var s := Shader.new()
	s.code = SHADER.code.replace("render_mode cull_disabled, specular_disabled;", "render_mode cull_disabled, specular_disabled, depth_draw_always;").replace("// MIST_ALPHA", "ALPHA = mist_alpha;")
	return s

func _dress() -> void:
	# in her bath towel (Folk.wear_towel) the dress is gone: the towel is its own opaque shell, and her skin is just skin
	var towelled := root.find_child("Towel", true, false) != null
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = OWN_LAYER
		if str(mi.name) == "Towel" or mi.has_meta("turban"):
			continue
		if str(mi.name) == "Shorts":
			var own := mi.material_override
			var worn := _material("shorts", own)
			worn.resource_name = "Shorts"
			mi.material_override = worn
			continue
		var kinds := []
		var lower := false
		for s in mi.mesh.get_surface_count():
			var n := mi.mesh.surface_get_material(s).resource_name
			var kind := ""
			if "Bubble" in n:
				kind = "pearl"
			elif "Body_00_SKIN" in n:
				kind = "skin"
				lower = true
			elif "Tops" in n:
				kind = "cloth"
				lower = true
			elif "HAIR" in n:
				kind = "hair"
			elif "Face_00_SKIN" in n:
				kind = "face"
			kinds.append(kind)
		if lower and mi.mesh.get_blend_shape_count() == 0:
			_rest_heights(mi, kinds)      # which also parts the legs below the knee into surfaces of their own
		for s in mi.mesh.get_surface_count():
			var from := mi.get_active_material(s)
			if towelled and kinds.size() > s and kinds[s] == "cloth":
				var gone := StandardMaterial3D.new()
				gone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				gone.albedo_color = Color(1, 1, 1, 0)
				mi.set_surface_override_material(s, gone)
			elif kinds.size() > s and kinds[s] != "" and kinds[s] != "pearl":
				mi.set_surface_override_material(s, _material(kinds[s], from))
			elif from is BaseMaterial3D and ("_EYE" in from.resource_name):
				from.emission_energy_multiplier = 0.35      # her eyes are a little brighter than the rest of her
	if not towelled:
		_measure_dress()

# where her dress begins and ends, in her rest pose, for the skin beneath it and for its bands
func _measure_dress() -> void:
	var collar := -10.0
	var hem := 10.0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m == null or not "Tops" in m.resource_name:
				continue
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in a[Mesh.ARRAY_INDEX]:
				hem = minf(hem, v[i].y)
				if absf(v[i].x) < 0.07:
					collar = maxf(collar, v[i].y)
	if collar < hem:
		return
	var wrist := absf(skel.get_bone_global_rest(skel.find_bone("J_Bip_L_Hand")).origin.x)
	var waist := skel.get_bone_global_rest(skel.find_bone("J_Bip_C_Spine")).origin.y + 0.02
	var chest := skel.get_bone_global_rest(skel.find_bone("J_Bip_C_UpperChest")).origin.y
	for key in materials:
		var m: ShaderMaterial = materials[key]
		if String(key).begins_with("skin") or String(key).begins_with("cloth") or String(key).begins_with("shorts"):
			m.set_shader_parameter("dressed", Vector4(wrist - 0.012, collar, waist, hem))
			m.set_shader_parameter("yoke", chest - 0.055)
			m.set_shader_parameter("cloth", Folk.WRAP_COLOUR)

# The little bow at the front of her waist: loose strips of a few triangles each, which in the dress's own blue read as
# dark slits in it. Found as the dress's small loose pieces there, and drawn in its pale trim, as a bow (FWI-151, 255).
func _ribbon(v: PackedVector3Array, index: PackedInt32Array) -> Array:
	var weld := {}
	var same := PackedInt32Array()
	for p in v:
		var key := Vector3i((p * 4000.0).round())
		if not weld.has(key):
			weld[key] = weld.size()
		same.append(weld[key])
	var group := range(weld.size())
	var top := func(x: int) -> int:
		while group[x] != x:
			group[x] = group[group[x]]
			x = group[x]
		return x
	for t in range(0, index.size(), 3):
		var one: int = top.call(same[index[t]])
		group[top.call(same[index[t + 1]])] = one
		group[top.call(same[index[t + 2]])] = one
	var pieces := {}      # piece -> [its vertices, its box]
	for i in index:
		var piece: int = top.call(same[i])
		if not pieces.has(piece):
			pieces[piece] = [[], AABB(v[i], Vector3.ZERO)]
		pieces[piece][0].append(i)
		pieces[piece][1] = (pieces[piece][1] as AABB).expand(v[i])
	var waist := skel.get_bone_global_rest(skel.find_bone("J_Bip_C_Spine")).origin.y
	var out := {}
	for p in pieces.values():
		var box: AABB = p[1]
		var middle := box.get_center()
		if p[0].size() <= 40 * 3 and box.get_longest_axis_size() < 0.14 and absf(middle.x) < 0.1 and middle.z < 0.0 and absf(middle.y - waist) < 0.12:
			for i in p[0]:
				out[i] = true
	return out.keys()

# the mist is measured on her as she was modelled, so each vertex carries its rest place. The old pearl surfaces are
# invisible in the bath (folk.gd), tens of thousands of triangles drawn for nothing: they are left out.
func _rest_heights(mi: MeshInstance3D, kinds: Array) -> void:
	var mesh := ArrayMesh.new()
	var worn := []
	var kept := []
	for s in mi.mesh.get_surface_count():
		if kinds[s] == "pearl":
			continue
		var a := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var custom := PackedFloat32Array()
		custom.resize(v.size() * 4)
		for i in v.size():
			custom[i * 4] = v[i].x
			custom[i * 4 + 1] = v[i].y
			custom[i * 4 + 2] = v[i].z
		if kinds[s] == "cloth":
			for i in _ribbon(v, a[Mesh.ARRAY_INDEX]):
				custom[i * 4 + 3] = 1.0
				ribbon += 1
		a[Mesh.ARRAY_CUSTOM0] = custom
		var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if a[Mesh.ARRAY_BONES].size() == v.size() * 8:
			flags |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		var parts := [[kinds[s], a[Mesh.ARRAY_INDEX]]]
		if kinds[s] == "skin":
			# any triangle that reaches below the knee goes to the misting surface; it stays solid above mist_top
			var upper := PackedInt32Array()
			var lower := PackedInt32Array()
			var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, index.size(), 3):
				var low := minf(v[index[t]].y, minf(v[index[t + 1]].y, v[index[t + 2]].y))
				var three := PackedInt32Array([index[t], index[t + 1], index[t + 2]])
				if low < knee - 0.03:
					lower.append_array(three)
				else:
					upper.append_array(three)
			parts = [["skin", upper], ["skinmist", lower]]
		for part in parts:
			if part[1].is_empty():
				continue
			a[Mesh.ARRAY_INDEX] = part[1]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mi.mesh.surface_get_material(s))
			worn.append(mi.get_surface_override_material(s))
			kept.append(part[0])
	mi.mesh = mesh
	for s in worn.size():
		mi.set_surface_override_material(s, worn[s])
	kinds.assign(kept)

# ---------------------------------------------------------------- hair, hems, sleeves and legs
func _find_bones() -> void:
	var moving := RegEx.create_from_string(MOVING)
	var depth := {}
	for i in skel.get_bone_count():      # parents come before their children
		var n := skel.get_bone_name(i)
		var kids := skel.get_bone_children(i)
		if moving.search(n) == null or kids.is_empty():
			continue
		var d: int = depth.get(skel.get_bone_parent(i), -1) + 1
		depth[i] = d
		var kind := "hair" if n.begins_with("Hair") else ("skirt" if "Skirt" in n else "sleeve")
		chains.append({"under": depth.has(skel.get_bone_parent(i)), "bone": i, "tip": kids[0], "kind": kind, "depth": d, "swing": Vector3.ZERO, "speed": Vector3.ZERO, "base": Quaternion.IDENTITY, "out": null})
	for n in ["L_LowerLeg", "R_LowerLeg", "L_Foot", "R_Foot", "L_UpperArm", "R_UpperArm", "L_LowerArm", "R_LowerArm"]:
		var i := skel.find_bone("J_Bip_" + n)
		if i >= 0:
			limbs[i] = {"name": n, "base": Quaternion.IDENTITY, "out": null}

# the pose as the others left it: if nobody has touched the bone since our last frame, it still carries our own turn,
# which comes off first, so nothing ever piles up
func _base(i: int, mine: Dictionary) -> void:
	var now := skel.get_bone_pose_rotation(i)
	if mine.out != null and now.is_equal_approx(mine.out):
		now = mine.base
		skel.set_bone_pose_rotation(i, now)
	mine.base = now

# turn a bone by a rotation given in the skeleton's own space
func _turn(i: int, q: Quaternion) -> void:
	var parent := skel.get_bone_parent(i)
	var above := Basis.IDENTITY if parent < 0 else skel.get_bone_global_pose(parent).basis.orthonormalized()
	var local := (above.inverse() * Basis(q) * above).get_rotation_quaternion()
	skel.set_bone_pose_rotation(i, (local * skel.get_bone_pose_rotation(i)).normalized())

func _trail(dt: float) -> void:
	var wind: Vector3 = skel.global_transform.basis.orthonormalized().inverse() * -velocity
	var posed := {}      # bone -> where it is now in the skeleton, worked down each chain: the engine is asked once only
	for c in chains:
		if not c.under:
			var up := skel.get_bone_parent(c.bone)
			if up >= 0 and not posed.has(up):
				posed[up] = skel.get_bone_global_pose(up)
	for c in chains:
		var i: int = c.bone
		_base(i, c)
		var d: float = c.depth
		var gain: float = {"hair": 0.30, "skirt": 0.17, "sleeve": 0.22}[c.kind] * (1.0 if c.kind == "hair" else float_k)
		var most: float = {"hair": 0.34, "skirt": 0.16, "sleeve": 0.22}[c.kind]
		# behind her as she goes, and a slow weightless drift that runs down each lock
		var drift := Vector3(sin(_t * 0.9 + i * 0.53 - d * 0.8), 0, sin(_t * 0.7 + i * 0.31 - d * 0.6)) * (0.055 if c.kind == "hair" else 0.025 * float_k)
		var want: Vector3 = Vector3(wind.x, wind.y * 0.35, wind.z) * gain + drift
		# a looser spring further down the chain, so the end follows late and swings past
		var stiff := 34.0 / (1.0 + d * 0.7)
		c.speed += ((want - c.swing) * stiff - c.speed * sqrt(stiff) * 0.9) * dt
		c.swing = (c.swing + c.speed * dt).limit_length(most)
		var above: Transform3D = posed.get(skel.get_bone_parent(i), Transform3D.IDENTITY)
		var mine: Transform3D = above * skel.get_bone_pose(i)
		var along: Vector3 = mine.basis * skel.get_bone_pose_position(c.tip)
		var axis: Vector3 = along.normalized().cross(c.swing)
		if axis.length() > 0.001:
			var turn := above.basis.orthonormalized()
			var local := (turn.inverse() * Basis(Quaternion(axis.normalized(), axis.length())) * turn).get_rotation_quaternion()
			skel.set_bone_pose_rotation(i, (local * skel.get_bone_pose_rotation(i)).normalized())
			mine = above * skel.get_bone_pose(i)
		posed[i] = mine
		c.out = skel.get_bone_pose_rotation(i)

# afloat, her legs hang and sway one after the other with pointed toes, and her arms drift a little from her sides
func _dangle() -> void:
	for i in limbs:
		var l: Dictionary = limbs[i]
		_base(i, l)
		var side := 1.0 if String(l.name).begins_with("L") else -1.0
		var wave := sin(_t * 1.15 + (0.0 if side > 0.0 else 2.2))
		var q := Quaternion.IDENTITY
		if String(l.name).ends_with("LowerLeg"):
			q = Quaternion(Vector3.RIGHT, -(0.07 + 0.06 * wave + lean.x * 0.9) * float_k)
		elif String(l.name).ends_with("Foot"):
			q = Quaternion(Vector3.RIGHT, -(0.42 + 0.08 * wave) * float_k)
		elif String(l.name).ends_with("UpperArm"):
			# models face -Z, so their left is -X
			q = Quaternion(Vector3(0, 0, 1), -side * (0.07 + 0.035 * wave) * float_k) * Quaternion(Vector3.RIGHT, -lean.x * 0.8 * float_k)
		else:
			q = Quaternion(Vector3.RIGHT, (0.06 + 0.05 * sin(_t * 0.8 + side)) * float_k)
		_turn(i, q)
		l.out = skel.get_bone_pose_rotation(i)

# ---------------------------------------------------------------- the skirt on her lap
# Seated or kneeling, the room's drape lets the front of the skirt fall through her thighs, and her shorts showed over
# it. Here the front panels are laid along the top of each thigh and the side panels along its outer side.
func _find_lap() -> void:
	for side in ["L", "R"]:
		var leg := skel.find_bone("J_Bip_%s_UpperLeg" % side)
		var shin := skel.find_bone("J_Bip_%s_LowerLeg" % side)
		var out := signf(skel.get_bone_global_rest(leg).origin.x)
		# [panel, [how far along the thigh, how far above it, how far outward] for its middle joint and its end]
		for panel in [["Front", [[0.55, 0.118, 0.008], [1.04, 0.088, 0.012]]], ["Side", [[0.48, 0.0, 0.124], [0.94, -0.085, 0.08]]]]:
			var bones := []
			for n in ["0", "1", "2", "2_end"]:
				bones.append(skel.find_bone("J_Sec_%s_Skirt%s%s" % [side, panel[0], n]))
			if not -1 in bones:
				lap.append({"leg": leg, "shin": shin, "out": out, "bones": bones, "at": panel[1], "last": {}})

# take last frame's lap off again before anything else of hers moves the same bones
func _lift_lap() -> void:
	for k in range(_lap_set.size() - 1, -1, -1):
		var c: Dictionary = _lap_set[k]
		skel.set_bone_pose_position(c.bone, skel.get_bone_rest(c.bone).origin)      # nothing else moves a skirt joint
		if skel.get_bone_pose_rotation(c.bone).is_equal_approx(c.out):
			skel.set_bone_pose_rotation(c.bone, c.base)
	_lap_set.clear()

func _lay_lap() -> void:
	lap_k = 0.0
	for c in lap:
		var leg: Transform3D = skel.get_bone_global_pose(c.leg)
		var hip := leg.origin
		var along := skel.get_bone_global_pose(c.shin).origin - hip
		var dir := along.normalized()
		var k := smoothstep(0.4, 1.0, dir.angle_to(Vector3.DOWN))
		lap_k = maxf(lap_k, k)
		if k <= 0.0:
			c.last.clear()
			continue
		# which way her thigh's front and outer side face now
		var turned: Basis = leg.basis.orthonormalized() * skel.get_bone_global_rest(c.leg).basis.orthonormalized().inverse()
		var up := turned * Vector3(0, 0, -1)
		up = (up - dir * up.dot(dir)).normalized()
		var side := turned * Vector3(c.out, 0, 0)
		side = (side - dir * side.dot(dir)).normalized()
		var above: Transform3D = skel.get_bone_global_pose(skel.get_bone_parent(c.bones[0]))
		for j in 3:
			var i: int = c.bones[j]
			var now := skel.get_bone_pose_rotation(i)
			var want := skel.get_bone_rest(i).basis.get_rotation_quaternion()
			if j > 0:
				var at: Array = c.at[j - 1]
				var target: Vector3 = hip + along * at[0] + up * at[1] + side * at[2]
				if j == 2:
					# the lower joint is carried out along her thigh, so the hem reaches her knees instead of riding up
					var from: Array = c.at[0]
					var joint: Vector3 = above.affine_inverse() * (hip + along * from[0] + up * from[1] + side * from[2])
					skel.set_bone_pose_position(i, skel.get_bone_rest(i).origin.lerp(joint, k))
				var mine := above * Transform3D(Basis(want), skel.get_bone_pose_position(i))
				var points: Vector3 = mine.basis * skel.get_bone_pose_position(c.bones[j + 1])
				var swing := Basis(Quaternion(points.normalized(), (target - mine.origin).normalized()))
				var frame := above.basis.orthonormalized()
				want = (frame.inverse() * swing * frame).get_rotation_quaternion() * want
			var set_to := now.slerp(want.normalized(), k).normalized()
			# a recording can swing her thigh right past upright in a few frames, and the aim above then turns over in one:
			# the cloth follows it, never flicks, and never winds further than a skirt could (FWI-73, FWI-116)
			var rest := skel.get_bone_rest(i).basis.get_rotation_quaternion()
			var far := rest.angle_to(set_to)
			if far > LAP_REACH:
				set_to = rest.slerp(set_to, LAP_REACH / far).normalized()
			var was: Quaternion = c.last.get(j, now)
			var turn := was.angle_to(set_to)
			var most := LAP_RATE * get_process_delta_time()
			if turn > most:
				set_to = was.slerp(set_to, most / turn).normalized()
			c.last[j] = set_to
			skel.set_bone_pose_rotation(i, set_to)
			_lap_set.append({"bone": i, "base": now, "out": skel.get_bone_pose_rotation(i)})
			above = above * skel.get_bone_pose(i)

# ---------------------------------------------------------------- the float
func _figure():
	return bath.actors.folk_ids.get("second") if bath.actors != null else null

func _float(dt: float) -> void:
	if _home == null:
		_home = body.transform
	var at := root.global_position
	var v := Vector3.ZERO
	if _last != Vector3.INF and at.distance_to(_last) < 0.6:      # a jump is a cut, not speed
		v = (at - _last) / maxf(dt, 0.001)
	_last = at
	var was := velocity
	velocity = velocity.lerp(v.limit_length(2.0), 1.0 - exp(-9.0 * dt))
	var f = _figure()
	var busy: bool = (bath.pipe_ritual != null and bath.pipe_ritual.active) or (bath.wash != null and bath.wash.get("playing") == true)
	var afloat: bool = f != null and f.pose in ["stand", "glide"] and not busy
	float_k = move_toward(float_k, 1.0 if afloat else 0.0, dt * 1.4)
	dt = minf(dt, 0.05)      # the springs stay steady however long the frame was
	# lean into the way she is going, in her own terms (she faces -Z)
	var own: Vector3 = root.global_basis.orthonormalized().inverse() * velocity
	var push: Vector3 = root.global_basis.orthonormalized().inverse() * ((velocity - was) / maxf(dt, 0.001))
	var want := Vector2(clampf(-own.z * 0.16, -0.1, 0.17), clampf(own.x * 0.14 + push.x * 0.03, -0.12, 0.12))
	want += Vector2(0.012 * sin(_t * 0.61), 0.016 * sin(_t * 0.43 + 1.3))      # never quite still
	lean_speed += ((want * float_k - lean) * 16.0 - lean_speed * 4.2) * dt
	lean += lean_speed * dt
	# her weight: she sags as she sets off, lifts and settles again as she stops
	var sag := clampf(-velocity.length() * 0.035, -0.045, 0.0) + 0.016 * sin(_t * 1.9 + 0.8)
	drop_speed += ((sag * float_k - drop) * 22.0 - drop_speed * 4.0) * dt
	drop += drop_speed * dt
	var pivot := Vector3(0, 0.95, 0)      # about her hips, so her feet trail and her head leads
	var turn := Basis(Vector3.RIGHT, -lean.x) * Basis(Vector3(0, 0, 1), -lean.y)
	body.transform = Transform3D(Basis.IDENTITY, Vector3(0, drop + HOVER * float_k, 0) + pivot) * Transform3D(turn, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivot) * _home

# ---------------------------------------------------------------- mist, motes and her own light
func _puffs(amount: int, life: float, size: float, colour: Color, box: Vector3, rise: Vector2) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.direction = Vector3.UP
	pm.spread = 35.0
	pm.initial_velocity_min = rise.x
	pm.initial_velocity_max = rise.y
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.12
	pm.turbulence_noise_scale = 2.5
	pm.turbulence_influence_min = 0.03
	pm.turbulence_influence_max = 0.09
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	var curve := CurveTexture.new()
	curve.curve = grow
	pm.scale_curve = curve
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.25, Color(1, 1, 1, 1))
	var ramp := GradientTexture1D.new()
	ramp.gradient = g
	pm.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var m := ShaderMaterial.new()      # big ones are lit vapour, small ones specks with a glint in them
	m.shader = preload("res://shaders/magic_vapour.gdshader") if size > 0.1 else preload("res://shaders/magic_mote.gdshader")
	if size > 0.1:
		m.set_shader_parameter("tint", colour)
	else:
		quad.size *= 1.5
		m.set_shader_parameter("tint", Color(colour, 1.0))
		m.set_shader_parameter("power", 1.6)
	quad.material = m
	var p := GPUParticles3D.new()
	p.process_material = pm
	p.draw_pass_1 = quad
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false      # left behind where she was: it trails her
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 5, 6))
	add_child(p)
	return p

func _effects() -> void:
	mist = _puffs(46, 2.4, 0.26, Color(0.4, 0.74, 0.9, 0.2), Vector3(0.16, 0.09, 0.14), Vector2(0.02, 0.09))
	mist.name = "Mist"
	motes = _puffs(22, 3.2, 0.03, Color(0.65, 0.95, 1.0, 0.9), Vector3(0.34, 0.55, 0.28), Vector2(0.03, 0.12))
	motes.name = "Motes"
	lamp = OmniLight3D.new()
	lamp.name = "Glow"
	lamp.light_color = Color(0.5, 0.82, 1.0)
	lamp.light_energy = 0.16
	lamp.light_cull_mask = 0xFFFFF & ~OWN_LAYER
	lamp.omni_range = 1.5
	lamp.omni_attenuation = 1.6
	lamp.light_specular = 0.1
	add_child(lamp)
	for k in 4:
		chimes.append(_voice(Tunes.sample("musicbox", 6), CHIME_DB))
	hummer = _voice(Tunes.sample("flute", 5), HUM_DB)
	for k in 3:
		var p := _puffs(9, 0.9, 0.034, Color(0.72, 0.97, 1.0, 0.95), Vector3(0.2, 0.12, 0.18), Vector2(0.12, 0.34))
		p.name = "Sparks%d" % k
		p.one_shot = true
		p.explosiveness = 0.95
		p.preprocess = 0.0
		p.emitting = false
		sparks.append(p)

# a sound that comes from her, on the effects bus (so its volume and mute are the player's), never above its own level
func _voice(stream: AudioStream, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = &"Effects"
	p.volume_db = db
	p.max_db = db
	p.unit_size = 3.0
	p.max_distance = 12.0
	add_child(p)
	return p

# ---------------------------------------------------------------- her voice
# a line: a chime as a word begins, no closer together than WORD_GAP, for as long as the line takes to say
func speak(line: String) -> void:
	_hush()
	speaking = clampf(line.length() / LETTERS, 0.6, 6.0)
	var last := -WORD_GAP
	for i in line.length():
		var at := i / LETTERS
		if at >= speaking:
			break
		if (i == 0 or line[i - 1] == " ") and at - last >= WORD_GAP:
			_beats.append({"at": at, "kind": "line", "step": SCALE[(hash(line) + i * 7) % SCALE.size()]})
			last = at

func laugh() -> void:
	for k in 4:
		_beats.append({"at": k * 0.17, "kind": "laugh", "step": SCALE[2 + k]})

func hum(sigh := false) -> void:
	_hum = 0.0
	_hum_secs = 1.5 if sigh else 2.0
	_hum_fall = 0.12 if sigh else -0.03
	hummer.pitch_scale = 1.0
	hummer.volume_db = -80.0
	hummer.play()
	_mark("hum")

# she has stopped: nothing more sounds, and what is still ringing dies away
func _hush() -> void:
	speaking = 0.0
	_beats = _beats.filter(func(q): return q.kind != "line")

func _mark(kind: String) -> void:
	rang.append({"t": _t, "kind": kind})
	notes += 1
	if rang.size() > 200:
		rang.pop_front()
	sparks[notes % sparks.size()].restart()

func _ring(q: Dictionary) -> void:
	var p: AudioStreamPlayer3D = chimes[notes % chimes.size()]
	p.volume_db = CHIME_DB
	p.pitch_scale = pow(2.0, q.step / 12.0)
	p.play()
	_flash = 0.45 if q.kind == "line" else 0.55
	_mark(q.kind)

# hear what she is doing: her subtitle, the recorded wash's giggles and sighs, and the pipe
func _listen(dt: float, talk: float, act: String) -> void:
	var label: Label = bath.use.note if bath.use != null else null
	var said: String = label.text if label != null else ""
	if said != _said:
		_said = said
		if said.begins_with("Wynn:") and root.visible:
			speak(said.substr(5).strip_edges())
		else:
			_hush()      # her line has gone, or someone else is speaking
	elif talk > _talk + 1.0 and said == "":
		speak("Mm, well now, so it is.")      # asked to talk with nothing written
	_talk = talk
	var wash = bath.wash
	if wash is BathTake and wash.playing and not wash.take.is_empty():
		if wash.take_name != _take or wash.t < _take_t:
			_take = wash.take_name
			_take_t = -1.0
		for e in wash.take.events:
			if e[0] > _take_t and e[0] <= wash.t and e[1] == "snd" and e[2].size() > 1 and str(e[2][1]) == "wynn":
				match str(e[2][0]):
					"giggle": laugh()
					"sigh": hum(true)
		_take_t = wash.t
	else:
		_take = ""
	if act != _act:
		if act == "laugh":
			laugh()
		elif act == "bliss":
			hum()
	# sound what has come due
	_flash *= exp(-6.0 * dt)
	for i in range(_beats.size() - 1, -1, -1):
		_beats[i].at -= dt
	while not _beats.is_empty() and _beats[0].at <= 0.0:
		_ring(_beats.pop_front())
	speaking = maxf(0.0, speaking - dt)
	var head := _joint("J_Bip_C_Head")
	var quiet := speaking <= 0.0 and _beats.is_empty()
	for p: AudioStreamPlayer3D in chimes:
		p.global_position = head
		if quiet and p.playing:
			p.volume_db -= dt * 110.0
			if p.volume_db < -70.0:
				p.stop()
	hummer.global_position = head
	if _hum >= 0.0:
		_hum += dt
		var u := _hum / _hum_secs
		if u >= 1.0 or not root.visible:
			_hum = -1.0
			hummer.stop()
		else:
			var swell := sin(PI * u)
			hummer.volume_db = HUM_DB + linear_to_db(maxf(swell, 0.001))
			hummer.pitch_scale = (1.0 - _hum_fall * u) * (1.0 + 0.012 * sin(_hum * TAU * 5.2))
			_flash = maxf(_flash, 0.32 * swell)

func _joint(bone: String) -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone)).origin

# Look at her a moment and she knows it (FWI-165): her light comes up a little, her motes drift your way, and if nobody has
# spoken for a while, one soft note. Keep looking and she grows used to it, and it settles.
const NOTICE_AFTER := 0.7        # seconds of being looked at
const NOTICE_LONG := 7.0         # and how long it holds
const NOTICE_QUIET := 12.0       # no note this soon after her last sound
const NOTICE_AGAIN := 30.0       # or after the last such note
var noticed := 0.0               # 0 to 1
var _looked := 0.0
var _noted := -100.0
func _notice(dt: float) -> float:
	var cam := get_viewport().get_camera_3d()
	var want := 0.0
	var to_you := Vector3.ZERO
	if cam != null and root.visible and skel != null:
		var chest := _joint("J_Bip_C_UpperChest")
		var way := chest - cam.global_position
		var far := way.length()
		var straight := -cam.global_basis.z.dot(way / maxf(far, 0.01))
		if far < 5.0 and straight > cos(clampf(0.34 / maxf(far, 0.5), 0.09, 0.4)):
			_looked += dt
		else:
			_looked = maxf(0.0, _looked - dt * 3.0)
			if _looked > NOTICE_LONG:
				_looked = NOTICE_LONG
		if _looked > NOTICE_AFTER:
			want = 1.0 - 0.7 * smoothstep(NOTICE_LONG, NOTICE_LONG + 5.0, _looked)
			if _t - _noted > NOTICE_AGAIN and speaking <= 0.0 and _beats.is_empty() and _t > NOTICE_QUIET and (rang.is_empty() or _t - float(rang[-1].t) > NOTICE_QUIET):
				_noted = _t
				_beats.append({"at": 0.0, "kind": "notice", "step": SCALE[1]})
		to_you = -way / maxf(far, 0.01)
	noticed = lerpf(noticed, want, 1.0 - exp(-(3.0 if want > noticed else 1.2) * dt))
	(motes.process_material as ParticleProcessMaterial).gravity = to_you * 0.16 * noticed
	return noticed

# the little candles on the bath's rim feel her go by: their flames lean from her and turn blue at the heart
const FLAME := Vector3(1.0, 0.48, 0.12)
const COLD_FLAME := Vector3(0.34, 0.62, 1.0)
var _flames := []                # {node, at, k}
func _candles_feel(dt: float) -> void:
	if _flames.is_empty():
		var fix: Node = bath.get("mesh_fix") if bath.get("mesh_fix") is Node else null
		if fix == null:
			for c in bath.get_children():
				if c.get("rim_flames") is Array:
					fix = c
		if fix == null or fix.rim_flames.is_empty():
			return
		for f in fix.rim_flames:
			_flames.append({"node": f, "at": f.position, "k": 0.0, "set": 0.0})
	var her := _joint("J_Bip_C_Hips") if root.visible else Vector3(0, -99, 0)
	for f in _flames:
		var n: Node3D = f.node
		var away: Vector3 = n.global_position - her
		away.y = 0.0
		var want := (1.0 - smoothstep(0.45, 1.15, away.length())) if her.y > -50.0 else 0.0
		f.k = lerpf(f.k, want, 1.0 - exp(-2.5 * dt))
		if absf(f.k - f.set) < 0.004 and f.k < 0.02:
			continue
		f.set = f.k
		n.position = f.at + away.normalized() * 0.009 * f.k * (0.75 + 0.25 * sin(_t * 9.0 + f.at.x * 31.0)) - Vector3(0, 0.003 * f.k, 0)
		(n.material_override as ShaderMaterial).set_shader_parameter("tint", FLAME.lerp(COLD_FLAME, 0.85 * f.k))

func _answer(dt: float) -> void:
	var f = _figure()
	var talking: float = clampf(speaking * 2.0, 0.0, 1.0)
	var want := 1.0 + 0.11 * sin(_t * 1.5) + 0.04 * sin(_t * 3.7)      # a slow pulse, like breath
	want += talking * 0.06
	want += 0.3 * _notice(dt)
	var pipe = bath.pipe_ritual
	var smoking: bool = pipe != null and pipe.active
	var act: String = pipe.acting.doing("wynn") if smoking and pipe.acting != null else ""
	match act:
		"draw": want -= 0.28      # she draws her light in with the smoke
		"hold": want += 0.1
		"blow", "bliss": want += 0.45
		"laugh": want += 0.15
		"cough": want += 0.5 * sin(_t * 31.0)      # it flickers
	if act != _act and act in ["blow", "cough"]:
		motes.restart()
	_listen(dt, f.talk if f != null else 0.0, act)
	_act = act
	_calm = lerpf(_calm, want, 1.0 - exp(-8.0 * dt))
	energy = _calm + _flash      # a note lights her at once, with no smoothing between
	var folded := 0.0      # shins folded back under her: kneeling, or hovering knelt over the water (FWI-166)
	for side in ["L", "R"]:
		var hip := _joint("J_Bip_%s_UpperLeg" % side)
		var knee_at := _joint("J_Bip_%s_LowerLeg" % side)
		var ankle := _joint("J_Bip_%s_Foot" % side)
		folded = maxf(folded, smoothstep(1.85, 2.35, (knee_at - hip).angle_to(ankle - knee_at)))
	fold = lerpf(fold, folded, 1.0 - exp(-6.0 * dt))
	for key in materials:
		materials[key].set_shader_parameter("energy", energy)
		materials[key].set_shader_parameter("fold", fold)
	lamp.light_energy = 0.16 * energy
	lamp.global_position = _joint("J_Bip_C_Chest") - root.global_basis.z.normalized() * 0.25
	# the mist gathers where her legs come apart; over the bath it lies spread on the water
	var feet := (_joint("J_Bip_L_Foot") + _joint("J_Bip_R_Foot")) * 0.5
	var shins := (_joint("J_Bip_L_LowerLeg") + _joint("J_Bip_R_LowerLeg")) * 0.5
	var at := feet.lerp(shins, 0.25)
	var over_water: bool = at.x > 2.0 and at.x < 4.4 and at.z > 1.3 and at.z < 4.5 and at.y < BathWater.WATER_Y + 0.12
	var pm := mist.process_material as ParticleProcessMaterial
	if over_water:
		at.y = BathWater.WATER_Y + 0.05
	pm.emission_box_extents = Vector3(0.34, 0.015, 0.34) if over_water else Vector3(0.14, 0.09, 0.14)
	mist.global_position = at
	motes.global_position = _joint("J_Bip_C_Spine")
	# quiet at the herb tray, so nothing drifts over the tray or a face (FWI-102); fuller when she moves or speaks
	mist.amount_ratio = 0.4 if smoking else clampf(0.6 + velocity.length() * 0.6, 0.0, 1.0)
	motes.amount_ratio = (1.0 if act in ["blow", "cough", "laugh"] else 0.25) if smoking else clampf(0.4 + 0.6 * maxf(talking, velocity.length()), 0.0, 1.0)
	motes.speed_scale = 1.0 + _flash * 1.6

func _process(dt: float) -> void:
	dt = minf(dt, 0.15)
	_float(dt)
	_t += dt
	var from := Time.get_ticks_usec()
	_lift_lap()
	_trail(minf(dt, 0.05))
	_dangle()
	_lay_lap()
	_answer(dt)
	_candles_feel(dt)
	spent += Time.get_ticks_usec() - from
	frames += 1
