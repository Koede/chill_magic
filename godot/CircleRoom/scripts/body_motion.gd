extends RefCounted
## How a person moves, worked out on their own skeleton: no clips, so any figure can use it and no two move alike.
##   legs    a walk driven by the length of the stride. A foot on the ground stays exactly where it landed until it lifts; the
##           hips rise, sway and turn over it, the heel peels off and the next heel strikes. Standing, a foot that is out of place
##           takes a step. Two-bone IK, solved in the skeleton's own space.
##   trunk   breathing, weight moved from one leg to the other, a shoulder line that turns against the hips
##   head    a gaze in the figure's own frame: the eyes jump to it, the head comes after, and both hold still while the body moves
##   face    blinks, lids that follow the eyes, a small smile, and a mouth shaped by the vowels of what is being said
##   arms    a loose swing, and gestures (GESTURES) blended over it
## npc_idle.gd decides what a resident does; this only does it. Everything is laid over the pose the figure had when it was made.
## Angles: figures face -Z, left is -X. A turn about +X lifts what points forward and carries a hanging arm forward.

## the names the same bone has in the rigs we may be given: VRM (VRoid), Mixamo, Unreal and MetaHuman, Godot's humanoid
const NAMES := {
	"hips": ["J_Bip_C_Hips", "Hips", "pelvis"], "spine": ["J_Bip_C_Spine", "Spine", "spine_01"], "chest": ["J_Bip_C_Chest", "Spine1", "spine_03", "Chest"],
	"upper": ["J_Bip_C_UpperChest", "Spine2", "spine_05", "UpperChest"], "neck": ["J_Bip_C_Neck", "Neck", "neck_01"], "head": ["J_Bip_C_Head", "Head", "head"],
	"eye": ["J_Adj_%s_FaceEye", "*Eye", "FACIAL_%s_Eye", "eye_%s"], "clav": ["J_Bip_%s_Shoulder", "*Shoulder", "clavicle_%s"],
	"arm": ["J_Bip_%s_UpperArm", "*Arm", "upperarm_%s", "*UpperArm"], "fore": ["J_Bip_%s_LowerArm", "*ForeArm", "lowerarm_%s", "*LowerArm"],
	"hand": ["J_Bip_%s_Hand", "*Hand", "hand_%s"], "thigh": ["J_Bip_%s_UpperLeg", "*UpLeg", "thigh_%s", "*UpperLeg"],
	"shin": ["J_Bip_%s_LowerLeg", "*Leg", "calf_%s", "*LowerLeg"], "foot": ["J_Bip_%s_Foot", "*Foot", "foot_%s"], "toe": ["J_Bip_%s_ToeBase", "*ToeBase", "ball_%s", "*Toes"],
}
const SHAPES := {
	"shut": ["Fcl_EYE_Close", "eyeBlinkLeft", "eyeBlinkRight"], "a": ["Fcl_MTH_A", "jawOpen"], "i": ["Fcl_MTH_I", "mouthStretchLeft", "mouthStretchRight"],
	"u": ["Fcl_MTH_U", "mouthPucker"], "e": ["Fcl_MTH_E", "mouthLowerDownLeft", "mouthLowerDownRight"], "o": ["Fcl_MTH_O", "mouthFunnel"],
	"smile": ["Fcl_MTH_Fun", "mouthSmileLeft", "mouthSmileRight"], "brow": ["Fcl_BRW_Surprised", "browInnerUp"],
}
const SIDES := ["L", "R"]
const SX := {"L": -1.0, "R": 1.0}
const EYE_MAX := Vector2(0.165, 0.11)       # how far an eye can turn in its socket before the iris meets the lid (radians)

## arm shapes: for each arm [raised forward, out from the side, turned in, elbow, wrist], in degrees from hanging.
## "beat" moves with speech; "secs" is how long it is held (least, most).
const GESTURES := {
	"clasp": {"L": [2, 3, 44, 50, 0], "R": [4, 3, 44, 46, 0], "secs": [7.0, 16.0]},
	"cuff": {"L": [8, 4, 34, 70, -6], "R": [12, 4, 48, 60, 8], "secs": [2.2, 3.6], "fuss": true},
	"belt": {"R": [-14, 17, 62, 80, 8], "secs": [5.0, 11.0]},
	"lap": {"L": [12, 4, 32, 30, 0], "R": [13, 4, 34, 28, 0], "secs": [1e9, 1e9]},
	"talk_one": {"R": [16, 7, 16, 74, -14], "secs": [1e9, 1e9], "beat": true},
	"talk_both": {"L": [14, 7, 14, 66, -12], "R": [17, 7, 18, 72, -14], "secs": [1e9, 1e9], "beat": true},
	"wave": {"R": [38, 30, -24, 112, 0], "secs": [1.5, 1.9], "wave": true},
}

