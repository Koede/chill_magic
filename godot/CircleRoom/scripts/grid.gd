extends Control
## Debug only: four copies of the game in a 2 x 2 grid, each running a different self-check at the same time, each one
## commandable on its own while it runs. Whenever a check fails, the whole grid is photographed with that view framed.
##   godot --path . res://scenes/grid.tscn
##   godot --path . res://scenes/grid.tscn -- --grid=test,bedtest,room,bath [--stay] [--speed=2] [--photos=0.5]
## Each window has its own queue of checks (--rounds=2). A window that empties its queue keeps taking more until every
## queue is done, so all of them stay busy. Each shows its passes, failures and what is left; the bar underneath and
## shots/tally.md add them up.
## Always flat out. Start it with godot --fixed-fps 30: every game step is 1/30 s, so no decision, timer or movement is
## skipped however fast the machine gets through them; the views are drawn only for the snapshots (every 0.1
## game-seconds, into shots/film/run/). Nothing ever slows down: each failure is written to shots/ledger.md as it happens,
## with the number of the test (its place in that check, and in the whole run) and the film around it, to be confirmed
## afterwards.
## When every queue is done, runs that passed are recorded in shots/passed.md and are not run again; only the checks
## that failed are left to rerun, after their fixes are merged: -- --rerun-failed starts with last time's failures.
## Names: test, bedtest, moretest, moretest+greetonly, tourtest (circle room); bathtest, bath-test, pipetest,
## bathtourtest (bath). "room" and "bath" just open that scene. "+" adds a second flag.
## Commands go in while it runs (use --stay): python scripts/godot/grid_cmd.py "3 tap E" "5 photo" (see _command).
## Pictures: shots/film/<n>_<name>/ (running film), shots/issues/ (failures), shots/grid.png (the end).

const CHECKS := ["test", "bedtest", "moretest", "moretest+greetonly", "tourtest", "bathtest", "bath-test", "pipetest", "bathtourtest",
	"fuzztest", "bathfuzztest", "bonestest", "bathbonestest", "dresstest", "triptest", "dialoguetest", "thingstest", "bathplaytest", "settingstest", "bathsettingstest", "outsidetest", "triggerstest"]
const WINDOWS := 4
const FEATURES_IN_BATH := ["wash", "mirror", "pipe", "tub"]
const BATH := ["bathtest", "bath-test", "pipetest", "bathtourtest", "bathfuzztest", "bathbonestest", "dresstest", "bathplaytest", "bathsettingstest", "bath"]
# the second, scanning grid (-- --scan) keeps its own files, so it never overwrites the testing grid's
var SCAN := "--scan" in OS.get_cmdline_user_args()
var OUT := "res://shots/scan" if SCAN else "res://shots"
var COMMANDS := OUT + "/cmd.txt"
var ANSWERS := OUT + "/cmd_out.txt"
var TALLY := OUT + "/tally.md"
const SCAN_CHECKS := ["tourtest", "bathtourtest", "fuzztest", "bathfuzztest", "moretest", "bedtest", "pipetest", "dresstest", "triptest"]
const EXPECTED := "res://shots/expected.json"
# how many assertions each check makes, until a run has measured it
const GUESS := {"test": 33, "bedtest": 35, "moretest": 53, "moretest+greetonly": 6, "tourtest": 8, "bathtest": 16,
	"bath-test": 6, "pipetest": 49, "bathtourtest": 12, "fuzztest": 25, "bathfuzztest": 25, "bonestest": 21,
	"bathbonestest": 21, "dresstest": 24, "triptest": 14, "dialoguetest": 184}
const HUNG := 240.0        # real seconds without a single result before a check is given up on

