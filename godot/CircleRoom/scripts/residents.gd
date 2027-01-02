extends Node
## Castle residents in the circle room. Reads data/residents.json (made by scripts/godot/export_residents.py from
## data/npcs). Each resident whose room is this one, or whose fallback is this one while their room is not built,
## gets a figure at her spot if model/folk/<id>.glb exists. A missing model is skipped without an error, so the
## model worker's figures appear as they land.
## Poses are the model's own standing pose for now: "sit" and "stand" place the feet on the floor, "perch" lifts
## the bird to its perch height. Tone (affectionate, tsundere, reserved) is carried on the figure for the talk code.

const NpcIdle := preload("res://scripts/npc_idle.gd")
const Creature := preload("res://scripts/creature.gd")      # Pip and Bartleby
const Quests := preload("res://scripts/quests.gd")
const RainyDay := preload("res://scripts/rainy_day.gd")
const RealPeople := preload("res://scripts/real_people.gd")
const DATA := "res://data/residents.json"
const BUILT := ["circle", "observatory", "library", "potion-lab", "greenhouse", "garden", "entrance-hall", "dining-hall", "kitchen", "laundry", "infirmary", "headmaster-office", "bell-tower", "boathouse", "post-room", "cove-hut",
	"fountain-court", "tree-court", "apiary-court", "cloister-walk", "west-corridor", "lantern-alcoves", "herb-garth", "orchard-court",
	"founders-court", "washing-court", "sea-terrace", "cliff-garden", "moonwell-pavilion"]   # rooms built in Godot today
const PERCH_Y := 1.4

var room
var room_id := "circle"                 # which room this is: circle, or a wing's id (observatory, library, ...)
var people := {}                        # id -> Node3D (figure in this room)
var records := []                       # the residents this room places, for the residents check
var talk_wired := false                 # true once E-to-talk reaches a figure here; the check fails a model that cannot be spoken to
var own_key := false                    # no walker things here (the wings): this script takes E itself
const REACH := 2.4                      # metres; you can talk to someone this close and in front of you
var talked := {}                        # id -> how many times you have talked to them this visit
var last_talked := ""                   # who you spoke to last: they say goodbye when you walk off
var _bye_armed := false
var said := {}                          # id -> lines already said, so they do not repeat until all are used
var overheard                           # overheard.gd: their talk with each other
var rainy := false                      # the castle's weather (rainy_day.gd): people keep to different rooms when it rains
var all := []                           # every resident in the data, as written (dry-day placement, plus "rain" where it changes)
var moves := {}                         # id -> "in" or "out": someone waiting to come in out of the rain or go back out, until you are not looking
var _since := {}                        # id -> seconds that move has waited
var _poll := 0.0
const WAIT_MAX := 25.0                  # a move waits at most this long for you to look away, then happens anyway

# Place names a line can use. A line that names a place other than this room's is never said here
# (Pip's "kitchen range" line must not play by the bed). Room keys are the wing ids; the circle room is "circle".
const PLACES := {
	"kitchen": ["kitchen", "range"], "library": ["library", "bookcase", "shelves of books"], "observatory": ["observatory", "telescope", "dome"],
	"garden": ["garden"], "greenhouse": ["greenhouse"], "potion-lab": ["potion lab", "potion-lab", "cauldron"],
	"bath": ["bath"], "stair": ["stair"], "tower": ["tower"], "laundry": ["laundry"], "bell-tower": ["bell tower", "bells"],
	"study": ["study"], "office": ["office"], "dormitory": ["dormitor", "dorm"], "cellar": ["cellar"],
}

func setup(r, id := "circle") -> void:
	room = r
	room_id = id
	talk_wired = room.has_method("speak_line")
	rainy = RainyDay.raining()
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if data == null:
		return
	all = data.residents
	for rec0 in all:
		var rec := _placed(rec0)
		if not _belongs_here(rec):
			continue
		records.append(rec)
		_place(rec)
	_register_talk()
	if not Slot.has(self, "--nooverheard"):      # what they say to each other when you are near (overheard.gd)
		overheard = load("res://scripts/overheard.gd").new()
		overheard.name = "Overheard"
		add_child(overheard)
		overheard.setup(self)

