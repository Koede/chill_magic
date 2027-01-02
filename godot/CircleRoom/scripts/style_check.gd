extends Node
## A quick check of a room's building style (FWI-325), started by style.gd when the room runs with --styletest:
##   godot --headless --path . res://scenes/wings/<room>.tscn -- --styletest [--style=<slug>]
## After the room has settled it prints what the style did (slug, kit, restyled surfaces, extra lights, eye and walk)
## with a PASS or FAIL line for each thing it can test, then DONE, then quits.

const SETTLE := 90
var frames := 0
var fails := 0

func _process(_dt: float) -> void:
	frames += 1
	if frames == SETTLE:
		_report()
		print("DONE style check: %d failed" % fails)
		get_tree().quit(1 if fails > 0 else 0)

func _ok(test: bool, what: String) -> void:
	if not test:
		fails += 1
	print(("PASS " if test else "FAIL ") + what)

func _report() -> void:
	var room: Node = get_parent()
	var st: Node = room.get("style") if room != null else null
	_ok(st != null, "the room has a Style node")
	if st == null:
		return
	print("style: %s in %s" % [st.get("slug"), room.get("id") if room.get("id") != null else room.name])
	_ok(st.get("s") is Dictionary and not (st.get("s") as Dictionary).is_empty(), "the style's card is loaded from styles.json")
	var kit: Node = st.get_node_or_null("Kit")
	_ok(kit != null, "the style's kit is running")
	var mats := 0
	var lights := 0
	for n in st.find_children("*", "", true, false):
		if n is Light3D:
			lights += 1
	for n in room.find_children("*", "MeshInstance3D", true, false):
		var m: Material = (n as MeshInstance3D).material_override
		if (m != null and m.resource_name.begins_with("real_")) or m is ShaderMaterial and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader.resource_path.ends_with("style_surface.gdshader"):
			mats += 1
	print("restyled meshes: %d, kit lights: %d" % [mats, lights])
	_ok(lights <= 6, "at most 6 extra lights")
	var eye = st.get("eye_offset")
	var walk = st.get("walk")
	print("eye offset: %s, walk: %s" % [eye, walk])
	if eye is float:
		_ok(is_finite(eye) and absf(eye) <= 1.5, "the eye offset is sane")
	if walk is float:
		_ok(is_finite(walk) and walk > 0.2 and walk < 2.0, "the walk speed is sane")