var slots := []
var failures := 0
var issues := 0
var size_ := Vector2i(640, 360)
const RENDER := Vector2i(640, 360)      # what each view is drawn at
var _poll := 0
var expected := {}
var rows := {}             # check name -> {"runs", "passed", "failed"}
var failed_list := []
var summary := Label.new()
var finished := false
var bad_checks := []       # failed in the round now running
var reruns_left := 0       # nothing is run twice for nothing: fix, merge, then -- --rerun-failed
var round_ := 1
var chosen := []          # the checks this run was asked for: spare windows repeat only these
var flagged := []          # every failure: {"key", "check", "what", "window", "t", "game", "frame", "dir"}
var started_at := Time.get_datetime_string_from_system(false, true).left(16)
var LEDGER := OUT + "/ledger.md"

func _ready() -> void:
	var names := (SCAN_CHECKS if SCAN else CHECKS).duplicate()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--grid="):
			names = Array(a.trim_prefix("--grid=").split(",", false))
	var open := OUT + "/failed.json"
	if "--rerun-failed" in OS.get_cmdline_user_args() and FileAccess.file_exists(open):
		var kept_failed = JSON.parse_string(FileAccess.get_file_as_string(open))
		if kept_failed is Array and kept_failed.size():
			names = kept_failed
			round_ = 2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--reruns="):
			reruns_left = int(a.trim_prefix("--reruns="))
	if round_ > 1:
		reruns_left = 0
	chosen = names
	var rounds := 1 if round_ > 1 else 2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rounds="):
			rounds = maxi(1, int(a.trim_prefix("--rounds=")))
	if FileAccess.file_exists(EXPECTED):
		var kept = JSON.parse_string(FileAccess.get_file_as_string(EXPECTED))
		if kept is Dictionary:
			expected = kept
	var windows := mini(WINDOWS, names.size())
	var columns := ceili(sqrt(float(windows)))
	var lines := ceili(float(windows) / columns)
	if columns < 3:
		size_ = Vector2i(960, 540)
	var screen := DisplayServer.screen_get_usable_rect().size
	var fit := minf(1.0, minf((screen.x - 20.0) / (size_.x * columns), (screen.y - 110.0) / (size_.y * lines)))
	size_ = Vector2i(Vector2(size_) * fit)
	DebugFilm.start()
	for d in [OUT, OUT + "/issues"]:
		DirAccess.make_dir_recursive_absolute(d)
	for f in DirAccess.get_files_at(OUT + "/issues"):
		DirAccess.remove_absolute(OUT + "/issues/" + f)
	for f in [COMMANDS, ANSWERS]:
		DirAccess.remove_absolute(f)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = size_ * Vector2i(columns, lines) + Vector2i(0, 64)
	get_window().move_to_center()
	get_window().title = "Circle Room: improvement scan" if SCAN else "Circle Room: debug grid"
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var cells := GridContainer.new()
	cells.columns = columns
	cells.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cells.offset_bottom = -64
	summary.anchor_top = 1.0
	summary.anchor_bottom = 1.0
	summary.anchor_right = 1.0
	summary.offset_top = -62
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_theme_font_size_override("font_size", 17)
	add_child(summary)
	cells.add_theme_constant_override("h_separation", 3)
	cells.add_theme_constant_override("v_separation", 3)
	add_child(cells)
	for i in windows:
		var name_: String = names[i]
		var vp := SubViewport.new()
		vp.size = RENDER
		vp.size_2d_override = Vector2i(1280, 720)      # the words stay the size they are in a normal window
		vp.size_2d_override_stretch = true
		vp.own_world_3d = true
		# shadows are most of the drawing: left out so nine copies run quickly and fit in memory (-- --pretty keeps them)
		vp.positional_shadow_atlas_size = 1024 if "--pretty" in OS.get_cmdline_user_args() else 0
		vp.audio_listener_enable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.set_meta("slot", i)
		vp.set_meta("host", self)
		vp.set_meta("keys", {})
		add_child(vp)
		var view := TextureRect.new()
		view.texture = vp.get_texture()
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		view.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cells.add_child(view)
		var frame := ReferenceRect.new()
		frame.editor_only = false
		frame.border_color = Color(1, 0.2, 0.2)
		frame.border_width = 6.0
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.visible = false
		view.add_child(frame)
		var tag := Label.new()
		tag.position = Vector2(6, 4)
		tag.add_theme_font_size_override("font_size", 15)
		tag.add_theme_color_override("font_outline_color", Color.BLACK)
		tag.add_theme_constant_override("outline_size", 6)
		view.add_child(tag)
		var count := Label.new()
		count.anchor_top = 1.0
		count.anchor_bottom = 1.0
		count.anchor_right = 1.0
		count.offset_top = -22
		count.offset_left = 6
		count.clip_text = true
		count.add_theme_font_size_override("font_size", 13)
		count.add_theme_color_override("font_outline_color", Color.BLACK)
		count.add_theme_constant_override("outline_size", 6)
		view.add_child(count)
		var scene_only: bool = name_ in ["room", "bath"]
		var queue := []
		if not scene_only:
			# every check `rounds` times, dealt out between the windows like cards
			for k in range(windows + i, names.size() * rounds, windows):
				queue.append(names[k % names.size()])
		slots.append({"vp": vp, "name": name_, "tag": tag, "count": count, "frame": frame, "scene": null, "done": true, "bad": 0,
			"queue": queue, "quota": 0 if scene_only else 1 + queue.size(), "ran": 0, "passed": 0, "failed": 0, "here": 0, "here_bad": 0, "heard": 0})
		run(i, name_)
		await get_tree().process_frame

