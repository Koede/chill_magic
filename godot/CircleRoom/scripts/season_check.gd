extends Node
## -- --seasontest in a room of data/season_dress.json (tools/run_godot_checks.sh season:<room>): the four seasons come and go
## there as the year turns, each with its own things; the floor the tree takes is given back; with it standing you can still
## walk to everything you could; and the pieces are few draws however many leaves they have.

const Weather := preload("res://scripts/weather.gd")
var failures := 0

func ok(what: String, good: bool, got: Variant = null) -> void:
	print(("PASS " if good else "FAIL ") + what + ("" if good or got == null else "  " + str(got)))
	if not good:
		failures += 1
	Slot.result(self, what, good)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func reached(me) -> Array:      # the things you can stand near, walking from where you came in
	var g: Dictionary = me.room.data.grid
	var seen := {}
	var from := Vector2i(roundi((me.pos.x - g.x0) / g.cell), roundi((me.pos.y - g.z0) / g.cell))
	var todo := [from]
	seen[from] = true
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if not seen.has(n) and me.cell(g.x0 + n.x * g.cell, g.z0 + n.y * g.cell, 0):
				seen[n] = true
				todo.append(n)
	var out := []
	for i in me.room.data.ix.size():
		var p: Vector3 = me.thing_pos(i)
		for c in seen:
			if Vector2(g.x0 + c.x * g.cell - p.x, g.z0 + c.y * g.cell - p.z).length() < 1.3:
				out.append(i)
				break
	return out

## the tree comes up where you stand and puts you beside it; every door of the room that changes the floor keeps out of it
func _the_tree(room, dress: Node, plan: Dictionary) -> void:
	var me = room.player
	var stood: Vector2 = me.pos
	for s in plan:
		for e in plan[s]:
			if e[0] != "tree":
				continue
			var foot := Vector2(e[1][0], e[1][2])
			me.pos = foot + Vector2(0.4, 0.2)
			Weather.set_season(room, s)
			await wait(1.4)
			ok("%s: the tree does not come up round you" % s, me.cell(me.pos.x, me.pos.y, 0) and me.pos.distance_to(foot) > 0.7, me.pos.distance_to(foot))
			var g: Dictionary = room.data.grid
			var at := roundi((foot.y - g.z0) / g.cell) * int(g.nx) + roundi((foot.x - g.x0) / g.cell)
			var floors := [g.levels[0].cells]
			for t in room.data.ix:
				for st in t.steps:
					if st.has("grid"):
						floors.append(st.grid[0])
			ok("%s: no door opens the floor under the tree" % s, floors.all(func(c): return c[at] == "0"), floors.size())
	Weather.set_season(room, "summer")
	await wait(1.3)
	me.pos = stood

func _ready() -> void:
	var room = get_parent()
	await wait(1.0)
	var dress: Node = room.get_node_or_null("SeasonDress")
	ok("the castle has something to put out here", dress != null)
	if dress == null:
		Slot.finish(self, failures)
		return
	Weather.set_season(room, "summer")
	await wait(1.3)
	var bare: String = room.data.grid.levels[0].cells
	var before := reached(room.player)
	var plan: Dictionary = dress.plans()[room.id]
	for s in ["autumn", "winter", "spring", "summer"]:
		Weather.set_season(room, s)
		await wait(1.3)
		var has: bool = plan.has(s)
		var root: Node = dress.root
		var n := root.get_child_count() if root != null else 0
		ok("%s: %s" % [s, "its things are out" if has else "nothing is out"], (n > 0) == has and room.find_children("Season", "Node3D", false, false).size() <= 1, n)
		if has:
			var still := root.find_children("*", "GeometryInstance3D", true, false)
			ok("%s: few draws for them" % s, still.size() <= 24, still.size())
			var now := reached(room.player)
			ok("%s: everything can still be walked to" % s, before.all(func(i): return i in now), before.filter(func(i): return not i in now).map(func(i): return room.data.ix[i].label))
	if plan.values().any(func(l): return l.any(func(e): return e[0] == "tree")):
		await _the_tree(room, dress, plan)
	ok("the floor is as it was", room.data.grid.levels[0].cells == bare)
	Slot.finish(self, failures)
