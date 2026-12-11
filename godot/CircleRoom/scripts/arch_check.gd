extends Node
## The open arches, walked (milestone 2): godot --headless --path godot/CircleRoom res://scenes/wings/entrance-hall.tscn -- --archtest
## (grid_parallel.py "arch"). On foot from the Entrance Hall through its east arch into the East Hall and back, through its
## north arch into the Library and back, then (by an ordinary door, with its card) to the Cloister Walk and through its arch
## into the Fountain Court and back. Each time: no loading card at any moment, the new room is the one the arch leads to,
## you stand inside it where your step took you (within a metre of the point straight on across the arch), facing the
## same way, head tilted the same, and no room moves you after. The room beyond each arch stands wholly beyond its
## wall, is loaded without a wait, casts no shadow and is no wall to the eye. Last, E on an arch goes through it, no card.

const Castle := preload("res://scripts/castle.gd")
const ArchWay := preload("res://scripts/arch_way.gd")
const Glimpse := preload("res://scripts/glimpse.gd")
## [room, door, how far across the arch you walk (m, from its middle)]
const WALKS := [["entrance-hall", "cloister", 0.35], ["east-hall", "hall", -0.3], ["entrance-hall", "library", -0.4], ["library", "great", 0.25],
	["cloister-walk", "fountain", 0.4], ["fountain-court", "cloister", -0.35]]

class Catch extends Logger:
	var got: Array[String] = []
	var lock := Mutex.new()
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool, kind: int, _trace: Array) -> void:
		if kind != ERROR_TYPE_SCRIPT:
			return
		lock.lock()
		got.append("%s (%s:%d)" % [rationale if rationale != "" else code, file.get_file(), line])
		lock.unlock()

var catch := Catch.new()
var bad := 0
var good_count := 0
var carded := false          # the loading card came up while walking an arch
var at_ready := {}           # the next room as its _ready ended: was "arch_arrive" still there, and were you already in place

func ok(what: String, good: bool, about = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(about))
	Slot.result(self, what, good)
	if good:
		good_count += 1
	else:
		bad += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Slot.send(self, e)

func here() -> Node:
	return get_tree().current_scene

## room `id` is up and ready, not the one it was (`was`), and nothing is still loading
func up(id: String, was: int, seconds := 60.0) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)     # rooms load in real time, however fast the check runs
	while Time.get_ticks_msec() < until:
		carded = carded or Loading.showing
		var r := here()
		if r != null and r.get_instance_id() != was and r.get("id") == id and r.is_node_ready() and r.get("player") != null and not Loading.showing and not Loading.slipping:
			return true
		await frames(1)
	return false

## go to room `id` the ordinary way (through the card), if not there already
func be_in(id: String) -> bool:
	if here() != null and here().get("id") == id:
		return true
	var was := here().get_instance_id()
	Slot.change_scene(here(), Castle.room(id).scene)
	var there := await up(id, was)
	await frames(12)
	return there

func arches_of(r: Node) -> Node:
	return r.get_node_or_null("ArchWay")