# start (or restart) a check, or just a scene, in one view
func run(i: int, name_: String) -> void:
	var s: Dictionary = slots[i]
	var flags := PackedStringArray()
	if name_.begins_with("feat:"):       # one feature alone, in the place where it is
		flags = PackedStringArray(["--featuretest", "--feature=" + name_.trim_prefix("feat:")])
	elif elsewhere(name_):               # the other places, as scripts/godot/grid_parallel.py names them
		flags = PackedStringArray(elsewhere(name_)[1])
	elif not name_ in ["room", "bath"]:
		for part in name_.split("+"):
			flags.append("--" + part)
	s.name = name_
	s.here = 0
	s.here_bad = 0
	s.heard = Time.get_ticks_msec()
	s.done = flags.is_empty()
	var vp: SubViewport = s.vp
	vp.set_meta("args", flags)
	vp.get_meta("keys").clear()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	s.frame.visible = false
	s.tag.remove_theme_color_override("font_color")
	s.tag.text = " %d  %s%s " % [i + 1, name_, "" if s.done else "  running"]
	var in_bath: bool = name_.split("+")[0] in BATH or (name_.begins_with("feat:") and name_.trim_prefix("feat:").get_slice(":", 0) in FEATURES_IN_BATH)
	swap(vp, elsewhere(name_)[0] if elsewhere(name_) else "res://scenes/bath.tscn" if in_bath else "res://main.tscn")

# [scene, flags] of a check that opens somewhere other than the circle room or the bath, so it can be queued here too
func elsewhere(name_: String) -> Array:
	var wings := "res://scenes/wings/%s.tscn"
	var at := name_.get_slice(":", 1)
	match name_.get_slice(":", 0):
		"wing":
			return [wings % at, ["--wingtest", "--room=" + at]]
		"rhythm":
			return [wings % at, ["--rhythmtest", "--room=" + at]]
		"castle":
			return [wings % "entrance-hall", ["--castletest"]]
		"rooftops":
			return ["res://scenes/rooftops.tscn", ["--rooftest"]]
		"weather":
			return [wings % "entrance-hall", ["--weathertest", "--weather=storm,22"]] if at == "hall" else [wings % "library", ["--weathertest"]]
	return []

func swap(vp: SubViewport, path: String) -> void:
	var s: Dictionary = slots[vp.get_meta("slot")]
	if s.scene != null:
		vp.remove_child(s.scene)
		s.scene.queue_free()
	s.scene = load(path).instantiate()
	vp.add_child(s.scene)

