extends "res://scripts/check_base.gd"
## Elenwë's and Juniper's circle-room lines against the web room (FWI-78):
##   grid_run.py --headless --path <godot/CircleRoom> --script res://scripts/parity.gd -- --lines-test
## The web's pools come from data/web_parity.json (scripts/godot/extract_web_parity.mjs reads web/bedroom/playable.html),
## Godot's from data/lines.json and data/together.json. Godot also carries the companions pack, so its pools may be
## longer than the web page's own: what must hold is that every web line is in the same group, word for word.

const WHO := ["elenwe", "juniper"]
## words the game fills in before a line is shown
const FILLS := ["{pet}", "{you}", "{name}", "{other}", "{said}", "{n}", "{fact}", "{item}"]
const BROKEN := ["TODO", "FIXME", "undefined", "[object", "%s", "%d", "null,", "NaN"]

@onready var room = get_parent()

# every string in a pool; with `lines` only what they say (the labels you answer with may recur)
func flat(v, lines := false, out: Array = []) -> Array:
	if v is String:
		out.append(v)
	elif lines and v is Array and v.size() == 3 and v[0] is String and v[1] is String and v[2] is float:
		out.append(v[1])      # a reply row: [what you may answer, what she says to it, hearts]; short answers may recur
	elif v is Array:
		for x in v:
			flat(x, lines, out)
	elif v is Dictionary:
		for x in v.values():
			flat(x, lines, out)
	return out

func _ready() -> void:
	await wait(1.0)
	var web: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/web_parity.json")).say
	var short: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lines.json"))
	var t = room.together
	var scripts := ""
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and not f.ends_with("_check.gd"):
			scripts += FileAccess.get_file_as_string("res://scripts/" + f)
	var every := []
	for who in WHO:
		for group in web[who]:
			var pool: Array = flat(t.data.say[who].get(group, [])) + flat(short.get(who, {}).get(group, []))
			var gone: Array = web[who][group].filter(func(l): return not l in pool)
			ok("%s %s: every web line is there" % [who, group], gone.is_empty(), "web %d, Godot %d; missing %s" % [web[who][group].size(), flat(t.data.say[who].get(group, [])).size(), gone.slice(0, 2)])
			ok("%s %s: something in the game asks for this group" % [who, group], scripts.contains("\"%s\"" % group) or scripts.contains(".%s" % group))
		for source in [["together.json", t.data.say[who]], ["lines.json", short.get(who, {})]]:
			var twice := []
			var wrong := []
			for group in source[1]:
				var seen := {}
				for line in flat(source[1][group], true):
					every.append([who, group, line])
					if seen.has(line):
						twice.append("%s: %s" % [group, line])
					seen[line] = true
					var bare: String = line
					for f in FILLS:
						bare = bare.replace(f, "")
					if bare.strip_edges() == "" or bare.contains("{") or BROKEN.any(func(b): return bare.contains(b)):
						wrong.append("%s: %s" % [group, line])
			ok("%s %s: no line twice in a group" % [who, source[0]], twice.is_empty(), "%d: %s" % [twice.size(), twice.slice(0, 3)])
			ok("%s %s: no empty or placeholder lines" % [who, source[0]], wrong.is_empty(), "%d: %s" % [wrong.size(), wrong.slice(0, 3)])
	# every character of every line is in the speech box's font, and the longest wrapped line still stands on screen
	var label: Label = t.say_label
	var font := label.get_theme_font("font")
	var lost := {}
	for e in every:
		for i in e[2].length():
			if not font.has_char(e[2].unicode_at(i)):
				lost[e[2].substr(i, 1)] = e[2]
	ok("every character of every line is in the speech font", lost.is_empty() and every.size() > 400, "%d lines; missing %s" % [every.size(), lost.keys()])
	get_tree().root.content_scale_size = Vector2i(1280, 720)
	get_tree().root.size = Vector2i(1280, 720)
	await frames(3)
	every.sort_custom(func(a, b): return a[2].length() > b[2].length())
	t.set_process(false)
	var over := []
	var screen: Rect2 = label.get_viewport_rect()
	for e in every.slice(0, 40):      # the longest forty: a shorter one takes no more rows
		label.text = "%s:  %s" % [t.NAMES[e[0]], t.fill(e[0], e[2])]
		await frames(2)
		var box := label.get_global_rect()
		if not screen.grow(0.5).encloses(box):
			over.append([e[2].length(), box])
	ok("the longest lines fit the screen at 1280 x 720", over.is_empty(), "screen %s, longest %d letters; over %s" % [screen.size, every[0][2].length(), over.slice(0, 3)])
	t.set_process(true)
	skip("each group is reached by playing", "played through by --triggerstest, --dialoguetest and --bedtest; here only that the game asks for the group")
	done("LINES")