## the room beyond each arch of this room: there without a wait, beyond the wall, no shadows, nothing the eye stops at
func glimpses(r: Node) -> void:
	var way := arches_of(r)
	for a in way.arches:
		var g: Node3D = a.glimpse
		var until := Time.get_ticks_msec() + 30000
		while not g.ready_() and Time.get_ticks_msec() < until:
			await frames(1)
		var other := Castle.door(a.to)
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://model/wings/%s.json" % a.to.get_slice("/", 0)))
		var gr: Dictionary = data.grid
		var deepest := -1e9      # the furthest any of its floor comes into this room, past our door's plane
		var f: Transform3D = a.frame
		for c in [Vector3(gr.x0, 0, gr.z0), Vector3(gr.x0 + gr.nx * gr.cell, 0, gr.z0), Vector3(gr.x0, 0, gr.z0 + gr.nz * gr.cell), Vector3(gr.x0 + gr.nx * gr.cell, 0, gr.z0 + gr.nz * gr.cell)]:
			deepest = maxf(deepest, (f.affine_inverse() * (g.transform * c)).z)
		var shadows := 0
		if g.ready_():
			for m in g.find_children("*", "GeometryInstance3D", true, false):
				if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					shadows += 1
		var lamps := g.find_children("*", "OmniLight3D", false, false)
		ok("%s/%s: %s is seen beyond the arch (loaded on a thread when there is a screen)" % [r.id, a.name, a.to.get_slice("/", 0)], g.ready_() and g.model != null and other.has("build"),
			["put away in its doorway:", g.cleared, "glimpse_hide:", g.hidden, "left out where the room's own space is seen:", g.clipped])
		var want: Array = other.get("glimpse_hide", [])
		ok("%s/%s: what castle.json says to leave out of it is left out" % [r.id, a.name], g.ready_() and want.all(func(n): return n in g.hidden), [want, g.hidden])
		var off_layer := 0
		if g.ready_():
			for m in g.find_children("*", "VisualInstance3D", true, false):
				if not m is Light3D and m.layers != Glimpse.LAYER and not (str(m.name) == "gap floor" and m.layers & Glimpse.LAYER):
					off_layer += 1
		var leaks := r.find_children("*", "Light3D", true, false).filter(func(l): return (not l is DirectionalLight3D or not g.open_sky) and not g.is_ancestor_of(l) and l.light_cull_mask & Glimpse.LAYER != 0 and l.light_cull_mask != Glimpse.LAYER)
		ok("%s/%s: it is drawn on its own layer, its lamps light only that, and this room's lamps leave it alone" % [r.id, a.name],
			off_layer == 0 and lamps.all(func(l): return l.light_cull_mask == Glimpse.LAYER) and leaks.is_empty(), [off_layer, leaks.map(func(l): return str(l.get_parent().name) + "/" + str(l.name)).slice(0, 4)])
		ok("%s/%s: it stands wholly beyond the arch's wall" % [r.id, a.name], deepest < -0.3, snappedf(deepest, 0.01))
		ok("%s/%s: it throws no shadow, is no wall to the eye, has at most 3 lights of its own and none throwing shadows" % [r.id, a.name],
			shadows == 0 and g.has_meta("sight_skip") and lamps.size() <= 3 and lamps.all(func(l): return not l.shadow_enabled), [shadows, lamps.size()])

## walk through arch `door` of room `id`, `across` metres off its middle
func through(id: String, door: String, across: float) -> void:
	var r := here()
	var d := Castle.door("%s/%s" % [id, door])
	var to: String = d.to.get_slice("/", 0)
	var me = r.player
	var f := ArchWay.frame(d)
	me.level = int(d.arrive[3])
	var run := 2.4      # a run-up straight at the arch, on open floor all the way (a court may have a bench in it further back)
	for k in [2.4, 2.0, 1.6, 1.3, 1.0]:
		run = k
		var clear := true
		for j in int(k / 0.08):
			var q := f * Vector3(across, 0, k - j * 0.08)
			if k - j * 0.08 > 0.7 and not me.cell(q.x, q.z, me.level):
				clear = false
		if clear:
			break
	var start := f * Vector3(across, 0, run)
	me.pos = Vector2(start.x, start.z)
	me._step_clear()
	me._stand_height()
	me.pitch = -0.12
	var goal := f * Vector3(across, 0, -1.0)
	await frames(2)
	var was := r.get_instance_id()
	var t := 0.0
	carded = false
	get_viewport().remove_meta("arch_crossed")
	at_ready = {}
	var watch := func(n: Node) -> void:
		if n.get("id") == to and n.get_parent() == get_tree().root:
			n.ready.connect(func(): at_ready = {"meta": get_viewport().has_meta("arch_arrive"), "pos": n.player.pos if n.get("player") != null else Vector2.INF}, CONNECT_ONE_SHOT)
	get_tree().node_added.connect(watch)
	key(KEY_W, true)
	while t < 20.0 and is_instance_valid(me) and here() == r and not Loading.slipping:
		var g: Vector2 = Vector2(goal.x, goal.z) - me.pos
		me.yaw = atan2(-g.x, -g.y)
		await frames(1)
		t += get_process_delta_time()
		carded = carded or Loading.showing
	key(KEY_W, false)
	var left := Loading.slipping or here() != r
	var there := await up(to, was)
	get_tree().node_added.disconnect(watch)
	ok("%s/%s: walking into the arch takes you through it" % [id, door], left and there, [left, here().get("id") if here() != null else null, snappedf(t, 0.1)])
	if not there:
		if is_instance_valid(me) and here() == r:
			print("  stuck at %s, %.2f m from the arch's plane" % [me.pos, (f.affine_inverse() * Vector3(me.pos.x, 0, me.pos.y)).z])
		return
	await frames(14)      # past when a room's way in may move you somewhere roomier (wing_walk._sight_gather)
	ok("%s/%s: no loading card at any moment" % [id, door], not carded)
	var now := here()
	ok("%s/%s: you are in %s" % [id, door, to], now.id == to, now.id)
	var c: Dictionary = get_viewport().get_meta("arch_crossed", {})
	if c.is_empty():
		ok("%s/%s: the crossing was recorded" % [id, door], false)
		return
	var me2 = now.player
	var other := Castle.door(d.to)
	var fb := ArchWay.frame(other)
	var across_at: Transform3D = ArchWay.beyond(d, other)
	var on := across_at.affine_inverse() * Vector3(c.at.x, 0, c.at.y)       # where you were, in the new room's metres
	var line := (fb.affine_inverse() * on)       # its door's frame: x across, z in (below 0 is still behind its wall)
	var expect := fb * Vector3(line.x, 0, ArchWay.IN)
	var off: float = me2.pos.distance_to(Vector2(expect.x, expect.z))
	ok("%s/%s: you stand inside %s, within a metre of straight on across the arch" % [id, door, to], off < 1.0 and me2.cell(me2.pos.x, me2.pos.y, me2.level) and (fb.affine_inverse() * Vector3(me2.pos.x, 0, me2.pos.y)).z > 0.2,
		[me2.pos, Vector2(expect.x, expect.z), snappedf(off, 0.01)])
	var turn := across_at.basis.get_euler().y
	var yaw_off: float = absf(wrapf(me2.yaw - (c.yaw - turn), -PI, PI))
	ok("%s/%s: facing the same way (yaw within 0.05 rad), head tilted the same" % [id, door], yaw_off < 0.05 and absf(me2.pitch - c.pitch) < 0.01, [snappedf(yaw_off, 0.001), me2.pitch, c.pitch])
	ok("%s/%s: nothing moved you after" % [id, door], me2.roomy_moved == 0.0 and me2.has_meta("arch_arrived"), me2.roomy_moved)
	ok("%s/%s: as the room's _ready ended you were already in place and \"arch_arrive\" was still there to read" % [id, door],
		at_ready.get("meta", false) and at_ready.get("pos", Vector2.INF).distance_to(me2.pos) < 0.5, [at_ready, me2.pos])
	ok("%s/%s: no arrival is left waiting" % [id, door], not get_viewport().has_meta("arch_arrive") and not get_viewport().has_meta("castle_arrive"))