func result(vp: SubViewport, what: String, good: bool) -> void:
	var i: int = vp.get_meta("slot")
	var s: Dictionary = slots[i]
	s.heard = Time.get_ticks_msec()
	s.here += 1
	var key := "%s: %s" % [s.name, what]
	var row: Dictionary = rows.get_or_add(s.name, {"runs": 0, "passed": 0, "failed": 0})
	if good:
		s.passed += 1
		row.passed += 1
	else:
		s.failed += 1
		s.here_bad += 1
		row.failed += 1
		failures += 1
		failed_list.append("window %d, %s: %s" % [i + 1, s.name, what])
		var total := 0
		for o in slots:
			total += o.passed + o.failed
		var note := {"key": key, "check": s.name, "what": what, "window": i + 1, "test": s.here, "of_run": total, "dir": ""}
		flagged.append(note)
		note.dir = await issue(vp, what)
		_ledger(note)
	_show_counts()

# a check said FAIL: back to normal speed for a few seconds, keep what led up to it, photograph the whole grid
func issue(vp: SubViewport, what: String) -> String:
	var i: int = vp.get_meta("slot")
	var sl: Dictionary = slots[i]
	issues += 1
	var dir := OUT + "/issues/%03d_window%d_%s" % [issues, i + 1, what.validate_filename().left(60).replace(" ", "_")]
	DirAccess.make_dir_recursive_absolute(dir)
	print("GRID FAIL window %d [%s] %s" % [i + 1, sl.name, what])
	DebugFilm.keep(dir)
	sl.frame.visible = true
	sl.tag.text = " %d  %s  FAIL: %s " % [i + 1, sl.name, what]
	await photo(dir + "/grid.png")
	return dir

# one line in the running ledger, the moment it happens. "test #" is the failed assertion's place in its check.
func _ledger(f: Dictionary) -> void:
	var head := "| run | check | test # | test of run | window | what failed | pictures | reviewed | Linear |\n|---|---|---|---|---|---|---|---|---|\n"
	if not FileAccess.file_exists(LEDGER):
		FileAccess.open(LEDGER, FileAccess.WRITE).store_string(head)
	var file := FileAccess.open(LEDGER, FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string("| %s | %s | %d | %d | %d | %s | %s | | |\n" % [started_at, f.check, f.test, f.of_run, f.window, f.what, str(f.dir).trim_prefix("res://")])

# a run that passed: written down, and left out of any rerun
func _record_pass(name_: String, tests: int, window: int) -> void:
	var path := OUT + "/passed.md"
	if not FileAccess.file_exists(path):
		FileAccess.open(path, FileAccess.WRITE).store_string("| run | round | check | tests passed | window |\n|---|---|---|---|---|\n")
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string("| %s | %d | %s | %d | %d |\n" % [started_at, round_, name_, tests, window])

# only what failed, once more
func _rerun() -> void:
	reruns_left -= 1
	round_ += 1
	var again := bad_checks.duplicate()
	bad_checks.clear()
	chosen = again
	print("GRID RERUN round %d, only what failed: %s" % [round_, ", ".join(PackedStringArray(again))])
	for i in slots.size():
		var s: Dictionary = slots[i]
		s.queue = []
		for k in range(i + slots.size(), again.size(), slots.size()):
			s.queue.append(again[k])
		s.quota = s.ran + (0 if i >= again.size() else 1 + s.queue.size())
		if i < again.size():
			run(i, again[i])
		else:
			s.done = true
			s.tag.text = " %d  nothing to rerun " % (i + 1)
			s.scene.process_mode = Node.PROCESS_MODE_DISABLED
	_show_counts()

func _size_of(name_: String) -> int:
	return int(expected.get(name_, GUESS.get(name_, 10)))

# assertions a window still has to make before its queue is done
func _to_go(s: Dictionary) -> int:
	if s.ran >= s.quota:
		return 0
	var n := 0 if s.done else maxi(0, _size_of(s.name) - int(s.here))
	for q in s.queue:
		n += _size_of(q)
	return n

func _show_counts() -> void:
	var passed := 0
	var failed := 0
	var to_go := 0
	var checks_left := 0
	for s in slots:
		passed += s.passed
		failed += s.failed
		var l := _to_go(s)
		to_go += l
		var more := maxi(0, int(s.quota) - int(s.ran))
		checks_left += more
		var phase := "extra run" if s.quota > 0 and more == 0 else "%d of %d checks left" % [more, s.quota]
		s.count.text = "pass %d  FAIL %d | here %d/%d | %s, ~%d tests to go" % [s.passed, s.failed, s.here, _size_of(s.name), phase, l]
		s.count.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45) if s.failed else Color(0.75, 1.0, 0.75))
	summary.text = "%s%.1fx speed, %d photos   |   %d passed   %d FAILED   of %d run   |   %d checks (~%d tests) queued\n%s" % [
		"ALL DONE   |   " if finished else "", DebugFilm.speed_up(), DebugFilm.frame, passed, failed, passed + failed, checks_left, to_go,
		"latest failure: " + str(failed_list[-1]) if failed_list.size() else "no failures so far"]
	_write_tally(passed, failed, to_go)