var fig: Node3D
var skel: Skeleton3D
var rng := RandomNumberGenerator.new()
var b := {}                     # "thigh_L" -> bone index
var rest := {}                  # bone key -> its own rotation in the standing pose
var par := {}                   # bone key -> how its parent sits in the figure's frame
var t := 0.0
var legs := false               # has legs to stand on, and stands on them
var upright := true

# what the brain asks for, every frame
var v := 0.0                    # metres a second over the ground
var go := Vector3.ZERO          # the way it is going (world, flat)
var gaze := Vector2.ZERO        # where the eyes want to be: yaw (left is +) and pitch (up is +) in the figure's frame
var smile := 0.0
var look_rate := 1.0            # how briskly the head comes round

# legs
var feet := {}                  # "L" -> {at, yaw, s, from, from_yaw, roll}
var phase := 0.0
var walk := 0.0                 # 0 standing, 1 in full walk
var fwd_s := Vector3(0, 0, -1)
var up_s := Vector3.UP
var hipw := 0.08
var len1 := 0.4
var len2 := 0.4
var g := {}                     # bone key -> its transform in the skeleton in the standing pose (legs only)
var root_g := Transform3D.IDENTITY
var unit := 1.0                 # metres to one skeleton unit
var height := 1.6
var steps := 0                  # footfalls so far (a check reads it)
var fell := false               # a foot came down this frame: where the sound goes
var _last := Vector3.INF
var ground := Callable()        # Vector3 (world) -> the height of the floor there, or none: the floor is where the figure stands
var sunk := 0.0                 # metres the figure is above its floor: up on its toes
var still := false              # held close: no moving the weight about
var airs := 1.0                 # how much of the breath shows here
# trunk
var lean := 0.0                 # which leg carries the weight: -1 left, 1 right
var lean_v := 0.0
var lean_to := 0.0
var lean_next := 2.0
var pitch_in := 0.0             # leaning into a start, back from a stop
var _v_was := 0.0
var puff := 0.0                 # breath, quicker after a walk
var breath := 0.0
# head and eyes
var head := Vector2.ZERO
var head_v := Vector2.ZERO
var eye := Vector2.ZERO
var eye_goal := Vector2.ZERO
var dart := Vector2.ZERO
var dart_next := 0.5
# face
var faces := []                 # [mesh, {shape: [indices]}]
var blink_next := 2.0
var blink := -1.0
var blink_twice := false
var shut := 0.0
var mouth := {"a": 0.0, "i": 0.0, "u": 0.0, "e": 0.0, "o": 0.0}
var _smile := 0.0
var words := ""
var said := 0.0
# arms
var held := {"L": false, "R": false}          # carrying something: that arm swings little and does not gesture
var gesture := ""
var gest_left := 0.0
var gest_w := {"L": 0.0, "R": 0.0}
var gest_now := {"L": [0.0, 0.0, 0.0, 0.0, 0.0], "R": [0.0, 0.0, 0.0, 0.0, 0.0]}
var me := {}                    # what is this one's own: pace, step, stance, arms

static func bone_of(sk: Skeleton3D, key: String) -> int:
	var side := ""
	var k := key
	if key.ends_with("_L") or key.ends_with("_R"):
		side = key.right(1)
		k = key.left(-2)
	for n: String in NAMES[k]:
		var name_ := n
		if n.contains("%s"):
			name_ = n % (side if n.begins_with("J_") or n.begins_with("FACIAL") else side.to_lower())
		elif n.begins_with("*"):
			name_ = ("Left" if side == "L" else "Right") + n.substr(1)
		for pre in ["", "mixamorig_", "mixamorig:"]:
			var i := sk.find_bone(pre + name_)
			if i >= 0:
				return i
	return -1

## null when the figure has no skeleton we know. `seed_` keeps a person moving like themselves from one visit to the next.
static func make(figure: Node3D, seed_ := 0) -> RefCounted:
	var sk: Skeleton3D = null
	for n in figure.find_children("*", "Skeleton3D", true, false):
		sk = n
		break
	if sk == null or bone_of(sk, "hips") < 0:
		return null
	var m = new()
	m._setup(figure, sk, seed_)
	return m

