extends Node
## Dev tool: what a still picture misses, for scripts/godot/motion_check.py. Stands in a few spread places of a wing room,
## turns round in each, and at every heading takes three frames: one, one from 4 mm to the side (surfaces fighting for the
## same depth swap in patches), and one back in place (flicker and popping).
##   godot --path . res://scenes/wings/<room>.tscn -- --motion [--headings=8] [--places=3] [--mpitch=-0.15] --out=<folder>
## A single place and heading, filmed as frames for a before/after clip: --at=x,z,yaw_deg,pitch_deg --sweep=<deg> --frames=<n>
var room

func _ready() -> void:
	room = get_parent()
	var out := "res://shots/motion"
	var headings := 8
	var places := 3
	var pitch := -0.12
	var at := ""
	var sweep := 60.0
	var frames := 24
	var walk := 0.0
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--headings="):
			headings = int(a.trim_prefix("--headings="))
		elif a.begins_with("--places="):
			places = int(a.trim_prefix("--places="))
		elif a.begins_with("--mpitch="):
			pitch = float(a.trim_prefix("--mpitch="))
		elif a.begins_with("--at="):
			at = a.trim_prefix("--at=")
		elif a.begins_with("--sweep="):
			sweep = float(a.trim_prefix("--sweep="))
		elif a.begins_with("--frames="):
			frames = int(a.trim_prefix("--frames="))
		elif a.begins_with("--walk="):
			walk = float(a.trim_prefix("--walk="))
	DirAccess.make_dir_recursive_absolute(out)
	for i in 30:
		await get_tree().process_frame
	for c in room.get_children():
		if c is CanvasLayer:
			c.visible = false
	var me = room.player
	me.set_process(false)

	if at != "":
		var f := at.split(",")
		var start := Vector2(float(f[0]), float(f[1]))
		var yaw := deg_to_rad(float(f[2]))
		for i in frames:
			var k := float(i) / maxf(1.0, frames - 1.0)
			var y := yaw + deg_to_rad(sweep) * (k - 0.5)
			var p := start + Vector2(-sin(yaw), -cos(yaw)) * walk * k
			_stand(me, p, y, deg_to_rad(float(f[3])))
			await _wait(2)
			_grab("%s/clip_%03d.jpg" % [out, i])
		print("MOTION done")
		get_tree().quit()
		return

	var spots: Array[Vector2] = [me.pos]
	var cells := _cells(me)
	# the places farthest from those already stood in
	while spots.size() < places and not cells.is_empty():
		var best := Vector2()
		var far := 0.0
		for c in cells:
			var d := INF
			for s in spots:
				d = minf(d, c.distance_to(s))
			if d > far:
				far = d
				best = c
		if far < 1.5:
			break
		spots.append(best)
	for s in spots.size():
		for h in headings:
			var y: float = me.yaw if h == 0 and s == 0 else TAU * h / headings
			_stand(me, spots[s], y, pitch)
			await _wait(4)
			var a := _grab("%s/p%d_h%d_a.jpg" % [out, s, h])
			var side := Vector3(cos(y), 0, -sin(y)) * 0.004
			me.position += side
			await _wait(2)
			_grab("%s/p%d_h%d_b.jpg" % [out, s, h])
			me.position -= side
			await _wait(5)
			_grab("%s/p%d_h%d_c.jpg" % [out, s, h])
			print("MOTIONSHOT p%d_h%d at %.2f,%.2f yaw %d" % [s, h, spots[s].x, spots[s].y, int(rad_to_deg(y))])
	print("MOTION done")
	get_tree().quit()

## floor you may stand on, sampled every half metre within 30 m of the way in
func _cells(me) -> Array[Vector2]:
	var list: Array[Vector2] = []
	var seen := {}
	var queue: Array[Vector2] = [me.pos]
	while not queue.is_empty() and list.size() < 3000:
		var p: Vector2 = queue.pop_front()
		for d in [Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
			var q: Vector2 = p + d
			var k := Vector2i(roundi(q.x * 2.0), roundi(q.y * 2.0))
			if seen.has(k) or q.distance_to(me.pos) > 30.0:
				continue
			seen[k] = true
			if me.cell(q.x, q.y, me.level):
				queue.append(q)
				list.append(q)
	return list

func _stand(me, p: Vector2, y: float, pitch: float) -> void:
	me.pos = p
	me.yaw = y
	me.pitch = pitch
	me._stand_height()
	me._place()

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _grab(file: String) -> Image:
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(file, 0.95)
	return img