func _write_tally(passed: int, failed: int, to_go: int) -> void:
	var out := "| check | runs finished | passed | failed | total |\n|---|---|---|---|---|\n"
	for k in rows:
		var r: Dictionary = rows[k]
		out += "| %s | %d | %d | %d | %d |\n" % [k, r.runs, r.passed, r.failed, r.passed + r.failed]
	out += "| **all** | | **%d** | **%d** | **%d** |\n\n~%d tests still queued\n\n" % [passed, failed, passed + failed, to_go]
	out += "| window | now | passed | failed |\n|---|---|---|---|\n"
	for i in slots.size():
		out += "| %d | %s | %d | %d |\n" % [i + 1, slots[i].name, slots[i].passed, slots[i].failed]
	out += "\n## Failures\n"
	for f in failed_list:
		out += "- %s\n" % f
	out += "\nEach failure with its test number is in shots/ledger.md.\n"
	var file := FileAccess.open(TALLY, FileAccess.WRITE)
	if file != null:
		file.store_string(out)

# the whole grid, as the window shows it
func photo(path: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DebugFilm.photo(get_viewport(), path)

func done(vp: SubViewport, bad: int) -> void:
	var i: int = vp.get_meta("slot")
	var s: Dictionary = slots[i]
	if s.done:
		return
	s.done = true
	s.bad = bad
	s.ran += 1
	rows.get_or_add(s.name, {"runs": 0, "passed": 0, "failed": 0}).runs += 1
	if s.here_bad:
		if not s.name in bad_checks:
			bad_checks.append(s.name)
	elif s.here > 0:
		_record_pass(s.name, s.here, i + 1)
	if s.here > 0:
		expected[s.name] = s.here
		var f := FileAccess.open(EXPECTED, FileAccess.WRITE)
		f.store_string(JSON.stringify(expected))
	s.tag.text = " %d  %s  %s " % [i + 1, s.name, "passed" if s.here_bad == 0 else "%d FAILED" % s.here_bad]
	s.tag.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5) if s.here_bad == 0 else Color(1.0, 0.4, 0.4))
	s.scene.process_mode = Node.PROCESS_MODE_DISABLED
	print("GRID window %d %s: %d passed, %d failed" % [i + 1, s.name, s.here - s.here_bad, s.here_bad])
	_show_counts()
	if not finished and slots.all(func(o): return o.ran >= o.quota):
		var open := FileAccess.open(OUT + "/failed.json", FileAccess.WRITE)
		open.store_string(JSON.stringify(bad_checks))
		open.close()
		if bad_checks.size() and reruns_left > 0:
			_rerun()
			return
		finished = true
		_show_counts()
		await get_tree().create_timer(0.5).timeout
		await photo(OUT + "/grid.png")
		print(FileAccess.get_file_as_string(TALLY))
		print("GRID DONE, failures: ", failures)
		if not "--stay" in OS.get_cmdline_user_args():
			get_tree().quit(1 if failures else 0)
		return
	if finished:
		return
	var ran: int = s.ran
	await get_tree().create_timer(0.5).timeout
	if s.done and s.ran == ran and not finished:      # a command may have started something else here meanwhile
		# its queue empty: keep this window busy while the others finish
		if s.queue.size():
			run(i, s.queue.pop_front())
		elif round_ == 1 and not "--once" in OS.get_cmdline_user_args():
			run(i, chosen[(i + ran) % chosen.size()])