func _setup(figure: Node3D, sk: Skeleton3D, seed_: int) -> void:
	fig = figure
	skel = sk
	rng.seed = seed_ if seed_ != 0 else randi()
	t = rng.randf() * 40.0
	me = {"step": rng.randf_range(0.94, 1.07), "stance": rng.randf_range(0.0, 0.018), "swing": rng.randf_range(0.75, 1.25), "sway": rng.randf_range(0.8, 1.25),
		"toes": rng.randf_range(0.06, 0.17), "breath": rng.randf_range(0.21, 0.29), "roll": rng.randf_range(0.8, 1.2), "lids": rng.randf_range(0.0, 0.06)}
	var to_fig := fig.global_basis.orthonormalized().inverse()
	var turn := to_fig * skel.global_basis.orthonormalized()          # skeleton to figure
	var keys := ["hips", "spine", "chest", "upper", "neck", "head"]
	for k in ["eye", "clav", "arm", "fore", "hand", "thigh", "shin", "foot", "toe"]:
		keys.append(k + "_L")
		keys.append(k + "_R")
	for k in keys:
		var i := bone_of(skel, k)
		if i < 0:
			continue
		b[k] = i
		rest[k] = skel.get_bone_pose_rotation(i)
		var p := skel.get_bone_parent(i)
		par[k] = (turn * (skel.get_bone_global_pose(p).basis.orthonormalized() if p >= 0 else Basis.IDENTITY)).get_rotation_quaternion()
		g[k] = skel.get_bone_global_pose(i)
	fwd_s = (turn.inverse() * Vector3(0, 0, -1)).normalized()
	up_s = (turn.inverse() * Vector3.UP).normalized()
	unit = skel.global_basis.get_scale().y
	_legs_setup()
	for n in fig.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.mesh is ArrayMesh or mi.mesh.get_blend_shape_count() == 0:
			continue
		var has := {}
		for s in SHAPES:
			var at := []
			for name_ in SHAPES[s]:
				var j := mi.find_blend_shape_by_name(name_)
				if j >= 0:
					at.append(j)
			if not at.is_empty():
				has[s] = at
		if not has.is_empty():
			faces.append([mi, has])
	for a in skel.get_children():
		if a is BoneAttachment3D and str(a.name).begins_with("Prop_"):
			for s in SIDES:
				if b.get("hand_" + s, -1) == skel.find_bone(a.bone_name):
					held[s] = true
	blink_next = rng.randf_range(0.5, 4.0)
	lean_to = 1.0 if rng.randf() < 0.5 else -1.0

func _legs_setup() -> void:
	for k in ["thigh", "shin", "foot"]:
		if not (b.has(k + "_L") and b.has(k + "_R")):
			return
	var hi := skel.get_bone_parent(b.hips)
	root_g = skel.get_bone_global_pose(hi) if hi >= 0 else Transform3D.IDENTITY
	var u: Vector3 = g.thigh_L.origin
	var k_: Vector3 = g.shin_L.origin
	var a: Vector3 = g.foot_L.origin
	len1 = u.distance_to(k_)
	len2 = k_.distance_to(a)
	upright = (k_ - u).normalized().dot(up_s) < -0.85 and (a - k_).normalized().dot(up_s) < -0.8
	legs = upright
	hipw = absf((g.foot_R.origin - g.foot_L.origin).dot(fwd_s.cross(up_s))) * 0.5
	if b.has("head"):
		height = ((g.head.origin as Vector3).dot(up_s) * unit) * 1.13
	for s in SIDES:
		var f: Vector3 = g["foot_" + s].origin
		var toe: Vector3 = g["toe_" + s].origin if b.has("toe_" + s) else f + fwd_s * 0.11 - up_s * 0.06
		g["ball_" + s] = f - toe                 # from the ball of the foot up to the ankle
	plant()

# ------------------------------------------------------------------ the legs

func _yaw() -> float:
	return fig.global_rotation.y

## where a foot stands when nothing is asked of it (world), on the ground the figure stands on
func _home(s: String) -> Vector3:
	var y := Basis(Vector3.UP, _yaw())
	var p := fig.global_position + y * Vector3(SX[s] * (hipw * unit + me.stance), 0.0, 0.0)
	return _down(p)

func _down(p: Vector3) -> Vector3:
	var y := fig.global_position.y - sunk
	if ground.is_valid():
		var h: float = ground.call(p)
		if absf(h - y) < 0.45:          # the floor under that foot, unless it is another floor altogether
			y = h
	return Vector3(p.x, y, p.z)

## both feet under the body at once: it has just been put here
func plant() -> void:
	for s in SIDES:
		feet[s] = {"at": _home(s), "yaw": _yaw() - SX[s] * me.toes, "s": -1.0, "from": Vector3.ZERO, "to": Vector3.INF, "from_yaw": 0.0, "roll": 0.0, "lift": 0.0, "secs": 0.34, "down": _home(s).y}
	_last = fig.global_position
	walk = 0.0

func step_len() -> float:
	return clampf(0.415 * height * me.step * pow(maxf(v, 0.25) / 1.35, 0.5), 0.2, 1.05)

