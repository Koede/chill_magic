extends "res://scripts/check_base.gd"
## --taletest: the small wonders (saucer, coins, shell, tiny door, snail) answer to the hour and the weather, give their
## keepsake once and only in the right light, and the shell whispers a talk from another room.
##   godot --headless --path . res://scenes/wings/library.tscn -- --taletest --holdclock
## (a window and --out=<folder> also photograph each one)

var d       # discover.gd
var room
var out := ""

func _ready() -> void:
	d = get_parent()
	room = d.room
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	await frames(30)
	var tales: Array = d.items.filter(func(it): return it.kind == "tale")
	ok("this room has small wonders", tales.size() > 0, tales.size())
	var W = load("res://scripts/weather.gd")
	for it in tales:
		var e := _entry(it.id)
		ok("%s can be found" % it.id, not e.is_empty() and str(e.label.call()) != "", it.label)
		if e.is_empty():
			continue
		var seen := {}
		for h in [3.0, 7.0, 12.0, 18.0, 23.0]:
			W.set_hour(room, h)
			await frames(2)
			d.keepsake_probe = true
			var before: int = d.memory.keepsakes.size()
			d._reset_say()
			e.act.call()
			var said: String = d.last_said
			if d.reading:
				d._close()
				said = "(a page)"
			ok("%s answers at %d o'clock" % [it.id, int(h)], said != "", said)
			seen[said] = true
		if it.prop != "shell":
			ok("%s does not say the same at every hour" % it.id, seen.size() > 1 or it.by.size() == 1, seen.size())
		if it.has("gift"):
			var g: Dictionary = it.gift
			var at: float = {"night": 23.0, "golden": 18.0, "dawn": 7.0, "day": 12.0}[g.when]
			d.memory.found.erase(it.id + "_gift")
			var n0: int = d.memory.keepsakes.size()
			W.set_hour(room, 12.0 if g.when != "day" else 3.0)
			e.act.call()
			d._gift_now_for_test(it)      # the wait is a timer: take it at once
			ok("%s: no keepsake in the wrong light" % it.id, d.memory.keepsakes.size() == n0, d.memory.keepsakes.size() - n0)
			W.set_hour(room, at)
			d._gift_now_for_test(it)
			ok("%s: the keepsake is there in the right light" % it.id, d.memory.keepsakes.size() == n0 + 1)
			d._gift_now_for_test(it)
			ok("%s: and only once" % it.id, d.memory.keepsakes.size() == n0 + 1)
	if out != "" and DisplayServer.get_name() != "headless":
		await _photos(tales)
	print("TALETEST %s: %d failed" % ["FAILED" if bad > 0 else "passed", bad])
	done("TALE")

func _entry(id: String) -> Dictionary:
	for e in d.entries:
		if e.id == id:
			return e
	return {}

func _photos(tales: Array) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	for it in tales:
		var e := _entry(it.id)
		if e.is_empty():
			continue
		var n: Node3D = e.node
		var p := n.to_global(Vector3(0, 0.05, 0))
		var cam := Camera3D.new()
		cam.fov = 50.0
		cam.near = 0.03
		add_child(cam)
		var f := -n.global_transform.basis.z
		if n.get_meta("on", "surface") == "wall":
			f = n.global_transform.basis.z
		cam.global_position = p + f * 0.42 + Vector3(0, 0.22, 0) if n.get_meta("on", "surface") != "wall" else p + f * 0.45
		cam.look_at(p, Vector3.UP)
		cam.make_current()
		room.ui.visible = false
		await frames(12)
		var img := get_viewport().get_texture().get_image()
		img.resize(800, int(800.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
		img.save_jpg("%s/tale_%s.jpg" % [out, it.id], 0.9)
		cam.queue_free()
