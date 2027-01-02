extends Node
## Debug only (autoload "DebugFilm"). While a self-check runs, or in the debug grid, the game buzzes through as fast as
## the machine allows and the whole window is photographed at even steps of game time, into shots/film/run/. The real
## time between photos is the step divided by how fast the game is running. A normal game is left alone.
##   godot --fixed-fps 30 --path . res://scenes/grid.tscn      each step is 1/15 game-second (1/30 at twice speed, -- --speed=)
##   (without --fixed-fps game time runs 3 times faster, -- --speed= to change, and slow frames can skip some steps)
##   -- --photos=0.1  game seconds between photos (0 turns them off)
##   -- --watch       hold game time to twice real speed, to watch it (grid_run.py --watch)
## Contact sheets of a film: python scripts/godot/film_sheet.py

var FILM := "res://shots/film/scan" if "--scan" in OS.get_cmdline_user_args() else "res://shots/film/run"
const BEFORE := 3.0       # game seconds of film kept in a failure's folder from before it, and after it
const AFTER := 2.0

var max_step := 0.05      # the longest step per frame the walking and the rituals accept
var interval := 0.0
var frame := 0            # photos taken so far
var game_time := 0.0
var _watching := false
var _started := 0
var _filming := false
var _since := 0.0
var _keeps := []          # {"dir", "from", "to"}: film frames to copy into a failure's folder once they exist
var _tasks: Array[int] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--whatis="):      # a camera anywhere and the names of what it sees (dev tool)
			add_child(load("res://scripts/what_is.gd").new())
			return
	for a in OS.get_cmdline_user_args():
		if a.ends_with("test") and not a in ["--looktest", "--tracetest"]:      # (that one times the picture: nothing may be sped up or photographed)
			start()
			return

func start() -> void:
	if _filming:
		return
	_filming = true
	var fixed := "--fixed-fps" in OS.get_cmdline_args()
	var speed := 2.0 if fixed else 3.0      # animations, walks and waits all play this much faster
	interval = 0.1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--speed="):
			speed = clampf(a.trim_prefix("--speed=").to_float(), 0.01, 100.0)
		elif a.begins_with("--photos="):
			interval = a.trim_prefix("--photos=").to_float()
	# flat out, unless you asked to watch: then game time runs at twice the clock and no faster
	var watch := "--watch" in OS.get_cmdline_user_args()
	_watching = watch
	var cap := 0
	if watch:
		var engine := OS.get_cmdline_args()
		var at := engine.find("--fixed-fps")
		if at >= 0 and at + 1 < engine.size():      # every frame is speed / fps game-seconds
			cap = maxi(1, roundi(2.0 * engine[at + 1].to_int() / speed))
		else:                                       # game time follows the clock
			speed = minf(speed, 2.0)
	Engine.time_scale = speed
	Engine.max_fps = cap
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	max_step = maxf(0.05 * speed, 0.11)
	DirAccess.make_dir_recursive_absolute(FILM)
	if not FileAccess.file_exists("res://shots/.gdignore"):
		FileAccess.open("res://shots/.gdignore", FileAccess.WRITE)      # or the editor imports every photo
	for f in DirAccess.get_files_at(FILM):
		DirAccess.remove_absolute(FILM + "/" + f)
	_started = Time.get_ticks_msec()
	set_process(true)
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(_drawn)

# how many times faster than the clock the checks are running
func speed_up() -> float:
	return game_time / maxf(0.001, (Time.get_ticks_msec() - _started) / 1000.0)

# will the frame being worked on now be photographed? (the grid draws its views only then)
func due(dt: float) -> bool:
	return interval > 0.0 and _since + dt >= interval * 0.999

