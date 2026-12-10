extends Node
## For every way into this room (castle.json: a door's "arrive" spot), which way is the best first look? A dev tool for
## setting the arrival turns (FWI-320, "arrive facing into the room"). Run in a room's scene:
##   godot --headless --path . res://scenes/wings/<room>.tscn -- --arrivalscan [--out=file.json]
## At each spot it turns on the spot in 5 degree steps and scores the view: how far it runs (a blank wall in your face is
## the worst), how much of it is open, and how much there is to look at (lamps, things to use) in plain sight. It writes
## {door: {now, best, free_now, free_best, score_now, score_best, spot}} with yaws in radians, and prints a line each.
## arrival_apply.py turns the answers into castle.json.

const STEP := 5
const REACH := 10.0

var room
var me

func _ready() -> void:
	room = get_parent()
	for i in 14:
		await get_tree().process_frame
	me = room.player
	var out := ""
	for a in Slot.args(self):
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var result := {}
	var castle = load("res://scripts/castle.gd")
	var doors: Dictionary = castle.room(room.id).get("doors", {})
	for k in doors:
		var d: Dictionary = doors[k]
		if not d.has("arrive") or me.sight == null or me.sight.tri == null:
			continue
		var a: Array = d.arrive
		me.pos = Vector2(a[0], a[1])
		me.level = int(a[3])
		me.floor_y = me.height(me.pos)
		me._place(1.0)
		var now := float(a[2])
		var best := now
		var best_score := -1e9
		for s in 360 / STEP:
			var yaw := deg_to_rad(s * STEP)
			var sc := _score(yaw)
			if sc > best_score + 0.001:
				best_score = sc
				best = yaw
		result[k] = {"now": now, "best": best, "free_now": _free(now), "free_best": _free(best), "floor_now": _floor_ahead(now), "floor_best": _floor_ahead(best), "score_now": _score(now), "score_best": best_score, "spot": [a[0], a[1], a[3]]}
		print("ARRIVAL %s/%s now %d° (free %.1f m, score %.1f)  best %d° (free %.1f m, score %.1f)" % [room.id, k, roundi(rad_to_deg(now)), _free(now), _score(now), roundi(rad_to_deg(best)), _free(best), best_score])
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify({room.id: result}, " "))
	get_tree().quit()

func _free(yaw: float) -> float:
	return minf(REACH, me._free_ahead(me.pos, yaw))

func _floor_ahead(yaw: float) -> bool:
	var ahead := Vector2(-sin(yaw), -cos(yaw))
	for k in range(1, 13):
		if not me.cell(me.pos.x + ahead.x * k * 0.1, me.pos.y + ahead.y * k * 0.1, me.level):
			return false
	return true

func _score(yaw: float) -> float:
	var rays := []
	var near := REACH
	for o in range(-36, 37, 12):      # a fan of seven rays across your view
		var f := _free(yaw + deg_to_rad(o))
		rays.append(f)
		near = minf(near, f)
	var mean := 0.0
	for f in rays:
		mean += f / rays.size()
	var score := mean + 0.5 * _free(yaw)
	if not _floor_ahead(yaw):
		score -= 12.0      # no floor to walk onto: a table, a rail or a wall at your feet (castle_check.gd asks for a metre)
	if _free(yaw) < 2.0:
		score -= 8.0      # a wall in your face
	elif near < 0.9:
		score -= 2.0
	# what there is to see: things to use, and lamps, in the fan and in plain sight
	var eye := Vector3(me.pos.x, float(room.data.eye) + me.floor_y, me.pos.y)
	var seen := 0
	var spots: Array = []
	for i in room.labels.size():
		if room.labels[i] is Node3D and room.enabled[i]:
			spots.append(room.labels[i].global_position)
	for l in room.find_children("*", "OmniLight3D", true, false):
		if l.visible and l.light_energy > 0.3:
			spots.append(l.global_position)
	for p in spots:
		var v: Vector3 = p - eye
		var dist := v.length()
		if dist < 0.8 or dist > 9.0:
			continue
		var ang := absf(wrapf(atan2(-v.x, -v.z) - yaw, -PI, PI))
		if ang < deg_to_rad(38.0):
			var hit: Dictionary = me.sight.tri.intersect_segment(eye, p)
			if hit.is_empty() or eye.distance_to(hit.position) > dist - 0.3:
				seen += 1
	return score + 0.4 * minf(seen, 6)
