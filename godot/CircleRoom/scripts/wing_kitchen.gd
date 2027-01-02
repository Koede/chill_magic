extends Node
## The Kitchen's own moving parts (web/kitchen/kitchen.js). Everything plays back from the export except the enchanted
## spoons: they wander the table on their own (recorded once, as sways), and when you tell them to rest they lie still
## where they are until you charm them again. A spoon is two centimetres wide and never still, so each carries a larger
## unseen shape to aim at.

const MOVERS := ["n43", "n76", "n218", "n219", "n305", "n362"]      # what swings, slides and lowers

var room: Node3D
var resting := {}      # node id -> its sway, kept aside while the spoons rest

var yard: Array[StandardMaterial3D] = []      # the yard and the wood through the window, a daytime picture

## the picture through the window goes with the castle's hour (at ten at night it was a green noon out there)
func _process(_dt: float) -> void:
	if yard.is_empty():
		return
	var h := float(CastleTime.at(room).hour)
	var day := smoothstep(5.0, 7.5, h) * (1.0 - smoothstep(16.5, 19.5, h))
	var low := maxf(1.0 - absf(h - 6.6) / 1.4, 1.0 - absf(h - 17.6) / 1.6)      # dawn and dusk, warm
	var c := Color(0.10, 0.13, 0.22).lerp(Color.WHITE, day).lerp(Color(1.0, 0.72, 0.52), clampf(low, 0.0, 1.0) * 0.55)
	for v in yard:
		v.albedo_color = Color(c.r, c.g, c.b, v.albedo_color.a)

func setup(r: Node3D) -> void:
	room = r
	for n in ["n348"]:
		var pane = room.nodes.get(n)
		if pane is MeshInstance3D and pane.mesh != null and pane.get_active_material(0) is StandardMaterial3D:
			yard.append(pane.get_active_material(0).duplicate())
			pane.material_override = yard[-1]
	hide_aim_boxes()
	for n in MOVERS:      # before the sight check gathers the room's solids (a few frames in), or their old places stay solid
		_unsolid(n)
	_servants_stair.call_deferred()
	var i := spoons_thing()
	if i < 0:
		return
	for n in room.data.named.get("spoons", []):
		if not room.nodes.has(n):
			continue
		var aim := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.12, 0.08, 0.32)
		aim.mesh = box
		aim.visible = false
		aim.set_meta("aim_hidden", true)
		aim.set_meta("sight_skip", true)
		room.nodes[n].add_child(aim)
		room.player.meshes[i].append(aim)

## The web game aims at plain invisible boxes: one across the arch to the dining hall and one on each bench seat. The
## export keeps them as white slabs, so they are hidden and kept only for aiming.
func hide_aim_boxes() -> void:
	for ix in room.data.ix:
		var label := str(ix.label)
		if label != "sit on the bench" and not label.contains("walk through to the dining hall"):
			continue
		var root := str(ix.get("root", ""))
		if not room.nodes.has(root):
			continue
		var n: Node = room.nodes[root]
		var stack: Array = [n]
		while not stack.is_empty():
			var c: Node = stack.pop_back()
			if c is MeshInstance3D:
				c.visible = false
				c.set_meta("aim_hidden", true)
			stack.append_array(c.get_children())

const Disc := preload("res://scripts/discover.gd")
const DRESSER := "pull the dresser out from the wall"
const FOUND := "dresser@kitchen"      # kept with the other hidden ways you have found (passages.gd)

## The stair behind the dresser is the castle's oldest secret (design bible: follow Pip, move the dresser). The castle's own
## door list made the thing "go up the servants' stair" from the first time you came in, with the dresser standing open, so
## there was nothing to find. Until you have found it the dresser is against its wall, and the first use pulls it out;
## after that, or once you have come down that stair from Elenwë's room, it stands open and the stair is offered.
func _servants_stair() -> void:
	for i in room.data.ix.size():
		var t: Dictionary = room.data.ix[i]
		if str(t.label) != DRESSER or not str(room.labels[i]).contains("servants") or not room.nodes.has("n362"):
			continue
		if _found() or Slot.has(self, "--castletest"):
			room.nodes["n362"].rotation.y = -1.15
			_remember()
			return
		var go: Dictionary = t.steps[0].duplicate()
		go.labels = {}
		var pull := go.duplicate()
		pull.label = DRESSER
		pull.dur = 1.8
		pull.labels = {str(i): go.label}
		pull.events = [{"t": 0.0, "type": "sfx", "name": "castle/beam_creak_1", "variants": 0, "db": -6.0, "rate": 1.0},
			{"t": 0.0, "type": "toast", "text": "The dresser swings out on a hidden hinge. Behind it: a narrow door and a stair, going up.\n[font_size=15][i]The servants’ stair, straight to Elenwë’s room. Pip knew all along.[/i][/font_size]"}]
		t.steps = [pull, go]
		t.loop = 1
		room.cursor[i] = 0
		room.labels[i] = DRESSER
		return