var _dt := 0.0
func _feet(dt: float) -> void:
	fell = false
	_dt = dt
	var here := fig.global_position
	if _last == Vector3.INF or here.distance_to(_last) > 0.5:
		plant()
	_last = here
	var was := walk > 0.0
	var moving := v > (0.12 if was else 0.2)
	var duty := lerpf(0.66, 0.56, clampf(v / 2.2, 0.0, 1.0))
	var rate := v / (2.0 * step_len())            # strides a second
	if moving and not was:
		# set off on the foot already in the air, or the one the weight is not on
		var first := "L" if (feet.L.s >= 0.0 or (feet.R.s < 0.0 and lean > 0.0)) else "R"
		phase = duty + maxf(0.0, feet[first].s) * (1.0 - duty) + (0.0 if first == "L" else 0.5)
	walk = move_toward(walk, 1.0 if moving else 0.0, dt * (3.5 if moving else 3.0))
	if moving:
		# a foot left too far behind (she set off fast, or turned over it) hurries the step that frees it
		var late := 0.0
		for s in SIDES:
			if feet[s].s < 0.0:
				var gap: Vector3 = _home(s) - feet[s].at
				late = maxf(late, gap.dot(go) - 0.62 * maxf(0.6, step_len()))
		phase = fposmod(phase + rate * dt * (1.0 + clampf(late * 12.0, 0.0, 2.5)), 1.0)
		if feet.L.s < 0.0 and feet.R.s < 0.0:      # left right behind, off a ledge or a seat: it steps now, whoever's turn it was
			for s in SIDES:
				if (_home(s) - (feet[s].at as Vector3)).dot(go) > 0.85 * maxf(0.6, step_len()):
					phase = fposmod(duty + 0.001 - (0.0 if s == "L" else 0.5), 1.0)
		for s in SIDES:
			var f: Dictionary = feet[s]
			var u := fposmod(phase + (0.0 if s == "L" else 0.5), 1.0)
			var land := _home(s) + go * (v * duty / maxf(rate, 0.01) * 0.5)
			if u >= duty:
				land = _down(land + go * (v * (1.0 - u) / maxf(rate, 0.01)))
				if f.s < 0.0:
					_lift(f)
				f.s = (u - duty) / (1.0 - duty)
				_fly(s, f, land, 0.055 + 0.02 * clampf(v - 1.0, 0.0, 1.0), _swing_roll(f.s))
			else:
				if f.s >= 0.0:
					_land(f, Vector3(land.x, f.at.y, land.z) if f.s < 0.5 else f.at)
				var w := u / duty
				f.roll = -_strike() * (1.0 - smoothstep(0.0, 0.16, w)) + _push() * pow(smoothstep(0.5, 1.0, w), 1.6)
				f.lift = 0.0
				f.at.y = move_toward(f.at.y, _down(f.at).y, dt * 1.6)
				if (f.at as Vector3).distance_to(_home(s)) > 1.9 * maxf(0.6, step_len()):      # the body was carried on without it
					_lift(f)
					f.s = -1.0
					f.at = land
	else:
		var busy: bool = feet.L.s >= 0.0 or feet.R.s >= 0.0
		if not busy:
			var worst := ""
			var most := 1.0
			for s in SIDES:
				var f: Dictionary = feet[s]
				var off := Vector2(f.at.x - _home(s).x, f.at.z - _home(s).z).length()
				var twist := absf(wrapf(f.yaw - (_yaw() - SX[s] * me.toes), -PI, PI))
				var bad := maxf(off / 0.055, twist / 0.34)
				if bad > most:
					most = bad
					worst = s
			if worst != "":
				_lift(feet[worst])
				feet[worst].s = 0.0
				feet[worst].secs = clampf(0.3 + 0.03 * most, 0.3, 0.44)
		for s in SIDES:
			var f: Dictionary = feet[s]
			if f.s >= 0.0:
				f.s = minf(1.0, f.s + dt / f.secs)
				_fly(s, f, _home(s), 0.03, move_toward(f.roll, 0.16 * sin(PI * f.s), dt * 3.0))
				if f.s >= 1.0:
					_land(f, f.at)
			else:
				f.roll = move_toward(f.roll, asin(clampf(sunk / (0.125 * unit), 0.0, 0.8)), dt * 2.5)      # up on its toes
				f.lift = 0.0
				f.at.y = lerpf(f.at.y, _home(s).y, 1.0 - exp(-8.0 * dt))

	# turned further than a hip will go over a planted foot: it swivels on its ball and comes round with her
	for s in SIDES:
		var f: Dictionary = feet[s]
		var out: float = _yaw() - SX[s] * me.toes
		var twist: float = wrapf(f.yaw - out, -PI, PI)
		if absf(twist) > 1.2:
			f.yaw = out + clampf(twist, -1.2, 1.2)

func _strike() -> float:
	return 0.3 * clampf(v, 0.0, 1.3) * me.roll

func _push() -> float:
	return 0.62 * clampf(v * 0.9, 0.0, 1.2) * me.roll

func _swing_roll(s: float) -> float:
	return lerpf(_push(), -_strike(), smoothstep(0.05, 0.85, s))

func _lift(f: Dictionary) -> void:
	f.from = f.at
	f.to = Vector3.INF
	f.from_yaw = f.yaw
	f.down = f.at.y