## A resident as they stand in the current weather: on a rainy day whatever "rain" says replaces the room, spot, facing,
## pose and stroll (the line is kept as "rain_line"); otherwise the record as written.
func _placed(rec0: Dictionary) -> Dictionary:
	var rec: Dictionary = _by_hour(rec0).duplicate()     # the daily routine first, rain over it
	var rain = rec0.get("rain")
	if rainy and rain is Dictionary:
		for k in ["room", "spot", "face", "pose", "wander"]:
			if rain.has(k):
				rec[k] = rain[k]
		rec["fallback"] = ""
		rec["rain_line"] = str(rain.get("line", ""))
		rec["rained"] = rain.has("room")
	return rec

## Builds one figure at the record's spot and starts its idle. Returns it, or null when nothing is made (no model yet,
## held back, no spot).
func _place(rec: Dictionary) -> Node3D:
	if not rec.get("ready", true):
		print("HELD %s: not placed until its look check passes" % rec.id)
		return null
	var path: String = rec.model
	var inst: Node3D = null
	if ResourceLoader.exists(path):
		inst = load(path).instantiate()
		lower_arms(inst)                # the people's models are T-posed; they stand with their arms down
		inst.set_meta("sight_skip", true)      # a person is not a wall: where you may stand and look does not reckon with them (sight.gd)
		dress(inst, rec)                # the data's fixes to the VRoid export (darker trousers and the like)
		RealPeople.finish(inst)         # skin, hair and eyes of the photoreal ones
	elif rec.get("look") != null and DisplayServer.get_name() != "headless":
		# (not built headless: nothing there draws, and freeing the joined head-and-body women in the dummy renderer makes it log
		# 'Parameter "material" is null', which the load check blames on the next scene. Not tracked down further.)
		inst = preload("res://scripts/npc_figure.gd").build(rec.look)     # the stand-in until a real model lands
	if inst == null:
		return null                     # the model worker has not made it yet
	if rec.spot == null:
		print("NOSPOT %s: no spot in this room yet" % rec.id)
		inst.free()
		return null
	room.add_child(inst)
	var spot := Vector3(rec.spot[0], rec.spot[1], rec.spot[2])
	if rec.pose == "perch":
		spot.y = PERCH_Y
	elif rec.pose == "sit" and rec.get("look") != null:
		pass                            # on a seat: the spot is where the seat is, not floor
	else:
		spot = _on_floor(spot)
	inst.position = spot
	inst.rotation.y = deg_to_rad(float(rec.yaw))
	if rec.get("face") != null:
		var d := Vector2(rec.face[0] - spot.x, rec.face[1] - spot.z)
		if d.length() > 0.01:
			inst.rotation.y = atan2(-d.x, -d.y)      # the figures face -Z (VRM)
	inst.set_meta("resident", rec)
	if rec.pose == "sit" and rec.get("look") != null:
		_sit(inst, spot.y)
	people[rec.id] = inst
	if Creature.has(rec.id, inst):
		var alive := Creature.new()
		alive.name = "Alive"
		inst.add_child(alive)
		alive.start(rec.id, inst)
	elif rec.get("look") != null or ResourceLoader.exists(path):
		var idle := Node.new()
		idle.set_script(NpcIdle)
		inst.add_child(idle)
		if rec.get("wander") != null and rec.pose != "sit":
			if _astar == null:
				_build_astar()
			idle.host = self
			idle.home = inst.position
			idle.wander = float(rec.wander)
	return inst

## The castle's weather changed (wing.gd set_mood). Whoever rain moves here comes in, whoever it moves away goes out; each
## move waits until you are not looking at the spot, so nobody pops in or out in front of you (WAIT_MAX at the longest).
func weather(on: bool) -> void:
	if on == rainy or all.is_empty():
		return
	rainy = on
	moves.clear()
	_since.clear()
	for rec0 in all:
		var here := _listed(rec0.id)
		var rec := _placed(rec0)
		var there := _belongs_here(rec)
		if here and not there:
			moves[rec0.id] = "out"
		elif there and not here:
			moves[rec0.id] = "in"
		elif here and there:
			_restate(rec)      # stays put, but says something different about the weather
	_poll = 0.0
	_settle(true)

func _listed(id: String) -> bool:
	for r in records:
		if r.id == id:
			return true
	return false

