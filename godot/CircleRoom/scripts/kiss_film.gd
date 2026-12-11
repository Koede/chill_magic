extends Node
## Debug film of a kiss (scripts/pair_kiss.gd) in the bath on rose-salt night, or in the circle room (--girlskissfilm=).
## The game is held still at chosen moments of the kiss and photographed from several sides, so each picture is of one
## instant seen from where nothing hides the faces. Run:
##   godot --fixed-fps 30 --resolution 960x540 --path godot/CircleRoom res://scenes/bath.tscn -- --kissfilm=/some/dir [--at=1,2.6,3.6,5.2,7.6,9.6] [--kisses=1] [--second=maren]
## (needs a window: Xvfb + lavapipe in the cloud, see the cloud-visual-checks note)

var bath
var kisses
var out := "/tmp/kissfilm"
var times := [1.0, 2.6, 3.6, 5.2, 7.6, 9.6]
var want_kisses := 1
var n := 0
var shot_from := Vector3.ZERO
var shot_at := Vector3.ZERO
var have_shot := false
var fov := 38.0

func _ready() -> void:
	bath = get_parent()
	process_priority = 500
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kissfilm="):
			out = a.trim_prefix("--kissfilm=")
		elif a.begins_with("--at="):
			times = Array(a.trim_prefix("--at=").split(",")).map(func(x): return x.to_float())
		elif a.begins_with("--kisses="):
			want_kisses = a.trim_prefix("--kisses=").to_int()
	DirAccess.make_dir_recursive_absolute(out)
	run.call_deferred()

func _aim(from: Vector3, at: Vector3) -> void:
	shot_from = from
	shot_at = at
	have_shot = true

# after the bath has placed your camera for the frame, the film puts it where it wants it (you cannot stand inside them)
func _process(_dt: float) -> void:
	if not have_shot:
		return
	bath.cam.global_position = shot_from
	bath.cam.look_at(shot_at, Vector3.UP)
	bath.cam.fov = fov

func run() -> void:
	while bath.get_node_or_null("EveningBath") == null or bath.get_node("EveningBath").kisses == null:
		await get_tree().process_frame
	kisses = bath.get_node("EveningBath").kisses
	while not kisses.staged or kisses.pair == null:
		await get_tree().process_frame
	var pair = kisses.pair
	var round_ := 0
	var next := 0
	while kisses.kisses < want_kisses + 1 and next < times.size():
		await get_tree().process_frame
		if kisses.under >= 0.0 or not pair.active:
			continue
		var key: float = pair.t
		if key < times[next]:
			continue
		var tag := "%04.1f" % times[next]
		next += 1
		Engine.time_scale = 0.0       # hold the moment
		var ma: Vector3 = pair._mouth(0)
		var mb: Vector3 = pair._mouth(1)
		var mid := (ma + mb) * 0.5
		var axis := mb - ma
		axis.y = 0
		axis = axis.normalized() if axis.length() > 0.01 else Vector3.RIGHT
		var side := axis.cross(Vector3.UP)
		if Slot.has(self, "--filmnohair"):       # for looking at the faces themselves: take the hair and caps off the two
			for act in pair.actors:
				for m in (act.node as Node).find_children("*", "MeshInstance3D", true, false):
					var nm := String(m.name).to_lower()
					if nm.contains("hair") or nm.contains("cap") or nm.contains("hat") or nm.contains("bang"):
						m.visible = false
		for shot in (["side", "other", "q1", "q2"] if not Slot.has(self, "--filmwide") else ["wide", "high", "high2", "front"]):
			var from := mid
			var at := mid + Vector3(0, -0.03, 0)
			fov = 30.0
			match shot:
				"side":
					from = mid + side * 0.85 + Vector3(0, 0.08, 0)
				"other":
					from = mid - side * 0.85 + Vector3(0, 0.08, 0)
				"q1":
					from = mid + side * 0.6 + axis * 0.5 + Vector3(0, 0.05, 0)
				"q2":
					from = mid - side * 0.6 - axis * 0.5 + Vector3(0, 0.05, 0)
				"high":      # from above one side: both faces in profile, nothing between
					from = mid + side * 0.35 + Vector3(0, 0.5, 0)
					fov = 28.0
				"high2":
					from = mid - side * 0.35 + Vector3(0, 0.5, 0)
					fov = 28.0
				"front":      # along their line, from beyond the shorter one's shoulder, above
					from = mid + axis * 0.9 + Vector3(0, 0.25, 0) + side * 0.15
					fov = 28.0
				"wide":
					from = mid + side * 1.7 + axis * 0.5 + Vector3(0, -0.1, 0)
					at = mid + Vector3(0, -0.3, 0)
					fov = 45.0
			_aim(from, at)
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			DebugFilm.photo(get_viewport(), "%s/t%s_%s.jpg" % [out, tag, shot])
			n += 1
		Engine.time_scale = 1.0
	print("KISS FILM DONE: %d pictures in %s" % [n, out])
	get_tree().quit(0)
