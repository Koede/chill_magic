extends Node
## Checks and pictures of the Great Stair (scripts/great_stair.gd), run in the Entrance Hall:
##   godot --path . res://scenes/wings/entrance-hall.tscn -- --stairwalk
##       walk from the hall through the arch and up every flight to the Crown and back down to the Round Door, on foot (the
##       walker's own steps, 4 cm at a time), then every landing door's way in is on the floor, and a wren door brings you down
##   godot --path . --resolution 1920x1080 res://scenes/wings/entrance-hall.tscn -- --stairshots --out=<folder> [--hour=21]
##       a picture from each of the stair table's named views (castle.json rooms["entrance-hall"].stair.shots)

const Castle := preload("res://scripts/castle.gd")

var stair: Node3D
var fails := 0

func arg(name_: String) -> String:
	for a in Slot.args(self):
		if a.begins_with(name_):
			return a.trim_prefix(name_)
	return ""

func frames(k: int) -> void:
	for i in k:
		await get_tree().process_frame

func ok(what: String, good: bool, more := "") -> void:
	print(("PASS " if good else "FAIL ") + what + ("  " + more if more != "" else ""))
	if not good:
		fails += 1

func _ready() -> void:
	await get_tree().create_timer(2.5).timeout      # the walker has looked round its way in by now
	if Slot.has(self, "--stairwalk"):
		await walk()
		print("STAIRWALK DONE: %d failed" % fails)
	if Slot.has(self, "--stairshots"):
		await shots()
	Slot.finish(self, fails)

## move along a line on foot, as the walker does, and say whether you got there
func go_to(me: Camera3D, to: Vector2) -> bool:
	var guard := 0
	while me.pos.distance_to(to) > 0.02 and guard < 400:
		var was: Vector2 = me.pos
		me.walk_to(me.pos + (to - me.pos).limit_length(0.04))
		me._place(1.0)
		guard += 1
		if me.pos.distance_to(was) < 0.001:
			return false
	return me.pos.distance_to(to) <= 0.02