func _fly(s: String, f: Dictionary, land: Vector3, high: float, roll: float) -> void:
	var k := smoothstep(0.0, 1.0, f.s)
	# where it will land comes up or down with what is under it, and never in one jump as it crosses a step's edge
	f.down = move_toward(f.down, land.y, _dt * 2.4)
	land.y = f.down
	# and when they stop or turn in the middle of a step, the foot is led to its new place, not put there
	if f.to == Vector3.INF:
		f.to = land
	f.to = (f.to as Vector3).move_toward(land, _dt * (1.2 + 1.5 * v))
	f.to.y = land.y
	land = f.to
	f.at = (f.from as Vector3).lerp(land, k)
	f.yaw = lerp_angle(f.from_yaw, _yaw() - SX[s] * me.toes * (1.0 - 0.5 * walk), k)
	f.lift = high * pow(sin(PI * f.s), 1.3) + absf(land.y - (f.from as Vector3).y) * 0.5 * sin(PI * f.s)      # higher over a stair's edge
	f.roll = roll

func _land(f: Dictionary, at: Vector3) -> void:
	f.at = at
	f.s = -1.0
	f.lift = 0.0
	steps += 1
	fell = true

## a frame from a bone's direction and the axis its knee turns on: the same axis for both bones, so neither can flip over
static func _frame(d: Vector3, axis: Vector3) -> Basis:
	var y := d.normalized()
	var x := (axis - y * axis.dot(y)).normalized()
	return Basis(x, y, x.cross(y))

## hips first, then each leg bent to reach its foot
func _pose_legs(dt: float) -> void:
	var inv := skel.global_transform.affine_inverse()
	var right := fwd_s.cross(up_s).normalized()
	var w := smoothstep(0.0, 1.0, walk)
	var duty := lerpf(0.66, 0.56, clampf(v / 2.2, 0.0, 1.0))
	var q := clampf(v / 1.3, 0.3, 1.5)
	# the walk's own rise, sway, list and turn; standing, the weight on one leg
	var mid := TAU * (phase - duty * 0.5)
	var rise := (-0.009 - 0.014 * q + 0.012 * q * cos(2.0 * mid)) * w - 0.006 * absf(lean) * (1.0 - w) - 0.004
	var side: float = -0.020 * me.sway * cos(mid) * w + (0.030 * me.sway * lean + 0.003 * sin(t * 0.83) + 0.002 * sin(t * 1.71)) * (1.0 - w)
	var fore := (0.004 * sin(t * 0.61 + 1.0)) * (1.0 - w)
	var list: float = -0.05 * me.sway * cos(mid) * w + 0.045 * lean * (1.0 - w)        # the hip over the standing leg rides higher
	var turn := -0.075 * q * cos(TAU * phase) * w + 0.03 * lean * (1.0 - w)
	hip_turn = turn
	hip_list = list
	var hips_b := Basis(up_s, turn) * Basis(-fwd_s, list)
	var hips: Transform3D = g.hips
	var at: Vector3 = hips.origin + (up_s * rise + right * side + fwd_s * fore) / unit
	# where each ankle has to be
	var ankle := {}
	var foot_b := {}
	var drop := 0.0
	for s in SIDES:
		var f: Dictionary = feet[s]
		var p: Vector3 = inv * ((f.at as Vector3) + Vector3(0, f.lift, 0))
		p += up_s * (g["foot_" + s].origin as Vector3).dot(up_s)
		var y := Basis(up_s, wrapf(f.yaw - _yaw(), -PI, PI))
		var r := Basis(right, -f.roll)
		var arm: Vector3 = g["ball_" + s] if f.roll > 0.0 else up_s * (g["foot_" + s].origin as Vector3).dot(up_s) + fwd_s * (0.045 / unit)
		p += y * (r * arm - arm)
		ankle[s] = p
		foot_b[s] = y * r
		# the hips come down far enough for a foot on the ground to be reached
		var u: Vector3 = at + hips_b * ((g["thigh_" + s].origin as Vector3) - hips.origin)
		var d := p - u
		var down := -d.dot(up_s)
		# no foot rides up near the hip, however far the floor has dropped away from the one still on the ledge: the leg
		# folds as far as it comfortably goes, and then the foot comes down with her
		var least: float = (len1 + len2) * 0.56
		if down < least + 0.12:
			var eased: float = least + 0.12 * exp((down - least - 0.12) / 0.12)
			p -= up_s * (eased - down)
			ankle[s] = p
			down = eased
		var flat := (d + up_s * down).length()
		var can := sqrt(maxf(0.01, pow((len1 + len2) * 0.994, 2.0) - flat * flat))
		if f.s < 0.0:
			drop = maxf(drop, down - can)
		elif f.s > 0.5:      # and they start down before it lands, not when it does
			drop = maxf(drop, (down - can) * smoothstep(0.5, 1.0, f.s))
	hip_drop = lerpf(hip_drop, drop, 1.0 - exp(-22.0 * dt)) if drop < hip_drop else minf(drop, hip_drop + 1.4 * dt)
	at -= up_s * minf(hip_drop, 0.3)
	var hips_g := Transform3D(hips_b * hips.basis, at)
	var loc := root_g.affine_inverse() * hips_g
	skel.set_bone_pose_position(b.hips, loc.origin)
	skel.set_bone_pose_rotation(b.hips, loc.basis.orthonormalized().get_rotation_quaternion())
	for s in SIDES:
		var u0: Vector3 = g["thigh_" + s].origin
		var k0: Vector3 = g["shin_" + s].origin
		var a0: Vector3 = g["foot_" + s].origin
		var u: Vector3 = at + hips_b * (u0 - hips.origin)
		var d: Vector3 = ankle[s] - u
		var l := clampf(d.length(), (len1 + len2) * 0.5, (len1 + len2) * 1.2)
		# a leg in the air never snaps straight: it runs out of length softly (a knee near straight moves a long way for a little reach)
		var all := len1 + len2
		var soft: float = all * (0.003 + 0.07 * sin(PI * clampf(feet[s].s, 0.0, 1.0)))
		if l > all - soft:
			l = all - soft * exp(-(l - all + soft) / soft)
		d = d.normalized()
		var along := (len1 * len1 - len2 * len2 + l * l) / (2.0 * l)
		var out := sqrt(maxf(0.0, len1 * len1 - along * along))
		# the knee points between the way the hips face and the way the foot does
		var pole := (hips_b * fwd_s + (Basis(up_s, wrapf(feet[s].yaw - _yaw(), -PI, PI)) * fwd_s)).normalized()
		var n := (pole - d * pole.dot(d)).normalized()
		var knee := u + d * along + n * out
		var axis := d.cross(n)
		var axis0 := (a0 - u0).normalized().cross(fwd_s).normalized()
		var qt := _frame(knee - u, axis) * _frame(k0 - u0, axis0).inverse()
		var qs := _frame(u + d * l - knee, axis) * _frame(a0 - k0, axis0).inverse()
		var tb: Basis = qt * g["thigh_" + s].basis
		var sb: Basis = qs * g["shin_" + s].basis
		var fb: Basis = foot_b[s] * g["foot_" + s].basis
		_local("thigh_" + s, hips_g.basis, tb)
		_local("shin_" + s, tb, sb)
		_local("foot_" + s, sb, fb)
		if b.has("toe_" + s):      # the toes stay flat on the floor while the heel comes up
			var roll: float = maxf(0.0, feet[s].roll) * (1.0 - clampf(feet[s].s * 2.0, 0.0, 1.0))
			_local("toe_" + s, fb, foot_b[s] * Basis(right, roll) * g["toe_" + s].basis)