# a picture of one view now, written on another thread so the check isn't held up
func photo(vp: Viewport, path: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_save(vp.get_texture().get_image(), path, false)

func _save(image: Image, path: String, half: bool) -> void:
	while _tasks.size() > 6:        # each queued picture is megabytes      # the disk is behind: wait rather than pile pictures up in memory
		WorkerThreadPool.wait_for_task_completion(_tasks.pop_front())
	_tasks.append(WorkerThreadPool.add_task(func():
		if half:
			image.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		if path.ends_with(".png"):
			image.save_png(path)
		else:
			image.save_jpg(path, 0.8)))

# something went wrong just now: copy the film around this moment into `dir`
func keep(dir: String) -> void:
	var each := maxf(interval, 0.001)
	_keeps.append({"dir": dir, "from": maxi(0, frame - int(BEFORE / each)), "to": frame + int(AFTER / each)})

# ---------------------------------------------------------------- key moments, so a run need not be repeated to study it
## Each checking process keeps pictures of its own key moments (a new line or prompt, a camera cut, something noticed, a
## failed test, and otherwise every 4 game-seconds) in shots/moments/<check>_<process>/, with index.tsv saying when, why,
## and what was going on. -- --moments=0 turns it off.
const MOMENTS_MAX := 400
var _m_dir := ""
var _m_n := 0
var _m_last := -99.0
var _m_words := ""
var _m_cam := Transform3D()
var _m_why := ""

func moment(why: String) -> void:
	_m_why = why if _m_why == "" else _m_why + "; " + why

func _moments() -> void:
	if not _filming or DisplayServer.get_name() == "headless" or _m_n >= MOMENTS_MAX:
		return
	var scene := get_tree().current_scene
	if scene == null or scene.name == "Grid" or "--moments=0" in OS.get_cmdline_user_args():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var words := PackedStringArray()
	if Engine.get_process_frames() % 4 == 0:
		for l in scene.find_children("*", "Label", true, false):
			if l.is_visible_in_tree() and l.text.strip_edges().length() > 2 and l.modulate.a > 0.2:
				words.append(l.text.strip_edges().replace("\n", " ").left(120))
		var now := " / ".join(words)
		if now != _m_words:
			_m_words = now
			moment("words changed")
	if cam.global_position.distance_to(_m_cam.origin) > 0.8 or (-cam.global_basis.z).dot(-_m_cam.basis.z) < 0.7:
		moment("camera cut")
	_m_cam = cam.global_transform
	if game_time - _m_last > 4.0:
		moment("a while later")
	if _m_why == "" or (game_time - _m_last < 0.5 and not "FAIL" in _m_why):
		return
	if _m_dir == "":
		var check := "run"
		for a in OS.get_cmdline_user_args():
			if a.ends_with("test"):
				check = a.trim_prefix("--")
			elif a.begins_with("--feature=") or a.begins_with("--room="):
				check += "-" + a.get_slice("=", 1)
		_m_dir = "res://shots/moments/%s_%d" % [check.validate_filename(), OS.get_process_id()]
		DirAccess.make_dir_recursive_absolute(_m_dir)
		FileAccess.open(_m_dir + "/index.tsv", FileAccess.WRITE).store_string("picture\tgame time\twhy\tscene\tcamera\tfps\twords on screen\n")
	_m_last = game_time
	var f := FileAccess.open(_m_dir + "/index.tsv", FileAccess.READ_WRITE)
	f.seek_end()
	f.store_string("%04d.jpg\t%.1f\t%s\t%s\t%s\t%d\t%s\n" % [_m_n, game_time, _m_why.left(200), scene.scene_file_path.get_file(), cam.global_position.snapped(Vector3.ONE * 0.01), Engine.get_frames_per_second(), _m_words.left(300)])
	_m_why = ""
	_save(get_viewport().get_texture().get_image(), "%s/%04d.jpg" % [_m_dir, _m_n], false)
	_m_n += 1

# ---------------------------------------------------------------- noticing small things while a check plays
var _looked := 0.0
var _noted := {}

func note(what: String, key := "") -> void:
	key = key if key != "" else what
	if not _noted.has(key):
		_noted[key] = true
		print("NOTE: " + what)
		moment("noticed: " + what)

# where a label's letters are, which is much smaller than its box
func _letters(l: Label) -> Rect2:
	var s := l.get_theme_font("font").get_multiline_string_size(l.text, l.horizontal_alignment, l.size.x, l.get_theme_font_size("font_size"))
	var x := (l.size.x - s.x) * (0.5 if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 0.0)
	return Rect2(l.global_position + Vector2(x, 0), s)

# does this camera draw any of the figure's visible meshes? (a check's own camera may leave them out by layer)
func _drawn_to(cam: Camera3D, sk: Skeleton3D) -> bool:
	return cam != null and sk.find_children("*", "MeshInstance3D", true, false).any(func(m): return m.is_visible_in_tree() and m.layers & cam.cull_mask != 0)

func _look_around(dt: float) -> void:
	_looked += dt
	var scene := get_tree().current_scene
	if _looked < 0.5 or scene == null or scene.name == "Grid" or DisplayServer.get_name() == "headless" or get_viewport().has_meta("menu"):
		return
	_looked = 0.0
	var where := scene.scene_file_path.get_file().get_basename()
	var cam := get_viewport().get_camera_3d()
	var heads := []
	for sk in scene.find_children("*", "Skeleton3D", true, false):
		var h: int = sk.find_bone("J_Bip_C_Head")
		if h >= 0 and sk.is_visible_in_tree():
			# how much of its size the head is drawn at: your own is folded away to a lump under 13 mm across (FWI-105)
			var size: float = sk.get_bone_global_pose(h).basis.get_scale().x / sk.get_bone_global_rest(h).basis.get_scale().x
			heads.append([str(sk.get_parent().name), sk.global_transform * sk.get_bone_global_pose(h).origin, size, _drawn_to(cam, sk)])
	for i in heads.size():
		# a whole head: 0.25 m. A folded one: the lump itself and the near plane
		if cam != null and heads[i][3] and heads[i][1].distance_to(cam.global_position) < (0.25 if heads[i][2] > 0.1 else 0.05):
			note("%s: the camera goes almost inside %s's head" % [where, heads[i][0]])
		for j in range(i + 1, heads.size()):
			if heads[i][2] > 0.1 and heads[j][2] > 0.1 and heads[i][1].distance_to(heads[j][1]) < 0.18:
				note("%s: %s and %s pass through each other (heads together)" % [where, heads[i][0], heads[j][0]])
	var screen := get_viewport().get_visible_rect()
	var words: Array = scene.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and l.text.strip_edges().length() > 2 and l.modulate.a > 0.2)
	for l in words:
		if l.text.length() > 200:
			note("%s: a line on screen is very long (%d letters): %s..." % [where, l.text.length(), l.text.left(60)], "long " + l.text.left(40))
		if not screen.grow(2.0).encloses(_letters(l)):
			note("%s: words run off the screen: %s" % [where, l.text.left(60)], "off " + l.text.left(30))
	for i in words.size():
		for j in range(i + 1, words.size()):
			if _letters(words[i]).grow(-3.0).intersects(_letters(words[j]).grow(-3.0)):
				note("%s: words overlap: '%s' and '%s'" % [where, words[i].text.left(40), words[j].text.left(40)], "over " + words[i].text.left(20) + words[j].text.left(20))

