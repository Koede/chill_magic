extends "res://scripts/check_base.gd"
## Scenes load clean and nothing is missing (FWI-84):
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/parity.gd -- --load-test
## Every scene is opened and the engine's own errors and warnings are caught while it stands; every model has meshes
## with triangles and a material; every file a script or scene names is there; the room data's node names are in the
## model; the web's rooms are listed with what Godot has of them; the models stay inside a size budget.

## each model under GitHub's 50 MB advice (README), and all of them together under this (160 until 5 Dec 2026; raised
## by 40 for model/polish/props, the ~55 shared props that furnish every room: scripts/godot/make_room_polish.py)
const ONE_MB := 50.0
const ALL_MB := 200.0
const ABOUT := ["file", "texture", "shader", "uid", "resource", "not found", "missing", "load"]
const SCENES := ["res://main.tscn", "res://scenes/bath.tscn"]
## web folder -> the Godot scene that carries it
const PORTED := {"bedroom": "res://main.tscn", "bathhouse": "res://scenes/bath.tscn", "kitchen": "res://scripts/bubble_kitchen.gd"}
## web rooms with no Godot room yet -> who tracks it (the five of FWI-64 to FWI-68 are ported)
const UNPORTED := "castle plan, design bible section 20 rows 55 and 56"
## data that names files which are not meant to be there yet: said as SKIP, not as a fault
const RESIDENTS := "res://data/residents.json"      # the loader leaves out any resident whose model is not there (FWI-257, shelved)
## folders of web/ that are not rooms: the game shell and a kit of wing parts
const NOT_ROOMS := ["game", "wing-kit"]

class Catch extends Logger:
	var got: Array[String] = []
	var lock := Mutex.new()
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, kind: int, _trace: Array) -> void:
		lock.lock()
		got.append("%s %s (%s:%d)" % [["ERROR", "WARNING", "SCRIPT ERROR", "SHADER ERROR"][kind], rationale if rationale != "" else code, file.get_file(), line])
		lock.unlock()
	func take() -> Array[String]:
		lock.lock()
		var out := got.duplicate()
		got.clear()
		lock.unlock()
		return out

var catch := Catch.new()

func files(dir: String, endings: Array, out: Array = []) -> Array:
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.get_extension() in endings:
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if not sub.begins_with(".") and sub != "shots":
			files(dir.path_join(sub), endings, out)
	return out

func _ready() -> void:
	OS.add_logger(catch)
	await frames(2)
	_named_files()
	_scripts()
	_models()
	_room_data("res://model/CircleRoom.json", "res://model/CircleRoom.glb")
	_room_data("res://model/LanternBath.json", "res://model/LanternBath.glb")
	for f in files("res://model/wings", ["json"]):
		if not f.ends_with("_keep.json"):
			_room_data(f, f.get_basename() + ".glb")
	_web_rooms()
	var scenes: Array = SCENES.duplicate()
	scenes.append_array(files("res://scenes/wings", ["tscn"]))
	for path in scenes:
		catch.take()
		var err := get_tree().change_scene_to_file(path)
		await wait(3.0)
		var now := get_tree().current_scene
		ok("%s opens" % path, err == OK and now != null and now.scene_file_path == path and now.get_child_count() > 0, [err, now])
		# errors of every kind, and warnings about files, textures, shaders and ids
		var said := catch.take().filter(func(l): return not l.begins_with("WARNING") or ABOUT.any(func(w): return l.to_lower().contains(w)))
		var seen := {}
		for line in said:
			seen[line] = int(seen.get(line, 0)) + 1
		ok("%s: no errors, nor warnings about files, as it loads" % path, said.is_empty(), "%d, first: %s" % [said.size(), seen.keys().slice(0, 4)])
	OS.remove_logger(catch)
	done("LOAD")

# every "res://..." a script, scene or data file names outright is a file that is there
func _named_files() -> void:
	var names := RegEx.create_from_string("res://[A-Za-z0-9_\\-./]+\\.(?:gd|gdshader|tscn|tres|glb|json|png|jpg|ogg|wav|ttf)\\b")
	var gone := {}
	var later := {}
	var castle: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/castle.json")).rooms
	var unbuilt := castle.values().filter(func(r): return not r.get("live", false)).map(func(r): return r.get("scene", ""))
	var count := 0
	for f in files("res://scripts", ["gd"]) + files("res://scenes", ["tscn"]) + files("res://data", ["json"]) + files("res://shaders", ["gdshader"]) + ["res://main.tscn", "res://project.godot", "res://default_bus_layout.tres"]:
		for found in names.search_all(FileAccess.get_file_as_string(f)):
			var path := found.get_string()
			if path.begins_with("res://shots/"):
				continue
			count += 1
			if not (FileAccess.file_exists(path) or ResourceLoader.exists(path)):
				if str(f) == RESIDENTS and path.begins_with("res://model/folk/") or f.ends_with("castle.json") and path in unbuilt:
					later[path.get_file()] = true
				else:
					gone[path] = f.get_file()
	ok("every file named by a script, scene or data file is there", gone.is_empty() and count > 20, "%d names, missing %s" % [count, gone])
	if not later.is_empty():
		skip("%d files named ahead of time" % later.size(), "castle rooms not live yet and residents with no model (FWI-257): %s" % ", ".join(later.keys()))

