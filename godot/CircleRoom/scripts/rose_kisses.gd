extends Node
## Rose salts on bath night (evening_bath.gd): Elenwë and her friend, waiting in the water, turn to each other and kiss,
## again and again, soft and a little shy, smiling between. Both are adults (design bible: Elenwë 243, Wynn a ghost of an
## archivist two centuries gone, Maren 41). Swimwear stays on and it stays kissing (House Rules, rule 4). It pauses while
## you are in the wash and starts again once they are back in the water. Now and then, lost in it, they topple over
## together into the water with a splash, under and out of sight for a few breaths, and come up laughing. Check: bath.tscn -- --eveningbathtest

const LINES := [
	"Elenwë: The rose salts. They always do this to me.",
	"%s: Don't look. ...Or do. I don't mind.",
	"Elenwë: One more. Then we behave.",
	"%s: You're blushing, Elenwë.",
	"Elenwë: Shh. The water is warm and so are you.",
]
const UP_AGAIN := [
	"Elenwë: ...Well. That was undignified. Again?",
	"%s: Pfff! You pulled me in!",
	"Elenwë: We slipped. Entirely on purpose.",
]
const GAP := 0.02           # how near their lips come, metres
const APART := 0.44         # where they stand, root to root, before leaning in

var bath
var t := 0.0
var next_kiss := 1.5        # seconds until the next kiss starts
var kiss_t := -1.0          # time into this kiss, or below 0 between kisses
var kiss_len := 3.0
var lean := 0.0             # 0 standing, 1 leaned in
var shift_a := Vector3.ZERO  # how far each has stepped in to meet the other's lips
var shift_b := Vector3.ZERO
var base_a := Vector3.ZERO
var base_b := Vector3.ZERO
var kisses := 0
var nearest := INF          # nearest their lips have come (the self-check reads it)
var staged := false
var said := 0
var tumbles := 0
var under := -1.0          # time into a topple and the time under the water, or below 0
var stand_y := [0.0, 0.0]
const TIP := 1.3           # seconds to topple over into the water
const BELOW := 7.0         # seconds out of sight under it
const RISE := 1.4

func setup(b) -> void:
	bath = b
	process_priority = 30      # after the attendants have taken their pose for the frame

func _pair() -> Array:
	if bath.actors == null or not bath.actors.folk_ids.has("elenwe") or not bath.actors.folk_ids.has("second"):
		return []
	return [bath.actors.folk_ids["elenwe"], bath.actors.folk_ids["second"]]

func _free(p: Array) -> bool:
	return not bath.wash.on and not bath.use.locked and p.all(func(f): return f.move.is_empty() and f.pose == "stand" and f.node.position.y < -0.3)

func _mouth(f: Dictionary) -> Vector3:
	var skel: Skeleton3D = f.skel
	return skel.global_transform * (skel.get_bone_global_pose(skel.find_bone("J_Bip_C_Head")) * Vector3(0, 0.0, -0.1))

func _add(f: Dictionary, bone: String, q: Quaternion) -> void:
	var skel: Skeleton3D = f.skel
	var i := skel.find_bone(bone)
	if i < 0:
		return
	var parent := skel.get_bone_parent(i)
	var above := Basis.IDENTITY if parent < 0 else skel.get_bone_global_pose(parent).basis.orthonormalized()
	skel.set_bone_pose_rotation(i, (above.inverse() * Basis(q) * above).get_rotation_quaternion() * skel.get_bone_pose_rotation(i))