func _restate(rec: Dictionary) -> void:
	for i in records.size():
		if records[i].id == rec.id:
			records[i] = rec
	if people.has(rec.id):
		people[rec.id].set_meta("resident", rec)

func _unseen(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or DisplayServer.get_name() == "headless":
		return true
	return not cam.is_position_in_frustum(p + Vector3(0, 0.9, 0)) or cam.global_position.distance_to(p) > 14.0

func _settle(first := false) -> void:
	for id in moves.keys():
		var kind: String = moves[id]
		var rec0 = null
		for r0 in all:
			if r0.id == id:
				rec0 = r0
		if rec0 == null:
			moves.erase(id)
			continue
		var rec := _placed(rec0)
		var at := Vector3.ZERO
		if kind == "out":
			at = people[id].global_position if people.has(id) else Vector3.ZERO
		elif rec.spot != null:
			at = room.to_global(Vector3(rec.spot[0], rec.spot[1], rec.spot[2]))
		_since[id] = float(_since.get(id, 0.0)) + (0.0 if first else 0.5)
		if not (_unseen(at) or float(_since[id]) >= WAIT_MAX):
			continue
		moves.erase(id)
		_since.erase(id)
		if kind == "out":
			_remove(id)
		else:
			records.append(rec)
			if _place(rec) != null:
				_register_one(id)

func _remove(id: String) -> void:
	records = records.filter(func(r): return r.id != id)
	if people.has(id):
		people[id].queue_free()
		people.erase(id)
	if last_talked == id:
		last_talked = ""
	talked.erase(id)

## The VRoid figures are made in a T pose (arms out along the shoulders). Lower each upper arm to hang at the side:
## the left arm turns ARM_DROP degrees about Z, the right the other way, both about the bone's own rest pose; then a
## relaxed standing pose: the upper arms a touch forward, the elbows a little bent, the fingers loosely curled (a T-posed
## hand held flat reads as a mannequin). The figure faces -Z, its left arm lies along -X in the rest pose.
const ARM_DROP := 79.0
const ELBOW := 14.0
const CURL := [12.0, 20.0, 16.0]        # degrees at the first, second and third finger joints

static func lower_arms(inst: Node3D) -> bool:
	var skel: Skeleton3D = null
	for n in inst.find_children("*", "Skeleton3D", true, false):
		skel = n
		break
	if skel == null:
		return false
	var done := false
	for side in ["L", "R"]:
		var k := 1.0 if side == "L" else -1.0
		var i := skel.find_bone("J_Bip_%s_UpperArm" % side)
		if i < 0:
			continue
		# a delta on the rest pose: down at the side, then 6 degrees forward
		skel.set_bone_pose_rotation(i, Quaternion(Vector3(1, 0, 0), deg_to_rad(6)) * Quaternion(Vector3(0, 0, 1), deg_to_rad(ARM_DROP * k)))
		done = true
		var e := skel.find_bone("J_Bip_%s_LowerArm" % side)
		if e >= 0:
			skel.set_bone_pose_rotation(e, Quaternion(Vector3(0, 1, 0), deg_to_rad(-ELBOW * k)))
		var h := skel.find_bone("J_Bip_%s_Hand" % side)
		if h >= 0:          # the palm turned in to the thigh
			skel.set_bone_pose_rotation(h, Quaternion(Vector3(1, 0, 0), deg_to_rad(-8 * k)))
		for f in ["Index", "Middle", "Ring", "Little"]:
			for j in 3:
				var b := skel.find_bone("J_Bip_%s_%s%d" % [side, f, j + 1])
				if b >= 0:
					skel.set_bone_pose_rotation(b, Quaternion(Vector3(0, 0, 1), deg_to_rad(CURL[j] * k)))
		for j in 3:
			var tb := skel.find_bone("J_Bip_%s_Thumb%d" % [side, j + 1])
			if tb >= 0 and j > 0:
				skel.set_bone_pose_rotation(tb, Quaternion(Vector3(0, 1, 0), deg_to_rad(-10 * k)))
	return done

## VRoid exports its toon materials as unlit (KHR_materials_unlit): imported as is, a resident glows like a lamp in a dark
## room and ignores candles and dusk. Make every surface lit with a soft wrap-around diffuse and no shine, so the figure
## takes the room's light like the furniture does, the toon look kept. The eye highlight stays unlit (a catchlight).
const SKIN_WARM := Color(1.0, 0.93, 0.88)

static func _is_vroid(inst: Node3D) -> bool:
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var src = mi.mesh.surface_get_material(0)
			if src != null and str(src.resource_name).begins_with("N00_"):
				return true
	return false

static func light_up(inst: Node3D) -> void:
	if not _is_vroid(inst):
		return                          # Pip and Bartleby are made another way and keep their own materials
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src = mi.get_surface_override_material(s)
			if src == null:
				src = mi.mesh.surface_get_material(s)
			if not src is BaseMaterial3D:
				continue
			var name_ := str(src.resource_name)
			if name_.contains("EyeHighlight"):
				continue
			var mat: BaseMaterial3D = src.duplicate()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			mat.roughness = 1.0
			mat.metallic = 0.0
			if name_.contains("_SKIN") and mat.albedo_color.is_equal_approx(Color.WHITE):
				mat.albedo_color = SKIN_WARM       # VRoid's default skin is paper-white once it is lit: a touch of warmth
			if name_.contains("_FACE") or name_.contains("_EYE") or name_.contains("Face_00_SKIN"):
				mat.disable_receive_shadows = true      # no hard nose and fringe shadows across a toon face
			if name_.contains("MATCAP"):
				mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
				mat.roughness = 0.35
				mat.metallic = 0.6 if name_.contains("Frame") else 0.0
			mi.set_surface_override_material(s, mat)

## Fixes to a VRoid model from the data ("fix" in residents.json, written by export_residents.py), so a colour can be put
## right without a round trip through VRoid Studio:
##   tint   {material-name part: "#rrggbb"}  multiplies the texture by the colour on every surface whose material name
##          holds that part (VRoid names them like N00_002_01_Bottoms_01_CLOTH (Instance)).
##   height metres: the figure is scaled to stand this tall.
static func dress(inst: Node3D, rec: Dictionary) -> void:
	var fix = rec.get("fix")
	if not fix is Dictionary:
		light_up(inst)
		return
	var tint = fix.get("tint")
	if tint is Dictionary:
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var src = mi.mesh.surface_get_material(s)
				if src == null:
					continue
				for part in tint:
					if str(src.resource_name).contains(part):
						var mat: Material = src.duplicate()
						if mat is BaseMaterial3D:
							(mat as BaseMaterial3D).albedo_color = Color.html(tint[part])
						elif mat is ShaderMaterial:
							for key in ["_Color", "albedo", "_MainColor", "_ShadeColor"]:
								if (mat as ShaderMaterial).get_shader_parameter(key) != null:
									var k := Color.html(tint[part])
									if key == "_ShadeColor":
										k = k.darkened(0.35)
									(mat as ShaderMaterial).set_shader_parameter(key, k)
						mi.set_surface_override_material(s, mat)
						break
	if fix.has("height"):
		var top := 0.0
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh != null:
				top = maxf(top, (mi.transform * mi.get_aabb()).end.y)
		if top > 0.5:
			inst.scale *= float(fix.height) / top
	light_up(inst)

## Sitting: the thighs forward, the shins down, and the whole figure lowered until the hips are on the seat (spot.y is the seat top).
func _sit(inst: Node3D, seat_y: float) -> void:
	var sk: Skeleton3D = null
	for n in inst.find_children("*", "Skeleton3D", true, false):
		sk = n
		break
	if sk == null:
		return
	for side in ["L", "R"]:
		var up := sk.find_bone("J_Bip_%s_UpperLeg" % side)
		var lo := sk.find_bone("J_Bip_%s_LowerLeg" % side)
		if up >= 0:
			sk.set_bone_pose_rotation(up, sk.get_bone_rest(up).basis.get_rotation_quaternion() * Quaternion(Vector3(1, 0, 0), deg_to_rad(86)))
		if lo >= 0:
			sk.set_bone_pose_rotation(lo, sk.get_bone_rest(lo).basis.get_rotation_quaternion() * Quaternion(Vector3(1, 0, 0), deg_to_rad(-80)))
	var hips := sk.find_bone("J_Bip_C_Hips")
	var hip_y: float = ((sk.global_transform * sk.get_bone_global_pose(hips)).origin - inst.global_transform.origin).y if inst.is_inside_tree() else (sk.get_bone_global_pose(hips).origin * sk.global_transform.basis.get_scale()).y
	inst.position.y = seat_y + 0.1 - hip_y

## Routes. The wing's walkable cells, grown by 0.3 m so nobody brushes a shelf, as an A* grid; a figure asks for a route to a spot.
var _astar: AStarGrid2D
var _g

func _build_astar() -> void:
	var data = room.get("data")
	if data == null or not (data is Dictionary) or not data.has("grid"):
		return
	_g = data.grid
	var cells: String = _g.levels[0].cells
	var nx: int = _g.nx
	var nz: int = _g.nz
	var m := PackedByteArray()
	m.resize(nx * nz)
	for i in nx * nz:
		m[i] = 1 if cells[i] == "1" else 0
	var step := 2                                # a route cell is 2 grid cells (0.16 m); 4 route cells (0.64 m) of clearance would be too much: use 2
	var w := nx / step
	var h := nz / step
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, w, h)
	_astar.cell_size = Vector2(1, 1)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	var clear := 2                               # route cells: 0.32 m
	for z in h:
		for x in w:
			var ok := true
			for dz in range(-clear, clear + 1):
				for dx in range(-clear, clear + 1):
					var gx := (x + dx) * step
					var gz := (z + dz) * step
					if gx < 0 or gz < 0 or gx >= nx or gz >= nz or m[gz * nx + gx] == 0:
						ok = false
						break
				if not ok:
					break
			_astar.set_point_solid(Vector2i(x, z), not ok)