func _process(dt: float) -> void:
	_look_around(dt)
	_since += dt
	game_time += dt
	if _watching:      # with --fixed-fps Godot ignores max_fps, so the pace is kept by waiting for the clock
		var early := game_time * 1000.0 / 2.0 - (Time.get_ticks_msec() - _started)
		if early > 1.0:
			OS.delay_msec(mini(int(early), 100))
	for id in _tasks.duplicate():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tasks.erase(id)
	for k in _keeps.duplicate():
		if frame > k.to + 4:
			_copy(k)
			_keeps.erase(k)

func _drawn() -> void:
	_moments()
	if interval <= 0.0 or _since < interval * 0.999:
		return
	_since = fmod(_since, interval) if _since < interval * 2.0 else 0.0
	_save(get_viewport().get_texture().get_image(), "%s/%06d.jpg" % [FILM, frame], true)
	frame += 1

func _copy(k: Dictionary) -> void:
	for i in range(k.from, mini(k.to + 1, frame)):
		var from := "%s/%06d.jpg" % [FILM, i]
		if FileAccess.file_exists(from):
			DirAccess.copy_absolute(from, "%s/film_%06d.jpg" % [k.dir, i])

func _exit_tree() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	for k in _keeps:
		_copy(k)
	if frame:
		print("FILM: %d photos in shots/film/run/, %.1f game-seconds at %.1f times real speed" % [frame, game_time, speed_up()])
