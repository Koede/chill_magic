extends RefCounted
## Aperi, quietly: what is shut in front of you opens. The nearest thing in view that opens, slides or gives (a drawer, a
## hatch, a chest, a bell rope) is used as if you had done it with your hand. It never takes you anywhere: a way out
## stays shut to it, and so does anything already moving.

const Fx := preload("res://scripts/spell_fx.gd")
const VERBS := ["open", "unlock", "slide", "pull"]
const RANGE := 5.5
const CONE := 0.9             # radians either side of where you look (about 50 degrees)

static func _opens(room: Node3D, i: int) -> bool:
	if not room.enabled[i] or room.labels[i] == null or room.busy(i):
		return false
	var t: Dictionary = room.data.ix[i]
	if t.steps.is_empty():
		return false
	var verb := str(room.labels[i]).get_slice(" ", 0)
	if not verb in VERBS:
		return false
	for st in t.steps:
		for e in st.get("events", []):
			if e.type in ["go", "leave", "scene"]:      # a way through is yours to walk, not the spell's
				return false
	return t.has("pos")

## the thing to open: nearest the middle of your view
static func pick(room: Node3D, cam: Camera3D) -> int:
	var from := cam.global_position
	var fwd := -cam.global_basis.z
	var best := -1
	var best_score := INF
	for i in room.data.ix.size():
		if not _opens(room, i):
			continue
		var at: Vector3 = room.to_global(room.v3(room.data.ix[i].pos))
		var to := at - from
		var d := to.length()
		if d > RANGE or d < 0.05:
			continue
		var ang := fwd.angle_to(to / d)
		if ang > CONE:
			continue
		var score := ang * 3.0 + d * 0.2
		if score < best_score:
			best_score = score
			best = i
	return best

static func cast(room: Node3D, cam: Camera3D) -> Dictionary:
	var i := pick(room, cam)
	var hand := Fx.hand(cam)
	if i < 0:      # nothing shut that wants asking: a breath of cool sparks and that is all
		Fx.bead(room, hand, hand + (-cam.global_basis.z) * 1.4 + Vector3(0, 0.2, 0), Color(0.45, 1.0, 0.74), Callable())
		return {"hit": null, "found": false}
	var at: Vector3 = room.to_global(room.v3(room.data.ix[i].pos))
	var eye := cam.global_position
	var col := Color(0.45, 1.0, 0.74)
	Fx.bead(room, hand, at, col, func():
		if not is_instance_valid(room):
			return
		if room.enabled[i] and not room.busy(i):
			room.use(i)
		# the arch stands before it with its rings turning like the wards of a lock, and light spills from the crack
		var face := Vector3(eye.x - at.x, (eye.y - at.y) * 0.4, eye.z - at.z)
		Fx.glyph(room, at + face.normalized() * 0.16, face, col, "aperi", 0.26, 0.22, 0.25, 0.5, PI * 0.5)
		var spill := Fx.burst(room, at, col, 30, 1.5, 0.12, 0.3, -0.12)
		spill.direction = face.normalized()
		spill.spread = 60.0
		Fx.flash(room, at + face.normalized() * 0.2, col, 0.8, 2.6, 0.2, 0.9))
	var Journal = preload("res://scripts/journal.gd")
	Journal.add(room, str(room.data.id), "spell:aperi", str(preload("res://scripts/spells.gd").defs().aperi.journal), "magic")
	return {"hit": at, "found": true, "thing": i}