func _found() -> bool:
	var disc := room.get_node_or_null("Discoveries")
	if disc != null:
		disc._recall()
	var kept = Disc.memory.get("passages")
	return (kept is Dictionary and kept.has(FOUND)) or str(room.get_viewport().get_meta("castle_arrived", "")) == "kitchen/stair"

func _remember() -> void:
	var disc := room.get_node_or_null("Discoveries")
	if disc == null or Slot.has(self, "--castletest"):
		return
	if not Disc.memory.get("passages") is Dictionary:
		Disc.memory["passages"] = {}
	if not Disc.memory.passages.has(FOUND):
		Disc.memory.passages[FOUND] = true
		disc._remember()

func spoons_thing() -> int:
	for i in room.data.ix.size():
		if str(room.data.ix[i].label).contains("spoons"):
			return i
	return -1

## The things the web kitchen moved in its own code, which the export has no movement for: the hatch, the crane, the table
## leaves, the herb rack, the dresser over the servants' stair, and Pip.
func _move(node: String, prop: String, to, secs: float) -> void:
	var n = room.nodes.get(node)
	if n == null:
		return
	room.create_tween().tween_property(n, prop, to, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _unsolid(node: String) -> void:
	var n = room.nodes.get(node)
	if n != null:
		for m in n.find_children("*", "MeshInstance3D", true, false) + [n]:
			m.set_meta("sight_skip", true)

func _rack(y: float) -> void:
	var rack = room.nodes.get("n305")
	if rack == null:
		return
	_move("n305", "position:y", y, 1.6)
	for c in rack.get_children():      # the two ropes pay out from the pulley rail at 4.05
		if c is Node3D and absf(absf(c.position.x) - 1.7) < 0.01:
			var t := room.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			t.tween_property(c, "scale:y", 4.05 - y, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			t.tween_property(c, "position:y", (4.05 - y) / 2.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _purr() -> void:
	var cat = room.nodes.get("n356")
	if cat == null:
		return
	var t := room.create_tween()
	t.tween_property(cat, "scale", Vector3(1.08, 1.22, 1.08), 0.5).set_trans(Tween.TRANS_SINE)      # a long stretch
	for k in 14:      # and the purr, which you can see
		t.tween_property(cat, "scale:y", 1.05 if k % 2 == 0 else 0.97, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cat, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_SINE)

func used(i: int, step: Dictionary) -> void:
	match str(step.label):
		"slide the serving hatch up":
			_move("n43", "position:y", 2.45, 1.0)
		"slide the serving hatch shut":
			_move("n43", "position:y", 1.45, 1.0)
		"swing the big pot out of the fire":
			_move("n76", "rotation:y", -0.95, 1.6)
		"swing the pot back over the fire":
			_move("n76", "rotation:y", 0.0, 1.6)
		"pull out the table leaves for a feast":
			_move("n218", "position", Vector3(-2.35, 0.76, 0), 1.4)
			_move("n219", "position", Vector3(2.35, 0.76, 0), 1.4)
		"push the table leaves in":
			_move("n218", "position", Vector3(-1.45, 0.72, 0), 1.4)
			_move("n219", "position", Vector3(1.45, 0.72, 0), 1.4)
		"lower the herb rack on its pulley":
			_rack(1.9)
		"haul the herb rack back up":
			_rack(3.3)
		"pull the dresser out from the wall":
			_move("n362", "rotation:y", -1.15, 1.6)
			_remember()
		"stroke Pip":
			_purr()
	var label := str(room.data.ix[i].label)
	if not label.contains("spoons"):
		return
	var rest := str(step.label).begins_with("tell the spoons to rest")
	for n in room.data.named.get("spoons", []):
		if rest and room.sways.has(n):
			resting[n] = room.sways[n]
			room.sways.erase(n)
		elif not rest and resting.has(n):
			room.sways[n] = resting[n]
			resting.erase(n)

## the dresser is a secret again: pulled out by its first use, the stair offered after that (wing_check.gd)
func check(c) -> void:
	for i in room.data.ix.size():
		if str(room.data.ix[i].label) == DRESSER and room.data.ix[i].steps.size() == 2:
			var steps: Array = room.data.ix[i].steps
			c.ok("the dresser's first use pulls it out, and the next goes up the stair", steps[0].label == DRESSER and steps[0].labels.values()[0] == steps[1].label
				and steps[0].events.all(func(e): return e.type != "go") and steps[1].events.any(func(e): return e.type == "go"))
			if room.labels[i] == DRESSER:
				room.use(i)
				await c.wait(3.0)
			c.ok("the stair is offered once it is out", room.labels[i] == steps[1].label, room.labels[i])
			c.ok("and it stands out from the wall now that it has been used", absf(room.nodes["n362"].rotation.y + 1.15) < 0.05, room.nodes["n362"].rotation.y)
			return
	c.ok("the dresser has its two uses", false)