func _cell(p: Vector3) -> Vector2i:
	var c: float = _g.cell * 2.0
	return Vector2i(int((p.x - _g.x0) / c), int((p.z - _g.z0) / c))

## A list of world points from a to b, or [] when there is no way (or no grid: the circle room has none)
func route(a: Vector3, b: Vector3) -> Array:
	if _astar == null:
		return []
	var ca := _cell(a)
	var cb := _cell(b)
	if not _astar.region.has_point(ca) or not _astar.region.has_point(cb) or _astar.is_point_solid(cb):
		return []
	if _astar.is_point_solid(ca):
		return []
	var ids := _astar.get_id_path(ca, cb)
	var out := []
	var c: float = _g.cell * 2.0
	for p in ids:
		out.append(Vector3(_g.x0 + (p.x + 0.5) * c, a.y, _g.z0 + (p.y + 0.5) * c))
	return out

## A wing's walkable cells (model/wings/<room>.json "grid"): a spot that is not one is moved to the nearest that is.
func _on_floor(spot: Vector3) -> Vector3:
	var data = room.get("data")
	if data == null or not (data is Dictionary) or not data.has("grid") or data.grid.levels.is_empty():
		return spot
	var g = data.grid
	var cells: String = g.levels[0].cells
	var best := spot
	var best_d := 1e9
	var c: float = g.cell
	var r := 0.0
	for ring in range(0, 40):               # out to about 3 m
		r = ring * c
		for dx in range(-ring, ring + 1):
			for dz in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				var ix := int((spot.x - g.x0) / c) + dx
				var iz := int((spot.z - g.z0) / c) + dz
				if ix < 6 or iz < 6 or ix >= g.nx - 6 or iz >= g.nz - 6:
					continue
				# the whole 0.4 m round must be walkable, so nobody stands in a shelf
				var ok := true
				for ax in [-5, 0, 5]:
					for az in [-5, 0, 5]:
						if cells[(iz + az) * g.nx + ix + ax] != "1":
							ok = false
				if ok:
					var d := Vector2(dx, dz).length()
					if d < best_d:
						best_d = d
						best = Vector3(g.x0 + ix * c, spot.y, g.z0 + iz * c)
		if best_d < 1e8:
			break
	if best_d < 1e8 and best.distance_to(spot) > 0.05:
		print("MOVED %s spot %s -> %s (not walkable)" % [room_id, str(spot), str(best)])
	return best

