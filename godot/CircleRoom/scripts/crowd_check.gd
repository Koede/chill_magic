extends Node3D
const Crowd := preload("res://scripts/crowd.gd")
## Crowd villagers (crowd.gd). Headless, no window:
##   godot --headless --path . res://scenes/crowd_check.tscn
## Checks the roll (same seed, same person; a varied cast), the schedule, the spawn (shared models and materials, props, the cap),
## the routine (they walk to their sockets as the hour changes), and take_over/choose/release. Nothing is drawn or photographed.

var bad := 0

func ok(what: String, good: bool, about = "") -> void:
	print(("PASS " if good else "FAIL ") + what + "  " + str(about))
	if not good:
		bad += 1

func _tris(n: Node) -> int:
	var t := 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var idx = arr[Mesh.ARRAY_INDEX]
			t += (idx.size() if idx != null else 0) / 3
	return t

func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 8, 60)         # far from every socket: npc_idle stops a walker the camera stands in front of
	cam.current = true
	_go()

func _go() -> void:
	# the roll
	var a := Crowd.roll(7)
	var b := Crowd.roll(7)
	ok("same seed, same villager", a.hash() == b.hash())
	var names := {}
	var bases := {}
	var hmin := 9.0
	var hmax := 0.0
	var props := {}
	var tempers := {}
	for i in 80:
		var s := Crowd.roll(i)
		names[s.name] = true
		bases[s.base] = true
		hmin = minf(hmin, s.height)
		hmax = maxf(hmax, s.height)
		for pr in s.props:
			props[pr] = true
		tempers[s.temper] = true
		if s.lines.size() != 2:
			ok("two overheard lines", false, s.id)
	ok("a varied cast: names", names.size() >= 50, names.size())
	ok("a varied cast: bodies", bases.size() >= 10, bases.size())
	ok("a varied cast: heights", hmax - hmin > 0.3, "%.2f..%.2f" % [hmin, hmax])
	ok("a varied cast: props and tempers", props.size() >= 6 and tempers.size() == 6, "%d/%d" % [props.size(), tempers.size()])
	for base in Crowd.BASES:
		if not ResourceLoader.exists("res://model/folk/%s.glb" % base):
			ok("body exists", false, base)
	# art direction section 8: ranges, elders, dyed hair, hats, carried things, wildcards, quirks, neighbour rule
	var elders := 0
	var dyed := 0
	var hats := 0
	var carries := 0
	var wild := {}
	var quirks := 0
	var smin := 9.0
	var smax := 0.0
	var bmin := 9.0
	var bmax := 0.0
	for i in 400:
		var s := Crowd.roll(i)
		elders += 1 if s.elder else 0
		dyed += 1 if s.hair in Crowd.DYED else 0
		hats += 1 if s.hat != "" else 0
		carries += 1 if s.carry != "" else 0
		quirks += 1 if s.quirk != "" else 0
		if s.wildcard != "":
			wild[s.wildcard] = true
		smin = minf(smin, s.speed)
		smax = maxf(smax, s.speed)
		bmin = minf(bmin, s.build)
		bmax = maxf(bmax, s.build)
	ok("at least 1 in 4 is visibly older", elders >= 100 and elders <= 150, elders)
	ok("about 1 in 5 has dyed hair", dyed >= 40 and dyed <= 120, dyed)
	ok("about 1 in 5 wears a hat, 1 in 6 carries something", hats >= 50 and hats <= 110 and carries >= 40 and carries <= 100, "%d hats, %d carry" % [hats, carries])
	ok("quirks about 1 in 10", quirks >= 20 and quirks <= 60, quirks)
	ok("wildcards turn up in all four kinds", wild.size() == 4, wild.keys())
	ok("walk speed 0.6 to 1.1, build slim to broad", smin >= 0.6 and smax <= 1.1 and bmax - bmin > 0.25, "%.2f..%.2f build %.2f..%.2f" % [smin, smax, bmin, bmax])
	var clash := 0
	var prev: Array = []
	for i in 200:
		var s := Crowd.roll(5000 + i, prev.slice(maxi(0, prev.size() - 2)))
		for n in prev.slice(maxi(0, prev.size() - 2)):
			if Crowd._same(s, n).size() >= 3:
				clash += 1
		prev.append(s)
	ok("neighbours never share three of body, top, hair, hat, height class", clash == 0, clash)
	# the schedule
	var hole := false
	for i in 20:
		var s := Crowd.roll(i)
		for h in 24:
			if Crowd.act_at(s, h) == "":
				hole = true
		if Crowd.act_at(s, 3) != "home" or Crowd.act_at(s, 23) != "home":
			hole = true
		if Crowd.act_at(s, 9) == "home":
			hole = true
	ok("schedule: home at night, out in the morning, no hours missing", not hole)
	# the spawn
	var socks := {
		"browse": [{"pos": Vector3(6, 0, 0), "face": Vector3(6, 0, -3)}, {"pos": Vector3(8, 0, 0), "face": Vector3(8, 0, -3)}],
		"chat": [{"pos": Vector3(-6, 0, 2)}, {"pos": Vector3(-8, 0, 2)}],
		"carry": [{"pos": Vector3(0, 0, 8)}, {"pos": Vector3(4, 0, 8)}],
		"sit": [{"pos": Vector3(-3, 0, -6)}],
		"home": [{"pos": Vector3(0, 0, 0)}],
	}
	var crowd: Crowd = Crowd.new()
	add_child(crowd)
	crowd.setup(self, socks)
	crowd.hour = 9
	var vs := crowd.populate(24, 3)
	ok("24 villagers spawned", vs.size() == 24, vs.size())
	var rep := crowd.report()
	ok("bodies are shared: at most 13 loaded for 24 people", rep.bases <= 13, rep)
	var seen := {}
	var mats := {}
	var skel_ok := true
	var tris := 0
	var tint_ok := 0
	var prop_ok := true
	for v in vs:
		var sp: Dictionary = v.get_meta("resident")
		if v.find_children("*", "Skeleton3D", true, false).is_empty() or crowd.idle_of(v) == null:
			skel_ok = false
		tris = maxi(tris, _tris(v))
		for m in v.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			mi.mesh = mi.mesh
			seen[mi.mesh.resource_path + str(mi.mesh.get_instance_id())] = true
			for s in mi.mesh.get_surface_count():
				var mt := mi.get_surface_override_material(s)
				if mt != null:
					mats[mt.get_instance_id()] = true
					if str(mi.mesh.surface_get_material(s).resource_name).contains("HAIR") and mt is BaseMaterial3D and (mt as BaseMaterial3D).albedo_color.to_html() == Color.html(sp.hair).to_html():
						tint_ok += 1
		if sp.props.size() > 0 and v.find_children("Prop_*", "BoneAttachment3D", true, false).is_empty():
			prop_ok = false
	ok("each has a skeleton and breathing/looking", skel_ok)
	ok("hair takes its rolled colour", tint_ok >= 18, tint_ok)
	ok("props are attached", prop_ok)
	ok("meshes are shared per body, not copied per villager", seen.size() <= 13 * 8, seen.size())
	ok("materials are cached per (body, surface, colour); textures are the models' own", rep.materials < 24 * 10, rep.materials)
	ok("largest villager under 90k triangles", tris < 90000, tris)
	print("INFO  largest villager %d triangles, %d shared materials, %d live" % [tris, rep.materials, rep.live])
	var extra := crowd.spawn(Crowd.roll(999), Vector3.ZERO)
	for i in 30:
		extra = crowd.spawn(Crowd.roll(2000 + i), Vector3.ZERO)
	ok("the live cap holds", crowd.villagers.size() == Crowd.MAX_LIVE and extra == null, crowd.villagers.size())
	# the routine
	crowd.set_hour(3)
	var hidden := crowd.villagers.filter(func(v): return not v.visible).size()
	ok("at 3am everyone is home", hidden == crowd.villagers.size(), hidden)
	crowd.set_hour(9)
	var out := crowd.villagers.filter(func(v): return v.visible).size()
	ok("at 9am they are out", out == crowd.villagers.size(), out)
	var mover: Node3D = crowd.villagers[0]
	var from := mover.position
	var idle := crowd.idle_of(mover)
	ok("set_hour sends them walking", idle.walking or mover.position.distance_to(from) > 0.0)
	for i in 900:
		for v in crowd.villagers:
			crowd.idle_of(v)._process(0.1)
	var arrived := 0
	for v in crowd.villagers:
		var act: String = v.get_meta("resident").doing
		var list: Array = socks.get(act, [])
		var best := 99.0
		for s in list:
			best = minf(best, v.position.distance_to(s.pos))
		var pid: String = v.get_meta("resident").partner
		if act == "chat" and pid != "":
			var pv: Node3D = crowd._by_id(pid)
			if pv != null:
				best = minf(best, v.position.distance_to(pv.position))
		if best < 1.6:
			arrived += 1
	ok("90 s later most villagers stand at a place for what they do", arrived >= crowd.villagers.size() * 0.8, "%d/%d" % [arrived, crowd.villagers.size()])
	var moved := mover.position.distance_to(from)
	ok("someone actually walked", moved > 1.0, "%.1f m" % moved)
	# take over
	var vil: Node3D = crowd.villagers[1]
	var spec: Dictionary = vil.get_meta("resident")
	var tk := crowd.take_over(vil)
	ok("take_over gives a prompt and 3 options", tk.has("prompt") and tk.options.size() == 3, tk.get("name", ""))
	ok("they are paused for you", crowd.is_taken(vil))
	crowd.set_hour(13)
	ok("the hour does not move a paused villager", crowd.idle_of(vil).queue.is_empty())
	var reply := crowd.choose(vil, tk.options[1].id)
	ok("choose replies and remembers", reply != "" and spec.made.size() == 1 and not crowd.is_taken(vil), reply)
	ok("a bad option id does nothing", crowd.choose(vil, "nope") == "" and spec.made.size() == 1)
	ok("take_over refuses a non-villager", crowd.take_over(Node3D.new()).is_empty())
	ok("villager_at finds the one at a point", (crowd.villager_at(vil.global_position, 0.5) != null and crowd.villager_at(vil.global_position, 0.5).global_position.distance_to(vil.global_position) < 0.5) or not vil.visible)
	# art direction rules: no-spawn zone, dusk to the inn, rain to shelter
	var cone := Rect2(-9, 1, 4, 3)
	crowd.no_spawn = [cone]
	crowd.sockets["shelter"] = [{"pos": Vector3(2, 0, -9)}]
	crowd.sockets["inn"] = [{"pos": Vector3(-7, 0, 2)}, {"pos": Vector3(12, 0, 12)}]
	crowd.set_hour(20)
	var in_cone := 0
	for v in crowd.villagers:
		if v.visible and not v.get_meta("resident").get("doing", "") == "home":
			var idle2 := crowd.idle_of(v)
			if idle2.queue.size() > 0 and cone.has_point(Vector2(idle2.queue.back().x, idle2.queue.back().z)):
				in_cone += 1
	ok("nobody is sent into the no-spawn zone (dusk, inn sockets)", in_cone == 0, in_cone)
	crowd.set_rain(true)
	var sheltered := 0
	for v in crowd.villagers:
		var q: Array = crowd.idle_of(v).queue
		if v.visible and q.size() > 0 and q.back().distance_to(Vector3(2, 0, -9)) < 0.1:
			sheltered += 1
	ok("in rain the walkers head for shelter", sheltered >= 1, sheltered)
	print("crowd check: %s" % ("PASS" if bad == 0 else "%d FAIL" % bad))
	get_tree().quit(0 if bad == 0 else 1)