var hip_turn := 0.0
var hip_list := 0.0
var hip_drop := 0.0

func _local(k: String, parent: Basis, want: Basis) -> void:
	skel.set_bone_pose_rotation(b[k], (parent.orthonormalized().inverse() * want.orthonormalized()).get_rotation_quaternion())

# ------------------------------------------------------------------ everything above the hips

## a turn given in the figure's frame, over the standing pose
func _add(k: String, q: Quaternion) -> void:
	if b.has(k):
		var p: Quaternion = par[k]
		skel.set_bone_pose_rotation(b[k], p.inverse() * q * p * rest[k])

static func _q(x: float, y := 0.0, z := 0.0) -> Quaternion:
	return Quaternion(Vector3.UP, y) * Quaternion(Vector3.RIGHT, x) * Quaternion(Vector3.BACK, z)

func _trunk(dt: float) -> void:
	# the weight goes over to the other leg now and then: a slow, slightly overshooting move
	lean_next -= dt
	if lean_next <= 0.0:
		lean_next = rng.randf_range(5.0, 14.0)
		var r := rng.randf()
		lean_to = 0.0 if r < 0.18 else (-signf(lean_to) if lean_to != 0.0 else (1.0 if r < 0.6 else -1.0)) * rng.randf_range(0.6, 1.0)
	var goal := lean_to if legs and not still and walk < 0.2 and feet.L.s < 0.0 and feet.R.s < 0.0 else 0.0
	lean_v += ((goal - lean) * 7.0 - lean_v * 4.4) * dt
	lean += lean_v * dt
	# breath: in, out a little longer, and a rest; quicker for a while after walking
	puff = move_toward(puff, clampf(v / 2.0, 0.0, 1.0), dt * 0.15)
	breath = fposmod(breath + dt * me.breath * (1.0 + 0.7 * puff + 0.25 * talking()), 1.0)
	var air := smoothstep(0.0, 0.4, breath) * (1.0 - smoothstep(0.45, 0.9, breath)) * (1.0 + 0.5 * puff) * airs
	# into a start, back from a stop
	var acc := (v - _v_was) / maxf(dt, 0.001)
	_v_was = v
	pitch_in = lerpf(pitch_in, clampf(acc * 0.05, -0.07, 0.07) + 0.03 * v, 1.0 - exp(-5.0 * dt))
	var counter := 0.085 * clampf(v / 1.3, 0.3, 1.5) * cos(TAU * phase - 0.25) * smoothstep(0.0, 1.0, walk) - 0.02 * lean * (1.0 - walk)
	# the chest goes a little way with the head
	var with := clampf(head.x * 0.22, -0.2, 0.2)
	_add("spine", _q(-pitch_in * 0.6 + 0.006 * sin(t * 0.47), (counter - hip_turn) * 0.45 + with * 0.3, -hip_list * 0.5))
	_add("chest", _q(0.016 * air - pitch_in * 0.4, (counter - hip_turn) * 0.3 + hip_turn * 0.1 + with * 0.35, -hip_list * 0.35))
	_add("upper", _q(0.018 * air, (counter - hip_turn) * 0.25 + with * 0.35, -hip_list * 0.15))
	trunk_yaw = counter + with
	trunk_pitch = 0.034 * air - pitch_in
	for s in SIDES:
		_add("clav_" + s, _q(0.0, 0.0, SX[s] * (0.022 * air + shrug)))

