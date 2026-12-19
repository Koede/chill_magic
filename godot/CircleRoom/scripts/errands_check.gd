extends SceneTree
## Logic check for the organic quests (quests.gd, data/quests.json), no rooms needed:
##   godot --headless --path . --script res://scripts/errands_check.gd
## Uses throwaway files in user:// and removes them.

const Q := preload("res://scripts/quests.gd")
const J := preload("res://scripts/journal.gd")

var bad := 0

func ok(what: String, good: bool, detail = "") -> void:
	print(("PASS " if good else "FAIL ") + what + ("   " + str(detail) if not good else ""))
	if not good:
		bad += 1

class Menu:        # stands in for together.gd's line/choose/you
	var lines := []
	var answer = "yes"
	func line(_who, text, _hold := 0.0):
		lines.append(text)
	func you(text):
		lines.append("YOU " + text)
	func choose(_title, _options):
		return answer

func fresh() -> void:
	J.reset()
	Q.reset()

func _init() -> void:
	J.file = "user://errand_check_journal.json"
	Q.file = "user://errand_check_quests.json"
	var quests: Array = Q.defs()
	ok("four starter errands load", quests.size() == 4, quests.size())
	var disc = JSON.parse_string(FileAccess.get_file_as_string("res://data/discoveries.json")).rooms
	var ids := {}
	for r in disc:
		for it in disc[r]:
			ids[it.id] = true
	var res = JSON.parse_string(FileAccess.get_file_as_string("res://data/residents.json")).residents
	var people := {"elenwe": true, "juniper": true}
	var rooms := {}
	for r in res:
		people[r.id] = true
		rooms[r.room] = true
	for q in quests:
		ok("%s: giver exists" % q.id, people.has(q.giver))
		for g in q.goals:
			var k: String = g.key
			if k.begins_with("talk:"):
				ok("%s: %s is someone" % [q.id, k], people.has(k.substr(5)))
			elif k.begins_with("place:"):
				ok("%s: %s is a room" % [q.id, k], rooms.has(k.substr(6)) or k.substr(6) in ["library", "observatory", "greenhouse", "garden", "kitchen"])
			else:
				ok("%s: %s is a discovery" % [q.id, k], ids.has(k))

	# a resident's errand: not at the first hello, offered on the second talk, never forced
	fresh()
	var t := Q.talk(null, "hesketh", 0)
	ok("no errand at the first hello", t.text == "" and t.offer == "")
	t = Q.talk(null, "hesketh", 1)
	ok("offered on the second talk", t.offer == "honey_bun_recipe" and t.text != "")
	ok("offering starts nothing", not Q.is_active(null, "honey_bun_recipe"))
	t = Q.talk(null, "hesketh", 2)
	ok("still on offer if you walked on", t.offer == "honey_bun_recipe")
	Q.start(null, "honey_bun_recipe")
	ok("taken up", Q.is_active(null, "honey_bun_recipe"))
	ok("no second offer once taken up", Q.talk(null, "hesketh", 3).offer == "")
	ok("not done by talking alone", not Q.all_met(null, "honey_bun_recipe"))
	J.add(null, "kitchen", "N_kitchen_0", "the recipe", "secret")
	ok("the goal is met by finding it", Q.all_met(null, "honey_bun_recipe"))
	t = Q.talk(null, "hesketh", 3)
	ok("she hears it and the errand is done", t.text.contains("recipe") and Q.is_done(null, "honey_bun_recipe") and not Q.is_active(null, "honey_bun_recipe"))
	ok("journal page lists it as done", Q.page(null).contains("honey-bun"))

	# found before it was mentioned: counts at once
	fresh()
	J.add(null, "greenhouse", "magic_greenhouse_fern", "the fern", "magic")
	Q.start(null, "green_for_the_pot")
	ok("already found counts at once", Q.all_met(null, "green_for_the_pot"))

	# several goals, any order, one of them a conversation
	fresh()
	Q.start(null, "good_evening_bell")
	ok("talking to him first does nothing yet it is allowed", Q.talk(null, "ambrose", 0).text != "")
	ok("his goal is met", Q.all_met(null, "good_evening_bell") == false)
	J.place(null, "bell-tower", "The Bell Tower")
	ok("both goals met in the other order", Q.all_met(null, "good_evening_bell"))
	ok("page tells you to go back", Q.page(null).contains("Tell Ruth Abernathy"))
	ok("finishing at the giver", Q.talk(null, "abernathy", 1).text != "" and Q.is_done(null, "good_evening_bell"))

	# the two who have the talk menu
	fresh()
	var m := Menu.new()
	await Q.chat(null, m, "juniper", false)
	ok("no offer on a first chat", m.lines.is_empty())
	await Q.chat(null, m, "juniper", true)
	ok("offered on a later chat", m.lines.size() >= 3 and Q.is_active(null, "rain_window"))
	fresh()
	m = Menu.new()
	m.answer = "no"
	await Q.chat(null, m, "juniper", true)
	ok("declining starts nothing and costs nothing", not Q.is_active(null, "rain_window") and not Q.available(null, "juniper").is_empty())

	# kept between runs
	fresh()
	Q.start(null, "rain_window")
	J.place(null, "library", "The Library")
	var kept := FileAccess.get_file_as_string(Q.file)
	Q.reset()
	Q.loaded = false
	ok("saved to the file", kept.contains("rain_window"))
	ok("and read back", Q.is_active(null, "rain_window") and Q.page(null).contains("Look out of a window"))
	for f in [Q.file, J.file]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("ERRANDTEST %s: %d failed" % ["FAILED" if bad > 0 else "passed", bad])
	quit(1 if bad > 0 else 0)