func _process(dt: float) -> void:
	t += dt
	var p := _pair()
	if p.is_empty():
		return
	if under >= 0.0:
		_topple(p, dt)
		return
	if not _free(p):
		staged = false
		kiss_t = -1.0
		lean = 0.0
		return
	var a: Node3D = p[0].node
	var b: Node3D = p[1].node
	if not staged:
		# face to face in the water, between the places they wait
		var mid := (a.position + b.position) * 0.5
		var axis := Vector3(b.position.x - a.position.x, 0, b.position.z - a.position.z)
		axis = axis.normalized() if axis.length() > 0.05 else Vector3.BACK
		a.position = Vector3(mid.x, a.position.y, mid.z) - axis * APART * 0.5
		b.position = Vector3(mid.x, b.position.y, mid.z) + axis * APART * 0.5
		a.rotation.y = atan2(-axis.x, -axis.z)       # the models face -z
		b.rotation.y = atan2(axis.x, axis.z)
		base_a = a.position
		base_b = b.position
		shift_a = Vector3.ZERO
		shift_b = Vector3.ZERO
		staged = true
		next_kiss = 1.0
	# the kiss: lean in, hold, part; between, a smile and a look
	if kiss_t < 0.0:
		next_kiss -= dt
		if next_kiss <= 0.0:
			kiss_t = 0.0
			kiss_len = randf_range(6.0, 10.0)      # long and slow
			kisses += 1
			if kisses == 1 or randf() < 0.4:
				var line: String = LINES[said % LINES.size()]
				said += 1
				bath.use._note(line % bath.second_name.capitalize() if "%s" in line else line, 4.5)
	else:
		kiss_t += dt
		if kiss_t > kiss_len - 0.6 and kisses % 3 == 0 and under < 0.0:
			# the third of every three: they lose their balance in it and go over together
			kiss_t = -1.0
			under = 0.0
			tumbles += 1
			stand_y = [a.position.y, b.position.y]
			return
		if kiss_t > kiss_len:
			kiss_t = -1.0
			next_kiss = randf_range(2.0, 5.0)      # a lot
	var want := 0.0
	if kiss_t >= 0.0:
		want = smoothstep(0.0, 1.2, kiss_t) * (1.0 - smoothstep(kiss_len - 0.9, kiss_len, kiss_t))
	lean = lerpf(lean, want, 1.0 - exp(-6.0 * dt))
	var shy := 0.5 + 0.5 * sin(t * 0.9)
	for i in 2:
		var f: Dictionary = p[i]
		_add(f, "J_Bip_C_Spine", Quaternion(Vector3.RIGHT, -0.10 * lean))
		_add(f, "J_Bip_C_UpperChest", Quaternion(Vector3.RIGHT, -0.12 * lean))
		_add(f, "J_Bip_C_Neck", Quaternion(Vector3.RIGHT, -0.10 * lean) * Quaternion(Vector3.UP, (0.18 if i == 0 else -0.18) * lean))
		_add(f, "J_Bip_C_Head", Quaternion(Vector3.BACK, (0.22 if i == 0 else -0.22) * lean))      # heads tilt opposite ways
		bath.actors._shape(f, "Fcl_EYE_Close", maxf(lean, 0.25 * (1.0 - lean) * shy))
		bath.actors._shape(f, "Fcl_MTH_U", 0.75 * lean)
		bath.actors._shape(f, "Fcl_MTH_Fun", 0.8 * (1.0 - lean))
		bath.actors._shape(f, "Fcl_BRW_Fun", 0.4 * (1.0 - lean) * shy)
	# bring them together until their lips meet, and back apart after: each moves half the way to the other's lips
	var ma := _mouth(p[0])
	var mb := _mouth(p[1])
	var d := Vector3(mb.x - ma.x, 0.0, mb.z - ma.z)
	if lean > 0.5:
		var want_d := d * maxf(0.0, 1.0 - GAP / maxf(d.length(), 0.001))
		var k := minf(1.0, dt * 6.0)
		shift_a += want_d * 0.5 * k
		shift_b -= want_d * 0.5 * k
		nearest = minf(nearest, ma.distance_to(mb))
	else:
		shift_a = shift_a.move_toward(Vector3.ZERO, dt * 0.2)
		shift_b = shift_b.move_toward(Vector3.ZERO, dt * 0.2)
	var apart := Vector2((base_b + shift_b).x - (base_a + shift_a).x, (base_b + shift_b).z - (base_a + shift_a).z).length()
	if apart < 0.16:      # never closer than bodies allow: the lean does the rest
		var back_ := (0.16 - apart) * 0.5 * Vector3(base_b.x - base_a.x, 0.0, base_b.z - base_a.z).normalized()
		shift_a -= back_
		shift_b += back_
	a.position = Vector3(base_a.x + shift_a.x, a.position.y, base_a.z + shift_a.z)
	b.position = Vector3(base_b.x + shift_b.x, b.position.y, base_b.z + shift_b.z)

# over they go, still kissing: a lean, a splash, and they are under the water and out of sight; then up again, laughing
func _topple(p: Array, dt: float) -> void:
	under += dt
	var a: Node3D = p[0].node
	var b: Node3D = p[1].node
	var side := Vector3(b.position.x - a.position.x, 0, b.position.z - a.position.z).normalized().cross(Vector3.UP)
	if under < TIP:
		var k := smoothstep(0.0, 1.0, under / TIP)
		for i in 2:
			var n: Node3D = p[i].node
			n.rotation.z = (1.0 if i == 0 else -1.0) * 1.2 * k      # both over the same way
			n.position.y = stand_y[i] - 1.1 * k * k
		for i in 2:
			_add(p[i], "J_Bip_C_UpperChest", Quaternion(Vector3.RIGHT, -0.2))
			bath.actors._shape(p[i], "Fcl_EYE_Close", 1.0)
			bath.actors._shape(p[i], "Fcl_MTH_U", 0.75)
		if under >= TIP - dt:
			var mid := (a.position + b.position) * 0.5 + side * 0.3
			if bath.has_method("splash"):
				bath.splash(mid.x, mid.z)
			if bath.get("sound") != null and bath.sound.has_method("splash"):
				bath.sound.splash(Vector3(mid.x, -0.12, mid.z))
	elif under < TIP + BELOW:
		a.visible = false      # under the water: nothing of it is drawn
		b.visible = false
	elif under < TIP + BELOW + RISE:
		var k := smoothstep(0.0, 1.0, (under - TIP - BELOW) / RISE)
		for i in 2:
			var n: Node3D = p[i].node
			n.visible = true
			n.rotation.z = 0.0
			n.position.y = lerpf(stand_y[i] - 1.1, stand_y[i], k)
			bath.actors._shape(p[i], "Fcl_MTH_Fun", 1.0)
			bath.actors._shape(p[i], "Fcl_EYE_Close", 0.6)
		if under - dt < TIP + BELOW:
			var line: String = UP_AGAIN[(tumbles - 1) % UP_AGAIN.size()]
			bath.use._note(line % bath.second_name.capitalize() if "%s" in line else line, 4.5)
			if bath.has_method("splash"):
				bath.splash(a.position.x, a.position.z)
	else:
		for i in 2:
			p[i].node.position.y = stand_y[i]
			p[i].node.rotation.z = 0.0
			p[i].node.visible = true
		under = -1.0
		next_kiss = randf_range(3.0, 5.0)