var trunk_yaw := 0.0
var trunk_pitch := 0.0
var shrug := 0.0

func _head(dt: float) -> void:
	# the eyes jump to a new place, never glide; between jumps they are not quite still
	dart_next -= dt
	if dart_next <= 0.0:
		dart_next = rng.randf_range(0.35, 1.5)
		dart = Vector2(rng.randf_range(-1, 1), rng.randf_range(-0.7, 0.7)) * 0.014
	if gaze.distance_to(eye_goal) > 0.05:
		if gaze.distance_to(eye_goal) > 0.42 and blink < 0.0 and rng.randf() < 0.65:
			blink = 0.0            # a big look is taken through a blink
		eye_goal = gaze
	else:
		eye_goal = eye_goal.lerp(gaze, 1.0 - exp(-14.0 * dt))      # following something that moves
	# the head follows on a spring, most of the way: small looks are for the eyes alone
	var far := gaze.length()
	var want := gaze * lerpf(0.55, 0.92, smoothstep(0.1, 0.6, far))
	var k := 26.0 * look_rate
	head_v += ((want - head) * k - head_v * 2.0 * sqrt(k) * 0.92) * dt
	head += head_v * dt
	# neck and head undo what the trunk does under them, so the head floats level
	var hy := head.x - trunk_yaw
	var hp := head.y - trunk_pitch + nod
	var tilt := tip - 0.10 * head.x * 0.5
	_add("neck", _q(hp * 0.38, hy * 0.42, tilt * 0.4))
	_add("head", _q(hp * 0.62, hy * 0.58, tilt * 0.6))
	var e := eye_goal + dart - head
	e = Vector2(clampf(e.x, -EYE_MAX.x, EYE_MAX.x), clampf(e.y, -EYE_MAX.y, EYE_MAX.y))
	eye = eye.move_toward(e, dt * 9.0)
	for s in SIDES:
		_add("eye_" + s, _q(eye.y, eye.x))

var nod := 0.0
var tip := 0.0

# ------------------------------------------------------------------ the face

func talking() -> float:
	return 1.0 if words != "" and said < words.length() else 0.0

## say this: the mouth takes the vowels of the words, at the speed of speech
func say(text: String) -> void:
	words = text.to_lower()
	said = 0.0
	if gesture == "" or GESTURES[gesture].get("beat", false):
		take("talk_both" if rng.randf() < 0.4 else "talk_one")

func hush() -> void:
	words = ""

func _face(dt: float) -> void:
	blink_next -= dt
	if blink_next <= 0.0 and blink < 0.0:
		blink = 0.0
	if blink >= 0.0:
		blink = minf(blink + dt, 0.09) if blink < 0.07 else blink + dt      # a slow frame never skips the moment they are shut
		if blink > 0.26:
			blink = -1.0
			blink_twice = not blink_twice and rng.randf() < 0.16
			blink_next = 0.1 if blink_twice else -log(maxf(0.02, rng.randf())) * 2.2 + 1.3
	# shut fast, open slower
	shut = 0.0 if blink < 0.0 else (smoothstep(0.0, 0.07, blink) if blink < 0.1 else 1.0 - smoothstep(0.1, 0.26, blink))
	var lid: float = clampf(maxf(shut, me.lids + clampf(-(head.y * 0.25 + eye.y) * 1.6, 0.0, 0.32)), 0.0, 1.0)
	var want := ""
	var loud := 0.0
	if talking() > 0.0:
		said += dt * 15.0
		var c := words[mini(int(said), words.length() - 1)]
		if c in "aeiou":
			want = c
			loud = 0.8 + 0.2 * sin(said * 1.3)
		elif c == "y":
			want = "i"
			loud = 0.4
		elif c in "wrq":
			want = "u"
			loud = 0.45
		elif not c in " ,.;:!?-mbp\n":
			want = "e"
			loud = 0.22
	_smile = lerpf(_smile, smile * (0.5 if loud > 0.0 else 1.0), 1.0 - exp(-2.5 * dt))
	for s in mouth:
		mouth[s] = lerpf(mouth[s], loud if s == want else 0.0, 1.0 - exp(-20.0 * dt))
	for f in faces:
		_put(f, "shut", lid)
		for s in mouth:
			_put(f, s, mouth[s])
		_put(f, "smile", _smile)
		_put(f, "brow", 0.25 * beat * talking())