# ---------------------------------------------------------------- commands
func _process(dt: float) -> void:
	var due := DebugFilm.due(dt)
	for o in slots:
		if not o.done or due:
			o.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if due or DebugFilm.interval <= 0.0 else SubViewport.UPDATE_DISABLED      # no film: always drawn, to be watched
	if Time.get_ticks_msec() - _poll < 200:
		return
	_poll = Time.get_ticks_msec()
	for i in slots.size():
		var o: Dictionary = slots[i]
		if not o.done and _poll - o.heard > HUNG * 1000.0:
			result(o.vp, "the check stopped reporting", false)
			done(o.vp, o.here_bad)
	if not FileAccess.file_exists(COMMANDS):
		return
	var lines := FileAccess.get_file_as_string(COMMANDS).split("\n", false)
	DirAccess.remove_absolute(COMMANDS)
	var out := []
	for line in lines:
		out.append("%s -> %s" % [line.strip_edges(), await _command(line.strip_edges())])
	var f := FileAccess.open(ANSWERS, FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")

## "<slot 1-9 or all> <verb> ...":  run <check> | tap <KEY> | hold <KEY> <seconds> | set <property> <value> |
## eval <expression on the scene> | photo [label] | status | table | quit
func _command(line: String) -> String:
	var w := line.split(" ", false)
	if w.size() < 2:
		return "need: <slot|all> <verb>"
	var which: Array = range(slots.size()) if w[0] == "all" else [int(w[0]) - 1]
	var verb := w[1]
	var rest := " ".join(w.slice(2))
	if verb == "photo":
		var path := OUT + "/issues/%s_%d.png" % [rest.validate_filename() if rest != "" else "photo", Time.get_ticks_msec()]
		if w[0] != "all":
			path = path.replace(".png", "_slot%s.png" % w[0])
			DebugFilm.photo(slots[which[0]].vp, path)
		else:
			await photo(path)
		return path
	if verb == "table":
		_show_counts()
		return "\n" + FileAccess.get_file_as_string(TALLY)
	if verb == "quit":
		get_tree().quit(1 if failures else 0)
		return "quitting"
	var answers := []
	for i in which:
		if i < 0 or i >= slots.size():
			return "no such slot"
		var s: Dictionary = slots[i]
		var vp: SubViewport = s.vp
		match verb:
			"run":
				run(i, rest)
				answers.append("started " + rest)
			"status":
				answers.append("%d %s %s, %d passed %d failed, ~%d to go" % [i + 1, s.name, "done" if s.done else "running", s.passed, s.failed, _to_go(s)])
			"tap", "hold":
				if w.size() < 3 or OS.find_keycode_from_string(w[2]) == KEY_NONE:
					return "unknown key"
				var key := OS.find_keycode_from_string(w[2])
				_key(vp, key, true)
				var secs := float(w[3]) if w.size() > 3 else 0.1
				get_tree().create_timer(secs).timeout.connect(func(): _key(vp, key, false))
				answers.append("pressed " + w[2])
			"set":
				if w.size() < 4:
					return "need: set <property> <value>"
				var path := NodePath(w[2])
				s.scene.set_indexed(path, str_to_var(" ".join(w.slice(3))))
				answers.append(var_to_str(s.scene.get_indexed(path)))
			"eval":
				var e := Expression.new()
				if e.parse(rest) != OK:
					return e.get_error_text()
				var v = e.execute([], s.scene)
				answers.append(e.get_error_text() if e.has_execute_failed() else str(v))
			_:
				return "unknown verb " + verb
	return "; ".join(answers)

func _key(vp: SubViewport, key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.keycode = key
	e.pressed = down
	var keys: Dictionary = vp.get_meta("keys")
	if down:
		keys[key] = true
	else:
		keys.erase(key)
	vp.push_input(e)
