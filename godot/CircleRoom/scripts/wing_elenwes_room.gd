extends Node
## Elenwë's Room's own touches (web/elenwes-room/room.js). The web room points at plain invisible boxes for the window
## seat and the gift shelf (A.proxy); the export keeps them as white slabs, so they are hidden and kept only for aiming.

var room: Node3D

## The wardrobe and the stair behind it (web/elenwes-room/room.js, S.wardrobe and S.stair): the web room swings its two doors with a
## tween (a rotation of 2 radians about each hinge) and slides the back panel a metre aside to show the servants' stair, all in code,
## so the export holds no movement for either and the doors stayed shut in front of the panel (it could never be looked at).
const DOOR_OPEN := 2.0
const PANEL_SLIDE := 1.0
const HINGES := [["n161", 1.0], ["n165", -1.0]]      # the hinge nodes, and which way each leaf swings out into the room
var panel_proxy: MeshInstance3D
var dress
var furniture      # elenwes_furniture.gd: the bureau, the window seat and its tray, the dressing table, the bed, the bookcase
const Kit := preload("res://scripts/fine_kit.gd")

func _box(parent: Node3D, c: Vector3, size: Vector3, m: Material, name_: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.name = name_
	parent.add_child(mi)
	mi.position = c
	return mi

## The web room's wardrobe is a solid pine box (with a slab for its front and the back panel and clothes buried inside it), which only
## the web's picking could see past. Here it is a wardrobe: two sides, a top and a bottom, a frame round the front, and the dresses
## and the cloak hang inside, so the opened doors show them and the panel behind them can be seen and pushed.
func _hollow_wardrobe() -> void:
	var ward = room.nodes.get("n158")
	var carcass = room.nodes.get("n159")
	var front = room.nodes.get("n160")
	if ward == null or not carcass is MeshInstance3D or not front is MeshInstance3D:
		return
	var pine: Material = carcass.get_active_material(0) if dress == null else dress.painted
	var trim: Material = front.get_active_material(0) if dress == null else dress.painted_trim
	carcass.visible = false
	front.visible = false
	var t := 0.03
	_box(ward, Vector3(0, 1.05, -0.61), Vector3(0.6, 2.1, t), pine, "wardrobe side west")
	_box(ward, Vector3(0, 1.05, 0.61), Vector3(0.6, 2.1, t), pine, "wardrobe side east")
	_box(ward, Vector3(0, 2.085, 0), Vector3(0.6, t, 1.25), pine, "wardrobe top")
	_box(ward, Vector3(0, 0.015, 0), Vector3(0.6, t, 1.25), pine, "wardrobe floor")
	_box(ward, Vector3(0.3, 2.095, 0), Vector3(0.04, 0.05, 1.27), trim, "wardrobe frame top")
	_box(ward, Vector3(0.3, 0.025, 0), Vector3(0.04, 0.05, 1.27), trim, "wardrobe frame foot")
	_box(ward, Vector3(0.3, 1.06, -0.61), Vector3(0.04, 2.12, 0.05), trim, "wardrobe frame west")
	_box(ward, Vector3(0.3, 1.06, 0.61), Vector3(0.04, 2.12, 0.05), trim, "wardrobe frame east")
	for c in ["n87", "n89"]:      # nor are the lace curtains, which gather to the ends of their rail
		var lace = room.nodes.get(c)
		if lace != null:
			lace.set_meta("sight_skip", true)
	# the doors have no movement in the export (the web swings them in code): they are not a wall to the sight check once they swing
	for h in HINGES:
		var n = room.nodes.get(h[0])
		if n != null:
			n.set_meta("sight_skip", true)

## The servants' stair behind the panel: the room's west wall has a door-sized block in it just there (the export's n16, which the
## web never showed anything behind); take it out and the stair is real: a landing, six steps down into the dark, stone walls and
## a ceiling, a lamp on the way down. It is seen through the opened wardrobe when the panel slides aside.
func _stair_behind() -> void:
	var plug = room.nodes.get("n16")
	if not plug is MeshInstance3D:
		return
	plug.visible = false
	var shaft := Node3D.new()
	shaft.name = "ServantsStair"
	room.add_child(shaft)
	var stone := Kit.pbr("dressed_stone", Color("77716a"), 0.8, 1.0, 0.0, 0.9)
	var z0 := 2.7
	var z1 := 3.6
	var zc := (z0 + z1) / 2.0
	# the landing in the wall's thickness, then the flight going down west
	_box(shaft, Vector3(-0.15, -1.0, zc), Vector3(0.3, 2.0, z1 - z0), stone, "landing")
	for k in range(1, 7):
		var top := -0.22 * k
		_box(shaft, Vector3(-0.3 - 0.3 * (k - 0.5), (top - 2.0) / 2.0, zc), Vector3(0.3, top + 2.0, z1 - z0), stone, "step %d" % k)
	var run := 0.3 + 0.3 * 6
	_box(shaft, Vector3(-0.3 - (run - 0.3) / 2.0 - 0.15, 1.15, zc), Vector3(run - 0.3 + 0.3, 0.1, z1 - z0 + 0.2), stone, "ceiling")
	for sgn in [-1.0, 1.0]:
		_box(shaft, Vector3(-0.3 - (run - 0.3) / 2.0 - 0.15, -0.2, zc + sgn * ((z1 - z0) / 2.0 + 0.05)), Vector3(run, 2.8, 0.1), stone, "stair wall")
	_box(shaft, Vector3(-run - 0.35, -0.2, zc), Vector3(0.1, 2.8, z1 - z0 + 0.2), stone, "stair foot")
	var lamp := OmniLight3D.new()
	lamp.name = "StairLamp"
	lamp.light_color = Color(1.0, 0.69, 0.38)
	lamp.light_energy = 0.9
	lamp.omni_range = 3.0
	lamp.shadow_enabled = false
	shaft.add_child(lamp)
	lamp.position = Vector3(-0.9, 0.5, zc)

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--elendump"):
		_dump.call_deferred()
	var before: Array = room.data.grid.levels.map(func(l): return str(l.cells))
	if not Slot.has(self, "--noelenwedress"):
		dress = preload("res://scripts/elenwes_dress.gd").new()
		room.add_child(dress)
		dress.setup(room)
		if not Slot.has(self, "--noelenwefurniture"):
			furniture = preload("res://scripts/elenwes_furniture.gd").new()
			room.add_child(furniture)
			furniture.setup(room, dress)
		_carry_blocks(before)
	_undercut("n33", 0.014)
	_hollow_wardrobe()
	_stair_behind()
	_after_build.call_deferred()
	for ix in room.data.ix:
		var label := str(ix.label)
		if label == "look at the window seat":
			for n in ix.get("nodes", []):
				_aim_only(room.nodes.get(n))
		elif label == "look at the gift shelf":
			for n in ix.get("nodes", []):
				var m = room.nodes.get(n)
				if m is MeshInstance3D and m.mesh != null and _is_proxy(m.mesh.get_aabb().size):
					_aim_only(m)

## a door leaf standing right on the floor scrapes the boards (and the rug) as it swings: like any hung door it is cut a
## little short at the foot, its top kept where it meets the head of the frame
func _undercut(nm: String, gap: float) -> void:
	var leaf = room.nodes.get(nm)
	if not leaf is MeshInstance3D or leaf.mesh == null:
		return
	var box: AABB = leaf.global_transform * leaf.mesh.get_aabb()
	var h := box.size.y
	if h <= gap * 4.0:
		return
	var top := box.end.y
	leaf.scale.y *= (h - gap) / h
	box = leaf.global_transform * leaf.mesh.get_aabb()
	leaf.global_position.y += top - box.end.y

## the gift shelf's box is 0.2 x 0.3 x 2.0 m
func _is_proxy(s: Vector3) -> bool:
	return absf(s.x - 0.2) < 0.01 and absf(s.y - 0.3) < 0.01 and absf(s.z - 2.0) < 0.01

func _aim_only(n) -> void:
	if n is MeshInstance3D:
		n.visible = false
		n.set_meta("aim_hidden", true)

func _after_build() -> void:
	await room.get_tree().process_frame
	await room.get_tree().process_frame
	# the back panel is looked at where it hangs, shut: sliding the mesh away would take the thing away with it, so the thing
	# keeps an unseen copy of the panel in its place for aiming
	var panel = room.nodes.get("n169")
	if panel is MeshInstance3D and room.player != null and room.player.meshes.has(11):
		panel_proxy = MeshInstance3D.new()
		panel_proxy.mesh = panel.mesh
		panel_proxy.visible = false
		panel_proxy.set_meta("aim_hidden", true)
		panel.get_parent().add_child(panel_proxy)
		panel_proxy.transform = panel.transform
		room.player.meshes[11] = [panel_proxy]
	# in by the servants' stair from the kitchen: the way is open already, as the web room has it (?from=stair); --wardrobeopen
	# shows it that way for pictures
	if str(room.get_viewport().get_meta("castle_arrived", "")) == "kitchen/stair" or Slot.has(room, "--wardrobeopen"):
		_swing(true, 0.0)
		_slide(0.0)
		room.cursor[10] = 1
		room.labels[10] = "close the wardrobe"
		room.enabled[11] = true
		room.cursor[11] = 1
		room.labels[11] = room.data.ix[11].steps[1].label

func used(i: int, step: Dictionary) -> void:
	match str(step.label):
		"open the wardrobe":
			_swing(true, 0.8)
		"close the wardrobe":
			_swing(false, 0.8)
		"push the back panel":
			_slide(1.0)
	if str(step.label).begins_with("draw the lace curtains"):
		_curtains(str(step.label) == "draw the lace curtains back")
	if furniture != null:
		match str(step.label):
			"swing out the tea tray", "slide out the tea tray":
				furniture.tea(true, 1.2)
			"slide the tea tray back":
				furniture.tea(false, 1.2)
			"fold the bureau down into a desk":
				furniture.bureau(true, 1.5)
			"fold the bureau closed":
				furniture.bureau(false, 1.5)

## the export's recorded uses (sliding the stool) each carry a whole copy of the floor as it was exported, which would
## give back the cells the dress and the furniture took (the fern's stand, the bookcase): take them out of every copy too
func _carry_blocks(before: Array) -> void:
	for lv in before.size():
		var now: String = str(room.data.grid.levels[lv].cells)
		var taken := []
		for k in mini(now.length(), before[lv].length()):
			if before[lv][k] == "1" and now[k] != "1":
				taken.append(k)
		if taken.is_empty():
			continue
		for t in room.data.ix:
			for s in t.steps:
				for key in ["grid", "raw_grid"]:
					if s.has(key) and lv < s[key].size():
						var b: PackedByteArray = str(s[key][lv]).to_ascii_buffer()
						for k in taken:
							if k < b.size():
								b[k] = 48
						s[key][lv] = b.get_string_from_ascii()

## for the room check's second round: the bureau opened, so the letters, the flower and the latch inside it can be reached
func open_ways(_check) -> void:
	if furniture != null and not furniture.opened:
		for k in room.data.ix.size():
			if str(room.labels[k]) == "fold the bureau down into a desk":
				room.use(k)
	await room.get_tree().create_timer(1.8).timeout

## the two lace curtains gather to their ends of the rail (web/elenwes-room/room.js), and hang out again
func _curtains(back: bool) -> void:
	for pair in [["n87", -1.0], ["n89", 1.0]]:
		var m = room.nodes.get(pair[0])
		if m == null:
			continue
		var g: Node3D = m.get_parent()
		var t := room.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(g, "scale:x", 0.22 if back else 1.0, 0.9)
		t.tween_property(g, "position:x", 2.1 + float(pair[1]) * (0.86 if back else 0.38), 0.9)

func _swing(open: bool, secs: float) -> void:
	for h in HINGES:
		var n = room.nodes.get(h[0])
		if n == null:
			continue
		var to: float = h[1] * DOOR_OPEN if open else 0.0
		if secs <= 0.0:
			n.rotation.y = to
		else:
			room.create_tween().tween_property(n, "rotation:y", to, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _slide(secs: float) -> void:
	var n = room.nodes.get("n169")
	if n == null:
		return
	var home: float = 0.0 if panel_proxy == null else panel_proxy.position.z
	if secs <= 0.0:
		n.position.z = home + PANEL_SLIDE
	else:
		room.create_tween().tween_property(n, "position:z", home + PANEL_SLIDE, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _dump() -> void:
	await room.get_tree().process_frame
	for k in room.nodes:
		var n = room.nodes[k]
		if n is MeshInstance3D and n.mesh != null:
			var bb: AABB = n.global_transform * n.mesh.get_aabb()
			var m: Material = n.get_active_material(0)
			print("EL %s  pos(%.2f %.2f %.2f) size(%.2f %.2f %.2f)  %s" % [k, bb.position.x, bb.position.y, bb.position.z, bb.size.x, bb.size.y, bb.size.z, (m.resource_name if m != null else "")])