## Daily routine: inside the hours of its "alt" a resident stands in that other room instead of at home (data from
## scripts/godot/export_residents.py ROUTINE). The hour is the castle clock (CastleTime).
func castle_hour() -> int:
	return int(CastleTime.at(room).hour)       # the castle's one clock (CastleTime also honours --hour=H)

func _by_hour(rec: Dictionary) -> Dictionary:
	var alts = rec.get("alt")
	if alts == null:
		return rec
	if alts is Dictionary:
		alts = [alts]
	var h := castle_hour()
	var alt = null
	for one in alts:                    # a day can hold several places (export_residents.py ROUTINE and VISITS)
		var a: int = int(one["from"])
		var b: int = int(one["to"])
		if (h >= a and h < b) if a < b else (h >= a or h < b):
			alt = one
			break
	if alt == null:
		return rec
	var moved: Dictionary = rec.duplicate()
	moved["room"] = alt.room
	moved["spot"] = alt.spot
	moved["face"] = alt.face
	moved["wander"] = rec.get("wander")
	return moved

func _belongs_here(rec: Dictionary) -> bool:
	if rec.room in BUILT:
		return rec.room == room_id
	return rec.fallback == room_id

func tone(id: String) -> String:
	return people[id].get_meta("resident").tone if people.has(id) else ""

