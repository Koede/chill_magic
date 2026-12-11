extends Node
## Rose salts on bath night (evening_bath.gd): Elenwë and her friend, waiting in the water, turn to each other and kiss,
## again and again, soft and a little shy, smiling between. Both are adults (design bible: Elenwë 243, Wynn a ghost of an
## archivist two centuries gone, Maren 41). Swimwear stays on and it stays kissing (House Rules, rule 4). It pauses while
## you are in the wash and starts again once they are back in the water. Now and then, lost in it, they topple over
## into the water: one tackles the other in with a hug, splash, under and out of sight for a few breaths, and up laughing.
## Stomach to stomach, they look at each other, not at you, the whole time they are at it. Each kiss is scripts/pair_kiss.gd
## (eye contact, a hand to the cheek and one to the waist or shoulder, tilted heads, lips that really meet, a blush, hair that
## follows, a soft sound); this file only decides when, and the tumble into the water. Check: bath.tscn -- --eveningbathtest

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
const GAP := 0.0
const APART := 0.50         # where they stand, root to root, before leaning in

const PairKiss := preload("res://scripts/pair_kiss.gd")

var bath
var t := 0.0
var next_kiss := 1.5        # seconds until the next kiss starts
var kisses := 0
var staged := false
var said := 0
var tumbles := 0
var under := -1.0          # time into a topple and the time under the water, or below 0
var stand_y := [0.0, 0.0]
var stand_xz := [Vector3.ZERO, Vector3.ZERO]
var pair: Node             # scripts/pair_kiss.gd, between the two of them
var kiss_t: float:          # time into this kiss, or below 0 between kisses (the kiss film reads it)
	get: return pair.t if pair != null and pair.active else -1.0
var kiss_len := 10.6
# what the self-check reads
var nearest: float:
	get: return pair.nearest if pair != null else INF
var lips_sum: float:
	get: return pair.lips_sum if pair != null else 0.0
var lips_n: int:
	get: return pair.lips_n if pair != null else 0
var worst_body: float:
	get: return pair.worst_body if pair != null else 0.0
var look_sum: float:
	get: return pair.look_sum if pair != null else 0.0
var look_n: int:
	get: return pair.look_n if pair != null else 0
const TIP := 1.3           # seconds to topple over into the water
const BELOW := 7.0         # seconds out of sight under it
const RISE := 1.4

func setup(b) -> void:
	bath = b
	process_priority = 30      # after the attendants have taken their pose for the frame

func film_clock() -> float:
	return kiss_t

func _pair() -> Array:
	if bath.actors == null or not bath.actors.folk_ids.has("elenwe") or not bath.actors.folk_ids.has("second"):
		return []
	return [bath.actors.folk_ids["elenwe"], bath.actors.folk_ids["second"]]

func _free(p: Array) -> bool:
	return not bath.wash.on and not bath.use.locked and p.all(func(f): return f.move.is_empty() and f.pose == "stand" and f.node.position.y < -0.3)

func _actor(f: Dictionary) -> Dictionary:
	return {"node": f.node, "skel": f.skel, "faces": f.faces,
		"look": func(point):
			if point == null:
				f.erase("gaze")
			else:
				f["gaze"] = point}

func _add_pair(p: Array) -> void:
	pair = PairKiss.new()
	pair.name = "PairKiss"
	pair.quiet = DisplayServer.get_name() == "headless"
	add_child(pair)
	pair.setup(_actor(p[0]), _actor(p[1]))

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
	if pair == null:
		_add_pair(p)
	if under >= 0.0:
		_topple(p, dt)
		return
	if not _free(p):
		if staged:
			pair.unstage()
		staged = false
		for f in p:
			f.erase("gaze")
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
		pair.stage()
		for i in 2:
			p[i]["gaze"] = pair._eyes(p[1 - i])
		staged = true
		next_kiss = 1.0
	# bath_folk eases them toward their waiting places each frame, a long way at a low frame rate: the pair holds them where they stand
	if not pair.active:
		for i in 2:
			p[i]["gaze"] = pair._eyes(p[1 - i])
		next_kiss -= dt
		if next_kiss <= 0.0:
			kiss_len = randf_range(10.6, 12.5)      # long and slow
			kisses += 1
			pair.start(kiss_len)
			pair.kisses = kisses
			if kisses == 1 or randf() < 0.4:
				var line: String = LINES[said % LINES.size()]
				said += 1
				bath.use._note(line % bath.second_name.capitalize() if "%s" in line else line, 4.5)
	elif kisses % 3 == 0 and pair.t > 9.9:
		# the third of every three: laughing in it, they lose their balance and go over together
		stand_y = [a.position.y, b.position.y]
		stand_xz = [a.position, b.position]
		pair.unstage()      # the tumble places them itself
		staged = false
		under = 0.0
		tumbles += 1
		return
	if not pair.active and next_kiss < 0.0:
		next_kiss = randf_range(2.5, 5.5)

# one tackles the other in: a lunge and a hug, the other goes over backwards with her on top, a splash, and they are
# under the water and out of sight; then up again, laughing. They take turns being the one who tackles.
func _topple(p: Array, dt: float) -> void:
	under += dt
	var a: Node3D = p[0].node
	var b: Node3D = p[1].node
	var who := (tumbles - 1) % 2           # 0: Elenwë tackles, 1: her friend does
	var tackler: Node3D = p[who].node
	var tackled: Node3D = p[1 - who].node
	var push := Vector3(stand_xz[1 - who].x - stand_xz[who].x, 0, stand_xz[1 - who].z - stand_xz[who].z).normalized()
	if under < TIP:
		var k := smoothstep(0.0, 1.0, under / TIP)
		var lunge := smoothstep(0.0, 0.35, under / TIP)
		tackled.rotation.x = 1.25 * k                    # over backwards
		tackler.rotation.x = -1.25 * k                   # over forwards, onto her
		tackled.position = stand_xz[1 - who] + push * 0.7 * k
		tackler.position = stand_xz[who] + push * (0.25 * lunge + 0.7 * k)
		tackled.position.y = stand_y[1 - who] - 1.1 * k * k
		tackler.position.y = stand_y[who] - 1.0 * k * k
		for i in 2:
			_add(p[i], "J_Bip_C_UpperChest", Quaternion(Vector3.RIGHT, -0.2 if i == who else 0.1))
			bath.actors._shape(p[i], "Fcl_EYE_Close", 1.0 if i == who else 0.3)
			bath.actors._shape(p[i], "Fcl_MTH_Fun" if i == who else "Fcl_MTH_O", 0.9)
		if under >= TIP - dt:
			var mid := (a.position + b.position) * 0.5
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
			n.rotation.x = 0.0
			n.position = stand_xz[i]
			n.position.y = lerpf(stand_y[i] - 1.1, stand_y[i], k)
			bath.actors._shape(p[i], "Fcl_MTH_Fun", 1.0)
			bath.actors._shape(p[i], "Fcl_MTH_O", 0.0)
			bath.actors._shape(p[i], "Fcl_EYE_Close", 0.6)
		if under - dt < TIP + BELOW:
			var line: String = UP_AGAIN[(tumbles - 1) % UP_AGAIN.size()]
			bath.use._note(line % bath.second_name.capitalize() if "%s" in line else line, 4.5)
			if bath.has_method("splash"):
				bath.splash(a.position.x, a.position.z)
	else:
		for i in 2:
			p[i].node.position = Vector3(stand_xz[i].x, stand_y[i], stand_xz[i].z)
			p[i].node.rotation.x = 0.0
			p[i].node.visible = true
		under = -1.0
		next_kiss = randf_range(3.0, 5.0)