func _put(f: Array, s: String, amount: float) -> void:
	if f[1].has(s):
		for i in f[1][s]:
			if absf(f[0].get_blend_shape_value(i) - amount) > 0.002:
				f[0].set_blend_shape_value(i, amount)

# ------------------------------------------------------------------ the arms

var beat := 0.0
var _beat_t := 0.0
var _beat_to := 0.0

func take(name_: String) -> void:
	gesture = name_
	gest_left = 0.0 if name_ == "" else rng.randf_range(GESTURES[name_].secs[0], GESTURES[name_].secs[1])

func _arms(dt: float) -> void:
	if gesture != "":
		gest_left -= dt
		if gest_left <= 0.0 or (GESTURES[gesture].get("beat", false) and talking() <= 0.0) or (walk > 0.3 and gesture != "wave" and not GESTURES[gesture].get("beat", false)):
			take("")
	# speech has a beat: the hand falls on the words that matter
	_beat_t -= dt
	if _beat_t <= 0.0:
		_beat_t = rng.randf_range(0.28, 0.75)
		_beat_to = rng.randf_range(0.2, 1.0) if _beat_to < 0.15 else 0.0
	beat = lerpf(beat, _beat_to * talking(), 1.0 - exp(-9.0 * dt))
	nod = -0.06 * beat
	tip = lerpf(tip, 0.05 * sin(t * 0.7) * talking() + 0.02 * sin(t * 0.19), 1.0 - exp(-3.0 * dt))
	shrug = lerpf(shrug, 0.03 * beat, 1.0 - exp(-6.0 * dt))
	var w := smoothstep(0.0, 1.0, walk)
	for s in SIDES:
		var on: bool = gesture != "" and GESTURES[gesture].has(s) and not held[s]
		gest_w[s] = move_toward(gest_w[s], 1.0 if on else 0.0, dt * 1.7)
		var now: Array = gest_now[s]
		if on:
			var to: Array = GESTURES[gesture][s]
			for i in 5:
				now[i] = float(to[i]) if gest_w[s] < 0.03 else lerpf(now[i], float(to[i]), 1.0 - exp(-5.0 * dt))
		var k := smoothstep(0.0, 1.0, gest_w[s])
		# the swing: against the leg of the same side, from the shoulder, the elbow trailing
		var ph := TAU * phase + (0.0 if s == "L" else PI)
		var much: float = (0.16 + 0.17 * clampf(v, 0.0, 2.0)) * me.swing * w * (0.3 if held[s] else 1.0)
		var fwd := -much * cos(ph - 0.3) + 0.02 * w + 0.008 * sin(t * 0.9 + SX[s])
		var elbow := (0.02 + 0.13 * clampf(v, 0.0, 2.5)) * w + much * 0.55 * maxf(0.0, -cos(ph - 0.75))
		var abd := 0.0
		var turn_in := 0.0
		var wrist := 0.0
		if k > 0.0:
			var bt := beat if GESTURES.get(gesture, {}).get("beat", false) else 0.0
			fwd = lerpf(fwd, deg_to_rad(now[0] + 7.0 * bt), k)
			abd = lerpf(abd, deg_to_rad(now[1] + 4.0 * bt), k)
			turn_in = deg_to_rad(now[2] - 12.0 * bt) * k
			elbow = lerpf(elbow, deg_to_rad(now[3] + 10.0 * bt), k)
			wrist = deg_to_rad(now[4]) * k
			if gesture == "wave":
				turn_in += 0.32 * sin(t * 13.0) * k
			elif gesture == "cuff":
				wrist += 0.22 * sin(t * 5.0 + SX[s]) * k
				elbow += 0.05 * sin(t * 4.1) * k
		_add("arm_" + s, Quaternion(Vector3.RIGHT, fwd) * Quaternion(Vector3.BACK, SX[s] * abd) * Quaternion(Vector3.UP, SX[s] * turn_in))
		_add("fore_" + s, Quaternion(Vector3.RIGHT, elbow))
		_add("hand_" + s, Quaternion(Vector3.RIGHT, wrist + 0.04 * sin(t * 0.77 + SX[s] * 2.0)))

## the legs, the hips, the shoulder line over them and the arms' swing: for someone whose head and face are another script's
func legs_only(dt: float) -> void:
	dt = minf(dt, 0.1)
	t += dt
	_feet(dt)
	_pose_legs(dt)
	_trunk(dt)
	_arms(dt)

func apply(dt: float) -> void:
	dt = minf(dt, 0.1)
	if dt <= 0.0:
		return
	t += dt
	if legs:
		_feet(dt)
		_pose_legs(dt)
	_trunk(dt)
	_arms(dt)
	_head(dt)
	_face(dt)
