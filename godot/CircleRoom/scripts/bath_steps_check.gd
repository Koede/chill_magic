extends "res://scripts/check_base.gd"
## The bath steps the other bath checks do not assert (FWI-80), so bath_check.gd need not grow:
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/parity.gd -- --bathsteps-test
## Here: the mirror (E steps you up, the fog clears along the stroke and creeps back), the House Rules and Backspace.
## The rest of that issue's list is played by --bathtest (the wash, standing up early, a second wash, --second=maren),
## --bathplaytest (seats, basin, duck, shell, the offers), --pipetest (every stage, breaths, coughs) and
## --passable-test (every prompt walked to, the pine hatch).

var b: Node

# look at the thing whose line is `label` from where you stand to use it, and say whether that line is on screen
func offered(label: String, from: Vector2) -> bool:
	for it in b.use.items:
		if it.label != label:
			continue
		var mid: Vector3 = (it.box as AABB).get_center()
		b.pos = b._collide(from)
		await wait(0.3)
		var eye: Vector3 = b.cam.global_position
		var d := mid - eye
		b.yaw = atan2(-d.x, -d.z)
		b.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await frames(5)
		return b.use.label.text.contains(label)
	return false

func _ready() -> void:
	Engine.set_meta("greeted", true)
	await wait(2.5)
	b = get_parent()
	var m = b.mirror
	# ---- the mirror
	var seen := await offered("wipe the mirror", Vector2(1.3, 3.5))
	ok("mirror: you are offered the wipe", seen, b.use.label.text)
	var before: float = m.cleared_amount()
	await tap(KEY_E)
	await wait(1.4)
	ok("mirror: E takes you up to the glass", m.wiping and b.pos.distance_to(Vector2(m.SPOT[0], m.SPOT[1])) < 0.1, [m.wiping, b.pos])
	var left := 12.0
	while m.wiping and left > 0.0:
		await wait(0.25)
		left -= 0.25
	var wiped: float = m.cleared_amount()
	var on_stroke: float = m.clear[int(m.CH * (1.0 - m.WIPE_V)) * m.CW + int(m.CW * 0.5)]
	var off_stroke: float = m.clear[int(m.CH * 0.04) * m.CW + int(m.CW * 0.04)]
	ok("mirror: the fog clears", not m.wiping and wiped > before + 0.02, [before, wiped])
	ok("mirror: along the stroke and not all over", maxf(on_stroke, m.clear[int(m.CH * m.WIPE_V) * m.CW + int(m.CW * 0.5)]) > 0.5 and off_stroke < 0.05, [on_stroke, off_stroke])
	await wait(8.0)
	ok("mirror: the fog creeps back", m.cleared_amount() < wiped - 0.005, [wiped, m.cleared_amount()])
	ok("mirror: and you can walk again", not b.use.locked, b.use.locked)
	# ---- the House Rules
	seen = await offered("read the House Rules", Vector2(5.6, 5.2))
	ok("House Rules: you are offered them", seen, b.use.label.text)
	await tap(KEY_E)
	await frames(5)
	ok("House Rules: E shows them", b.use.note.text.begins_with("1 Hands and face") and b.use.note_t > 0.0, b.use.note.text)
	# ---- Backspace goes back to the circle room
	var tree := get_tree()
	var root := tree.root
	# this check would leave with the bath: it moves to the root first, to see where you come out (before Backspace,
	# since the castle's loader can now swap the scene within the key's own frames)
	reparent.call_deferred(root)
	await tree.process_frame
	await tap(KEY_BACKSPACE)
	var until := Time.get_ticks_msec() + 90000
	while Time.get_ticks_msec() < until and (tree.current_scene == null or tree.current_scene.scene_file_path != "res://main.tscn" or not tree.current_scene.is_node_ready()):
		await tree.process_frame
	ok("Backspace takes you back to the circle room", tree.current_scene != null and tree.current_scene.scene_file_path == "res://main.tscn", tree.current_scene)
	done("BATH STEPS")