func _scripts() -> void:
	var broken := []
	var list: Array = files("res://scripts", ["gd"]) + files("res://shaders", ["gdshader"])
	for f in list:
		var r = load(f)
		if r == null or r is GDScript and not r.can_instantiate():
			broken.append(f.get_file())
	var said := catch.take().filter(func(l): return l.begins_with("SCRIPT") or l.begins_with("SHADER"))
	ok("every script and shader loads", broken.is_empty() and said.is_empty(), "%d files, broken %s %s" % [list.size(), broken, said.slice(0, 3)])

func _models() -> void:
	var total := 0.0
	var list: Array = files("res://model", ["glb"])
	for f in list:
		var mb: float = FileAccess.open(f, FileAccess.READ).get_length() / 1048576.0
		total += mb
		var name_: String = str(f).trim_prefix("res://model/")
		ok("%s is under %d MB" % [name_, ONE_MB], mb < ONE_MB, "%.1f MB" % mb)
		if not FileAccess.file_exists(f + ".import"):
			skip("%s loads" % name_, "it has no import settings, so nothing in the game can load it (residents are shelved, FWI-257)")
			continue
		var scene = load(f)
		if scene == null:
			ok("%s loads" % name_, false)
			continue
		var node: Node = scene.instantiate()
		var meshes := node.find_children("*", "MeshInstance3D", true, false)
		var empty := []
		var bare := []
		for mi: MeshInstance3D in meshes:
			if mi.mesh == null or mi.mesh.get_surface_count() == 0:
				empty.append(str(mi.name))
				continue
			for i in mi.mesh.get_surface_count():
				var arrays: Array = mi.mesh.surface_get_arrays(i)
				var index = arrays[Mesh.ARRAY_INDEX]
				var corners: int = index.size() if index != null and index.size() > 0 else arrays[Mesh.ARRAY_VERTEX].size()
				if corners < 3:
					empty.append(str(mi.name))
				if mi.get_active_material(i) == null:
					bare.append(str(mi.name))
		ok("%s: has meshes, none without triangles" % name_, meshes.size() > 0 and empty.is_empty(), "%d meshes, empty %s" % [meshes.size(), empty.slice(0, 6)])
		ok("%s: no surface left at the default grey" % name_, bare.is_empty(), "%d bare: %s" % [bare.size(), bare.slice(0, 6)])
		node.free()
	ok("all models together are under %d MB" % ALL_MB, total < ALL_MB, "%.1f MB in %d files" % [total, list.size()])

# every node the room's data names ("n1747") is a node of its model
func _room_data(json: String, glb: String) -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(json))
	var scene = load(glb) if ResourceLoader.exists(glb) else null
	if data == null or scene == null:
		ok("%s and its model load" % json.get_file(), false, [data != null, scene != null])
		return
	var node: Node = scene.instantiate()
	var have := {str(node.name): true}
	for c in node.find_children("*", "", true, false):
		have[str(c.name)] = true
	var like := RegEx.create_from_string("^n\\d+$")
	var named := {}
	var used := {}      # named for anything but hiding
	_names(data, named, like)
	var rest: Dictionary = data.duplicate()
	rest.erase("hidden")
	_names(rest, used, like)
	var gone := used.keys().filter(func(n): return not have.has(n))
	ok("%s: every node it works with is in the model" % json.get_file(), gone.is_empty(), "%d named, missing %s" % [named.size(), gone.slice(0, 8)])
	var stale := named.keys().filter(func(n): return not have.has(n) and not used.has(n))
	if not stale.is_empty():
		skip("%s: %d names in its hidden list are not in the model" % [json.get_file(), stale.size()], "FWI-84: nothing is left there to hide: %s" % ", ".join(stale))
	node.free()

func _names(v, out: Dictionary, like: RegEx) -> void:
	if v is String:
		if like.search(v) != null:
			out[v] = true
	elif v is Array:
		for x in v:
			_names(x, out, like)
	elif v is Dictionary:
		for x in v.values():
			_names(x, out, like)

func _web_rooms() -> void:
	var web: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/web_parity.json")).rooms
	print("| web room | Godot | where, or who tracks it |")
	var missing := []
	for r in web:
		if r in NOT_ROOMS:
			continue
		var scene: String = PORTED.get(r, "res://scenes/wings/%s.tscn" % r)
		var there := ResourceLoader.exists(scene)
		print("| %s | %s | %s |" % [r, "ported" if there else "missing", scene.trim_prefix("res://") if there else UNPORTED])
		if PORTED.has(r) or r in ["observatory", "potion-lab", "greenhouse", "garden", "library"]:
			ok("web room %s has its Godot room" % r, there, scene)
		elif not there:
			missing.append(r)
	if not missing.is_empty():
		skip("%d web rooms not ported yet" % missing.size(), "%s: %s" % [UNPORTED, ", ".join(missing)])