func lines_for(id: String, situation: String) -> Array:
	for rec in records:
		if rec.id == id:
			var out := []
			for l in rec.lines:
				if l.situation == situation:
					out.append(l.text)
			return out
	return []

## Talk. Each placed resident is one of the walker's things (room_things.gd), so the nearest one you are facing
## takes the E prompt and the E key, the same rule as the lanterns, the desk and the rest. Wings have no walker
## things, so there this script takes E itself while a resident is in reach and in front.
func _register_talk() -> void:
	var walker = room.get("player")
	var hands = walker.get("hands") if walker != null else null
	if hands != null:
		for id in people:
			# Pip sits by the reading bench: furniture you are facing (priority 0) comes before talking to him (FWI-178)
			hands.add("talk_" + id, Callable(self, "_talk_pos").bind(id), REACH,
				Callable(self, "_talk_label").bind(id), Callable(self, "talk").bind(id), {"pri": -0.15 if id == "pip" else 0.3})
		talk_wired = true
	else:
		own_key = true

func _register_one(id: String) -> void:
	var walker = room.get("player")
	var hands = walker.get("hands") if walker != null else null
	if hands != null and people.has(id):
		hands.add("talk_" + id, Callable(self, "_talk_pos").bind(id), REACH,
			Callable(self, "_talk_label").bind(id), Callable(self, "talk").bind(id), {"pri": -0.15 if id == "pip" else 0.3})

func _talk_pos(id: String) -> Vector3:
	return people[id].global_position + Vector3(0, 0.55, 0) if people.has(id) else Vector3.ZERO

func _talk_label(id: String) -> String:
	var walker = room.get("player")
	if id == "pip" and walker != null and walker.get("hands") != null and not walker.hands.seat.is_empty():
		return ""      # from a seat (the bench is beside him) E gets you up
	return "talk to %s" % people[id].get_meta("resident").name if people.has(id) else ""

func _input(ev: InputEvent) -> void:
	if not own_key or not (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_E):
		return
	if _wing_busy():
		return
	var near := _near_in_front()
	if near != "":
		talk(near)
		get_viewport().set_input_as_handled()

## In a wing the room's own things (a seat, a book, a lamp chain) have the E key first, as they do in the walker (hands
## before talk): nothing is said to you while one is faced, a seat is taken, a page is open or a film is running, so a
## resident standing in front of a window seat no longer swallows the E that would sit you down or get you up again.
func _wing_busy() -> bool:
	var w = room.get("player")
	if w == null:
		return false
	if int(w.get("target") if w.get("target") != null else -1) >= 0:
		return true
	if not w.seat.is_empty() or not w.ride.is_empty() or w.held:
		return true
	return room.panel.visible

func _near_in_front() -> String:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return ""
	var best := REACH
	var out := ""
	var fwd := -cam.global_transform.basis.z
	for id in people:
		var to: Vector3 = people[id].global_position + Vector3(0, 1.0, 0) - cam.global_position
		if to.length() < best and fwd.dot(to.normalized()) > 0.6:
			best = to.length()
			out = id
	return out

## True when a line names no place other than this room's.
func _fits_here(text: String) -> bool:
	var low := text.to_lower()
	for key in PLACES:
		if key == room_id:
			continue
		for word in PLACES[key]:
			if low.contains(word):
				return false
	return true