func walk() -> void:
	var me: Camera3D = stair.me
	var S: Dictionary = stair.S
	var C: Vector2 = stair.C
	var line: float = S.r_line
	# the hall's floor, before the arch
	me.level = 0
	me.pos = Vector2(2.4, float(S.arch.z))
	me.floor_y = 0.0
	me._place(1.0)
	ok("the hall's floor before the arch is open", me.cell(me.pos.x, me.pos.y, 0))
	# through the arch onto the stair foot
	var foot: Vector3 = stair.pt(90.0, line, 0.0)
	var through := go_to(me, Vector2(-0.5, float(S.arch.z))) and go_to(me, Vector2(foot.x, foot.z))
	ok("through the arch onto the stair, no loading card", through and absf(me.floor_y) < 0.05, "at %s, floor %.2f" % [me.pos, me.floor_y])
	# up: along the walking line, a degree at a time, to the Crown
	var L: Array = stair.L
	var u := 90.0 + (stair.L[1].u0 as float) - fposmod(stair.L[1].u0 as float, 360.0)      # the hall landing's middle, unwound
	u = (float(L[1].u0) + float(L[1].u1)) * 0.5
	var top: float = float(L[-1].u0) + 20.0
	var stuck := ""
	var seen := {}
	var last_y: float = me.floor_y
	var jump := 0.0
	while u < top:
		u += 1.0
		var p: Vector3 = stair.pt(u, line, 0.0)
		if not go_to(me, Vector2(p.x, p.z)):
			stuck = "stuck going up at bearing %.0f (u %.0f), floor %.2f" % [fposmod(u, 360.0), u, me.floor_y]
			break
		jump = maxf(jump, absf(me.floor_y - last_y))
		last_y = me.floor_y
		var b: int = stair.band_at(me.floor_y)
		seen[L[b].id] = true
	ok("walked up from the Entrance Hall to the Crown on foot", stuck == "" and absf(me.floor_y - float(S.top)) < 0.05, stuck if stuck != "" else "floor %.2f" % me.floor_y)
	ok("no step on the way up is more than a tread", jump < 0.3, "largest %.2f m" % jump)
	for l in L:
		if l.id != "round":
			ok("passed the %s" % l.name, seen.has(l.id))
	# out onto the Crown's balcony, past the wall
	var bal: Vector3 = stair.pt(fposmod(u, 360.0), float(S.crown_r) - 0.7, 0.0)
	ok("out onto the Crown's balcony", go_to(me, Vector2(bal.x, bal.z)) and absf(me.floor_y - float(S.top)) < 0.05)
	go_to(me, Vector2(stair.pt(u, line, 0.0).x, stair.pt(u, line, 0.0).z))
	# and all the way down to the Round Door
	var bottom: float = (float(L[0].u0) + float(L[0].u1)) * 0.5
	stuck = ""
	while u > bottom:
		u -= 1.0
		var p: Vector3 = stair.pt(u, line, 0.0)
		if not go_to(me, Vector2(p.x, p.z)):
			stuck = "stuck going down at bearing %.0f (u %.0f), floor %.2f" % [fposmod(u, 360.0), u, me.floor_y]
			break
	ok("walked down to the Round Door on the shaft's floor", stuck == "" and absf(me.floor_y - float(S.bottom)) < 0.05, stuck if stuck != "" else "floor %.2f" % me.floor_y)
	var well := Vector2(C.x + 0.5, C.y + 0.5)
	ok("the well's floor at the bottom is walkable", go_to(me, well))
	# every landing door: its way in stands on the stair's floor, and its thing is there to use
	var doors: Dictionary = Castle.room("entrance-hall").doors
	for k in doors:
		var d: Dictionary = doors[k]
		if not d.has("landing") or not d.has("arrive"):
			continue
		var a: Array = d.arrive
		me.floor_y = float(a[4])
		ok("%s: its way in is on the %s" % [k, d.landing], me.cell(float(a[0]), float(a[1]), 0) and absf(stair.pick(Vector2(a[0], a[1]), float(a[4])) - float(a[4])) < 0.01)
		var found := false
		for t in stair.room.data.ix:
			found = found or str(t.label) == d.thing or str(t.label) == d.get("label", "")
		ok("%s: you can use it (%s)" % [k, d.thing], found)
		var to: String = d.get("to", "").get_slice("/", 0)
		if to != "entrance-hall":
			var arrives: bool = Castle.door(d.to).has("arrive") or Castle.layout().run.doors.get(Castle.door(d.to).get("run", "-"), {}).has("arrive")
			ok("%s: leads to a room that is there (%s)" % [k, d.to], ResourceLoader.exists(Castle.room(to).get("scene", "")) and arrives)
	# the doors back: every room off a landing has a door that comes back to it
	for k in doors:
		var d: Dictionary = doors[k]
		if not d.has("landing") or d.get("to", "").begins_with("entrance-hall"):
			continue
		var back := false
		var r := Castle.room(d.to.get_slice("/", 0))
		for dk in r.get("doors", {}):
			back = back or r.doors[dk].get("to", "") == "entrance-hall/" + k
		if d.to.begins_with("circle/"):
			back = Castle.layout().run.doors.get(d.to.get_slice("/", 1).trim_prefix("run_"), {}).get("to", "") == "entrance-hall/" + k
		ok("%s: %s comes back to it" % [k, d.to.get_slice("/", 0)], back)
	# a wren door: down to the hall in the same scene
	var magic := -1
	for i in stair.room.data.ix.size():
		if str(stair.room.data.ix[i].label).begins_with("step through the magic door"):
			magic = i
	ok("there are magic doors down", magic >= 0)
	for i in [magic]:
		if i < 0:
			break
		me.floor_y = float(S.top)
		stair.used(i)
		await get_tree().create_timer(1.4).timeout
		ok("a wren door brings you down to the Entrance Hall's floor", absf(me.floor_y) < 0.05 and me.pos.x > 0.0, "at %s, floor %.2f" % [me.pos, me.floor_y])
		break
	ok("the far bell has a landing", L.any(func(l): return l.id == "bell"))

func shots() -> void:
	var out := arg("--out=") if arg("--out=") != "" else "res://shots/stair"
	DirAccess.make_dir_recursive_absolute(out)
	var only := arg("--only=")
	if arg("--hour=") != "":
		CastleTime.hour = int(arg("--hour="))
	var mood := arg("--mood=") if arg("--mood=") != "" else "time_day"
	for i in stair.room.data.moods.size():
		if stair.room.data.moods[i].id == mood:
			stair.room.set_mood(i, true)
	await get_tree().create_timer(1.5).timeout
	for s in stair.S.shots:
		if only != "" and not s.name in only.split(","):
			continue
		stair.place(s.name)
		await frames(12)
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s_%dx%d.png" % [out, s.name, img.get_width(), img.get_height()])
		print("STAIRSHOT ", s.name)
	# posed views on a landing: --stairat=name:landing,bearing,r,height,bearing,r,height;... (eye, then what it looks at;
	# heights above the landing's floor)
	for v in arg("--stairat=").split(";", false):
		var nm := v.get_slice(":", 0)
		var q := v.get_slice(":", 1).split(",")
		var l: Dictionary = {}
		for x in stair.L:
			if x.id == q[0]:
				l = x
		var y0: float = l.y
		stair.place_eye(stair.pt(float(q[1]), float(q[2]), y0 + float(q[3])), stair.pt(float(q[4]), float(q[5]), y0 + float(q[6])))
		await frames(12)
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s_%dx%d.png" % [out, nm, img.get_width(), img.get_height()])
		print("STAIRSHOT ", nm)
	print("STAIRSHOTS DONE")
