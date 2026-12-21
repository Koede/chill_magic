extends Node
## Corvain's interactables and overheard talk, headless, no window and no alley needed (stand-in sockets):
##   godot --headless --path . res://scenes/corvain_check.tscn
## Regenerate the data first when you edit scripts/godot/make_corvain.py.
const Life := preload("res://scripts/corvain_life.gd")
const Marks := preload("res://scripts/corvain_marks.gd")
const Play := preload("res://scripts/corvain_play.gd")
const Journal := preload("res://scripts/journal.gd")

var bad := 0
var said: Array = []
var hands_list := {}
var hour := 12
var wet := false

func ok(what: String, good: bool, about = "") -> void:
	print(("PASS " if good else "FAIL ") + what + ("" if good else "  " + str(about)))
	if not good:
		bad += 1

# the room's hands, as room_things.gd keeps them
func add(id: String, pos: Callable, reach: float, label: Callable, act: Callable, _extra := {}) -> void:
	hands_list[id] = {"pos": pos, "reach": reach, "label": label, "act": act}

func _ready() -> void:
	_go()

func _go() -> void:
	await get_tree().process_frame
	Journal.file = "user://corvain_check_journal.json"
	Journal.reset()
	Life.file = "user://corvain_check.json"
	Life.reset()
	var d := Life.data()
	ok("the data loads", not d.is_empty())
	# --- the data is sound
	var sockets: Dictionary = d.sockets
	ok("about 15 interactables", Life.things().size() >= 15, Life.things().size())
	ok("six overheard exchanges", Life.talks().size() == 6, Life.talks().size())
	var ids := {}
	for t in Life.things():
		ok("%s: unique id, socket exists, prompt set" % t.id, not ids.has(t.id) and sockets.has(t.socket) and str(t.prompt) != "", t.socket)
		ids[t.id] = true
		if t.kind == "choice":
			ok("%s: 2 or 3 options, each with a line and a mark" % t.id, t.options.size() in [2, 3] and t.options.all(func(o): return o.has("line") and o.has("mark") and o.has("label")), t.options.size())
			ok("%s: the mark shapes are known" % t.id, t.options.all(func(o): return str(o.mark.shape) in ["rail", "curl", "scales", "sign", "windowbox", "lantern", "awning", "charm", "note", "smoke"]))
		else:
			ok("%s: has 3 lines to rotate through" % t.id, t.get("lines", []).size() >= 3)
	var kinds := {}
	for t in Life.things():
		kinds[t.kind] = true
	ok("both choices and plays exist", kinds.size() == 2)
	for t in Life.talks():
		var who: Array = t.who.map(func(w): return w[0])
		ok("%s: socket, two speakers, 4+ lines spoken by them" % t.id, sockets.has(t.socket) and who.size() == 2 and t.lines.size() >= 4 and t.lines.all(func(l): return l[0] in who), t.id)
		var so: Array = t.step_in.options
		ok("%s: 3 ways to step in, one decides for a speaker" % t.id, so.size() == 3 and so.any(func(o): return o.has("decides_for") and o.decides_for in who) and so.all(func(o): return o.answer.size() >= 2 and o.answer.all(func(l): return l[0] in who)))
	# --- logic: hours and weather
	var lamp := Life.thing("alley_lamp")
	ok("the lantern choice is for evening and night", not Life.available(lamp, {"hour": 12, "wet": false}) and Life.available(lamp, {"hour": 20, "wet": false}) and Life.available(lamp, {"hour": 3, "wet": false}))
	var puddle := Life.thing("puddle")
	ok("the puddle is only there in rain", not Life.available(puddle, {"hour": 12, "wet": false}) and Life.available(puddle, {"hour": 12, "wet": true}))
	ok("a blank prompt means nothing to do", Life.prompt(self, "puddle", {"hour": 12, "wet": false}) == "" and Life.prompt(self, "rail_curl", {"hour": 12, "wet": false}) != "")
	# --- choosing keeps a mark and can be changed
	ok("before a choice there is no mark", Life.mark_of(self, "rail_curl").is_empty())
	var r := Life.choose(self, "rail_curl", 2)
	ok("choosing says a line and is new", r.line != "" and r.new)
	ok("the mark is kept", Life.mark_of(self, "rail_curl").text == "double")
	r = Life.choose(self, "rail_curl", 0)
	ok("you may change your mind", not r.new and Life.mark_of(self, "rail_curl").shape == "rail")
	ok("a bad option does nothing", Life.choose(self, "rail_curl", 9).is_empty())
	ok("a choice with a journal line writes it once", Life.choose(self, "wand_sign", 0).line != "" and Journal.has(self, "corvain:wand_sign"))
	Life.choose(self, "wand_sign", 0)
	ok("the journal entry is not doubled", Journal.entries.filter(func(e): return e.id == "corvain:wand_sign").size() == 1)
	ok("a plain choice writes no journal line", not Journal.has(self, "corvain:alley_lamp") and Life.choose(self, "alley_lamp", 0).line != "" and not Journal.has(self, "corvain:alley_lamp"))
	# --- plays rotate
	var l1: String = Life.play(self, "juggling_kid", {"hour": 12, "wet": false}).line
	var l2: String = Life.play(self, "juggling_kid", {"hour": 12, "wet": false}).line
	ok("a play thing says something different each time", l1 != l2)
	var dusk: String = Life.play(self, "pavilion_bench", {"hour": 19, "wet": false}).line
	ok("the pavilion bench has a dusk view", dusk == Life.thing("pavilion_bench").dusk_line)
	ok("...but not in the rain", Life.play(self, "pavilion_bench", {"hour": 19, "wet": true}).line != dusk)
	# --- overheard logic
	var g := Life.talk("gate_gull")
	ok("the bread talk is for the day, not night", Life.talk_ok(self, g, {"hour": 9, "wet": false}) and not Life.talk_ok(self, g, {"hour": 2, "wet": false}))
	ok("far away you hear nothing, in earshot two lines, close all", Life.lines_heard(g, 20.0) == 0 and Life.lines_heard(g, 8.0) == 2 and Life.lines_heard(g, 3.0) == g.lines.size())
	var near := {"talk_gate": 5.0, "talk_pier": 40.0}
	var c := Life.candidates(self, {"hour": 12, "wet": false}, near)
	ok("only the talk by you is offered", c.size() == 1 and c[0].id == "gate_gull", c.map(func(t): return t.id))
	Life.heard_out(self, "gate_gull")
	Life.heard["stairs_tiles"] = 0
	var both := Life.candidates(self, {"hour": 12, "wet": false}, {"talk_gate": 5.0, "talk_stairs": 5.0})
	ok("the one you have heard less comes first", both[0].id == "stairs_tiles", both.map(func(t): return t.id))
	var s := Life.step_in(self, "gate_gull", 2)
	ok("stepping in answers and counts", s.say != "" and s.answer.size() >= 2 and s.decides_for == "orla")
	ok("a talk you stepped into is over", Life.stepped.has("gate_gull") and not Life.talk_ok(self, g, {"hour": 9, "wet": false}) and Life.step_in(self, "gate_gull", 0).is_empty())
	ok("a decision you made reaches the journal", Journal.has(self, "corvain:gate_gull"))
	# --- saving and loading
	var f := FileAccess.open(Life.file, FileAccess.WRITE)
	f.store_string(JSON.stringify({"marks": Life.marks, "played": Life.played, "heard": Life.heard, "stepped": Life.stepped}))
	f.close()
	var marks_before: Dictionary = Life.marks.duplicate()
	Life.marks = {}
	Life.loaded = false
	Life._load(null)       # a null node: not a self-check run, so it reads the file
	ok("what you chose is read back after a restart", Life.marks.size() == marks_before.size() and int(Life.marks.rail_curl) == 0 and Life.stepped.has("gate_gull"), Life.marks)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Life.file))
	Life.reset()
	# --- in the world: stand-in sockets, hands, menu, marks
	var own_ok := _own_socket()
	var world := Node3D.new()
	add_child(world)
	var p := Play.new()
	add_child(p)
	p.setup(world, self, func(who, text): said.append("%s|%s" % [who, text]), func(): return {"hour": hour, "wet": wet}, func(): return p.test_at if p.test_at != Vector3.INF else Vector3(0, 1000, 0))
	ok("every socket gets a stand-in", p.sockets.size() == sockets.size() and p.sockets.values().all(func(n): return n.is_inside_tree()), p.sockets.size())
	var every_figure: bool = Life.talks().all(func(t): return t.who.all(func(w): return p.figures.has("%s:%s" % [t.id, w[0]])))
	ok("every talker has a stand-in figure", every_figure)
	ok("an alley that places its own socket is used", own_ok)
	ok("every thing and talk is on the hands", Life.things().all(func(t): return hands_list.has("cv_" + t.id)) and Life.talks().all(func(t): return hands_list.has("cv_join_" + t.id)))
	hour = 12
	var lbl: String = hands_list["cv_rail_curl"].label.call()
	ok("the railing offers its prompt by day", lbl == "Look at the railing", lbl)
	ok("the lantern offers nothing by day, the puddle nothing in the dry", hands_list["cv_alley_lamp"].label.call() == "" and hands_list["cv_puddle"].label.call() == "")
	wet = true
	hour = 20
	ok("at night in rain, the lantern and the puddle both offer", hands_list["cv_alley_lamp"].label.call() != "" and hands_list["cv_puddle"].label.call() != "")
	wet = false
	hour = 12
	# a choice: E opens the menu, 2 picks, the mark is built, Esc skips
	hands_list["cv_rail_curl"].act.call()
	ok("E on the railing opens a menu with its question", p.menu.get("id") == "rail_curl" and p.menu.n == 3)
	ok("while a menu is open, nothing else prompts", hands_list["cv_rail_curl"].label.call() == "")
	p.pick(1)
	ok("the menu closes and the line is said", p.menu.is_empty() and said.back().contains("fern"), said.back())
	var node: Node = p.sockets["rail_wand"].get_node_or_null("Mark_rail_curl")
	ok("the chosen curl is built on the socket", node != null and node.get_child_count() == 1, node)
	hands_list["cv_rail_curl"].act.call()
	p.pick(2)
	ok("changing it rebuilds the mark (a double curl, one node)", p.sockets["rail_wand"].get_children().filter(func(n): return n.name == "Mark_rail_curl").size() == 1 and p.sockets["rail_wand"].get_node("Mark_rail_curl").get_child_count() == 2)
	hands_list["cv_wand_sign"].act.call()
	p.pick(0)
	var sign: Node = p.sockets["sign_wand"].get_node_or_null("Mark_wand_sign")
	ok("the sign carries your words", sign != null and sign.get_children().any(func(n): return n is Label3D and n.text == "Please do not wave anything"))
	hands_list["cv_landing_lamp"].act.call()
	p.pick(2)
	ok("choosing 'nothing' leaves no mark", p.sockets["lamp_landing"].get_node_or_null("Mark_landing_lamp") == null)
	hands_list["cv_wand_sign"].act.call()
	p._close()
	ok("Esc skips and nothing changes", Life.mark_of(self, "wand_sign").text == "Please do not wave anything")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_2
	key.pressed = true
	hands_list["cv_wand_sign"].act.call()
	p._input(key)
	ok("the 2 key picks the second sign", p.menu.is_empty() and Life.mark_of(self, "wand_sign").text == "Wands, mostly")
	var said_n := said.size()
	hands_list["cv_cauldron_window"].act.call()
	ok("a window just reacts", said.size() == said_n + 1 and p.menu.is_empty())
	# the notice board reads a rumour, then asks
	hands_list["cv_notice_pin"].act.call()
	ok("the noticeboard reads you a note first", said.back().begins_with("Noticeboard|"))
	p._close()
	# a fresh run reads the marks back onto a new alley
	var world2 := Node3D.new()
	add_child(world2)
	var p2 := Play.new()
	add_child(p2)
	p2.setup(world2, Sink.new(), func(_a, _b): pass, func(): return {"hour": 12, "wet": false}, func(): return Vector3(0, 1000, 0))
	ok("a new visit shows the choices you made", p2.sockets["sign_wand"].get_node_or_null("Mark_wand_sign") != null and p2.sockets["rail_wand"].get_node("Mark_rail_curl").get_child_count() == 2)
	world2.queue_free()
	p2.queue_free()
	# --- the talk in the world
	said.clear()
	var at: Vector3 = p.sockets["talk_gate"].global_position
	p.test_at = at + Vector3(6, 0, 0)
	p.quiet = 0.0
	p._poll = 1.0
	p._process(0.1)
	ok("walking within earshot starts the talk by you", not p.playing.is_empty() and p.playing.talk.id == "gate_gull", p.playing)
	for k in 12:
		p._process(2.0)
	ok("from earshot you heard two lines only", p.playing.is_empty() and said.size() == 2, said)
	ok("it counts as heard", int(Life.heard.get("gate_gull", 0)) == 1)
	var a: Node3D = p.figures["gate_gull:orla"]
	var b: Node3D = p.figures["gate_gull:dunn"]
	await get_tree().create_timer(0.8).timeout
	var toward: Vector3 = (b.global_position - a.global_position).normalized()
	ok("the two turned to each other", (-a.global_basis.z).dot(toward) > 0.9, (-a.global_basis.z))
	# lingering close hears all
	said.clear()
	Life.heard.clear()
	p.ended.clear()
	p.quiet = 0.0
	p.test_at = at + Vector3(2.5, 0, 0)
	p._poll = 1.0
	p._process(0.1)
	for k in 12:
		p._process(2.0)
	ok("standing close, you hear it all", said.size() == 4, said.size())
	# step in: only by them, in the window
	ok("you can step in just after, close by", hands_list["cv_join_gate_gull"].label.call() == "Step into the talk")
	p.test_at = at + Vector3(12, 0, 0)
	ok("not from afar", hands_list["cv_join_gate_gull"].label.call() == "")
	p.test_at = at + Vector3(2.5, 0, 0)
	p.ended["gate_gull"] = 99.0
	ok("not long after it ended", hands_list["cv_join_gate_gull"].label.call() == "")
	p.ended["gate_gull"] = 3.0
	said.clear()
	hands_list["cv_join_gate_gull"].act.call()
	ok("E opens the menu with Orla's question", p.menu.get("kind") == "talk" and p.menu.n == 3)
	p.pick(2)
	ok("you decide for Orla: what you said, then they answer in turn", said.size() == 1 and said[0].begins_with("You|") and p.queue.size() == 2, said)
	for k in 4:
		p._process(3.0)
	ok("they answer by name", said.size() == 3 and said[1].begins_with("Orla|") and said[2].begins_with("Dunstan|"), said)
	ok("the talk is finished for good, and the decision is kept", Life.stepped.get("gate_gull") == 2 and hands_list["cv_join_gate_gull"].label.call() == "")
	# a talk is never started over a menu, or while you are away
	p.ended.clear()
	p.test_at = p.sockets["talk_inn"].global_position + Vector3(2, 0, 0)
	p.quiet = 0.0
	hour = 12
	hands_list["cv_rail_curl"].act.call()
	p._poll = 1.0
	p._process(0.1)
	ok("no talk starts over an open menu", p.playing.is_empty())
	p._close()
	hour = 4
	p._poll = 1.0
	p._process(0.1)
	ok("a talk meant for the day stays quiet at four in the morning", p.playing.is_empty())
	# the journal page can be built with this room in it
	var pages := Journal.pages(self)
	ok("the journal builds with Corvain in it", pages.size() > 0 and str(pages).contains("Corvain"))
	print("%d failed" % bad if bad > 0 else "ALL PASS")
	get_tree().quit(1 if bad > 0 else 0)

class Sink:
	func add(_id, _pos, _reach, _label, _act, _extra := {}) -> void:
		pass

func _own_socket() -> bool:
	var w := Node3D.new()
	add_child(w)
	var mine := Node3D.new()
	mine.name = "socket_rail_wand"
	w.add_child(mine)
	mine.position = Vector3(5, 5, 5)
	var q := Play.new()
	add_child(q)
	q.setup(w, Sink.new(), func(_a, _b): pass, func(): return {"hour": 12, "wet": false}, func(): return Vector3.ZERO)
	var good: bool = q.sockets["rail_wand"] == mine
	w.queue_free()
	q.queue_free()
	return good