## First a greeting for the hour; then, each time you come back to them, gossip, the weather (or the rain, when it rains), a hint
## about the castle, and so on round.
func _next_situation(id: String) -> String:
	var n := int(talked.get(id, 0))
	if n == 0:
		return "greeting"
	var raining := false
	var m = room.get("mood")
	var md = room.get("data")
	if m != null and int(m) >= 0 and md is Dictionary and md.has("moods"):
		var mid := str(md.moods[int(m)].id)
		raining = mid.contains("rain") or mid.contains("storm") or mid.contains("drizzle")
	var cycle := ["gossip", "rainy_night" if raining else "weather", "hint_secret"]
	return cycle[(n - 1) % cycle.size()]

func _greeting_for_hour() -> String:
	var h := int(Time.get_datetime_dict_from_system().hour)
	if h >= 5 and h < 12:
		return "greeting_morning"
	if h >= 12 and h < 17:
		return "greeting_afternoon"
	if h >= 17 and h < 21:
		return "greeting_evening"
	return "greeting_night"

## walking away from someone you talked to: a farewell line, once
func _process(d: float) -> void:
	if not moves.is_empty():
		_poll += d
		if _poll >= 0.5:
			_poll = 0.0
			_settle()
	if last_talked == "" or not people.has(last_talked):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var dist := cam.global_position.distance_to(people[last_talked].global_position + Vector3(0, 1.4, 0))
	if dist < 3.2:
		_bye_armed = true
	elif dist > 5.0 and _bye_armed:
		var lines := lines_for(last_talked, "farewell")
		var fit := []
		for l in lines:
			if _fits_here(l):
				fit.append(l)
		if not fit.is_empty() and room.has_method("speak_line"):
			_aloud(last_talked, fit[randi() % fit.size()])
		last_talked = ""
		_bye_armed = false

## said in the room's subtitle, and by the one who says it: the mouth and hands go with the words
func _aloud(id: String, text: String) -> void:
	room.speak_line(people[id].get_meta("resident").name, text)
	NpcIdle.speak_as(people[id], text)

func talk(id: String) -> String:
	var rec: Dictionary = people[id].get_meta("resident") if people.has(id) else {}
	if rec.is_empty():
		return ""
	var fit := []
	var any := []
	for l in rec.lines:
		if _fits_here(l.text):
			fit.append(l)
		any.append(l)
	if rainy and int(talked.get(id, 0)) == 0 and str(rec.get("rain_line", "")) != "":
		# their first word on a rainy day is about the rain (written for the move, so it need not pass _fits_here)
		talked[id] = 1
		last_talked = id
		if room.has_method("speak_line"):
			_aloud(id, str(rec.rain_line))
		return str(rec.rain_line)
	var errand: Dictionary = Quests.talk(room, id, int(talked.get(id, 0)))      # an errand to mention, or to hear done (quests.gd)
	if errand.text != "":
		talked[id] = int(talked.get(id, 0)) + 1
		last_talked = id
		if room.has_method("speak_line"):
			_aloud(id, errand.text)
		if errand.offer != "":
			Quests.prompt(room, errand.offer)
		return errand.text
	var situation := _next_situation(id)
	var pool := []
	for l in fit:
		if str(l.situation) == situation or (situation == "greeting" and str(l.situation) == _greeting_for_hour()):
			pool.append(l)
	if pool.is_empty():
		for l in fit:
			if str(l.situation).begins_with("greeting_"):
				pool.append(l)
	if pool.is_empty():
		pool = fit
	if pool.is_empty():
		print("TALK %s: no line fits this room" % id)
		return ""
	talked[id] = int(talked.get(id, 0)) + 1
	last_talked = id
	var used: Array = said.get(id, [])
	if used.size() >= pool.size():
		used = []
	var i := randi() % pool.size()
	while used.has(i) and used.size() < pool.size():
		i = randi() % pool.size()
	used.append(i)
	said[id] = used
	var text: String = pool[i].text
	if room.has_method("speak_line"):
		_aloud(id, text)
	return text

## For --residentstest: one report line per resident placed in this room.
func report() -> Array:
	var out := []
	for rec in records:
		var status := "missing model"
		if people.has(rec.id):
			status = "placed"
		out.append("%s (%s, %s, %s): %s at %s" % [rec.name, rec.id, rec.pose, rec.tone, status, str(rec.spot)])
	return out