## E on the arch also goes through it, with no card, to its arrival spot
func use(id: String, door: String) -> void:
	var r := here()
	var d := Castle.door("%s/%s" % [id, door])
	var to: String = d.to.get_slice("/", 0)
	var me = r.player
	var i := -1
	for e in Castle.doors(r):
		if is_same(e[1], d):
			i = e[0]
	var box: Array = r.data.ix[i].get("box", []) if i >= 0 else []
	var f := ArchWay.frame(d)
	var spot := f * Vector3(0, 0, 2.2)
	me.level = int(d.arrive[3])
	me.pos = Vector2(spot.x, spot.z)
	me._step_clear()
	me._stand_height()
	if not box.is_empty():
		var aim: Vector3 = box[0] - Vector3(me.pos.x, r.data.eye + me.floor_y, me.pos.y)
		me.yaw = atan2(-aim.x, -aim.z)
		me.pitch = atan2(aim.y, Vector2(aim.x, aim.z).length())
	me._place()
	await frames(6)
	ok("%s/%s: the arch is offered with E" % [id, door], i >= 0 and me.target == i, [i, me.target])
	if i < 0 or me.target != i:
		return
	var was := r.get_instance_id()
	carded = false
	key(KEY_E, true)
	await frames(2)
	key(KEY_E, false)
	var there := await up(to, was)
	await frames(14)
	ok("%s/%s: E takes you through, no card" % [id, door], there and not carded, [there, carded])
	if there:
		var a: Array = Castle.door(d.to).arrive
		var me2 = here().player
		ok("%s/%s: on its arrival spot" % [id, door], me2.pos.distance_to(Vector2(a[0], a[1])) < 0.6 + me2.roomy_moved and me2.cell(me2.pos.x, me2.pos.y, me2.level), [me2.pos, a])

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # an arch pauses the rooms for a moment; the check walks on
	OS.add_logger(catch)
	await wait(1.0)
	var seen := {}
	for w in WALKS:
		if not await be_in(w[0]):
			ok("%s opens" % w[0], false)
			continue
		if not seen.has(w[0]):
			seen[w[0]] = true
			await glimpses(here())
		await through(w[0], w[1], w[2])
	if await be_in("cloister-walk"):
		await use("cloister-walk", "fountain")
	OS.remove_logger(catch)
	ok("no script errors on the way", catch.got.is_empty(), catch.got.slice(0, 5))
	print("ARCH CHECK DONE: %d passed, %d failed" % [good_count, bad])
	Slot.finish(self, bad)
