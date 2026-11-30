extends Node
## Debug only (autoload "DebugFilm"). While a self-check runs, or in the debug grid, the game buzzes through as fast as
## the machine allows and the whole window is photographed at even steps of game time, into shots/film/run/. The real
## time between photos is the step divided by how fast the game is running. A normal game is left alone.
##   godot --fixed-fps 30 --path . res://scenes/grid.tscn      each step is 1/15 game-second (1/30 at twice speed, -- --speed=)
##   (without --fixed-fps game time runs 3 times faster, -- --speed= to change, and slow frames can skip some steps)
##   -- --photos=0.1  game seconds between photos (0 turns them off)
## Contact sheets of a film: python scripts/godot/film_sheet.py

var FILM := "res://shots/film/scan" if "--scan" in OS.get_cmdline_user_args() else "res://shots/film/run"
const BEFORE := 3.0       # game seconds of film kept in a failure's folder from before it, and after it
const AFTER := 2.0

var max_step := 0.05      # the longest step per frame the walking and the rituals accept
var interval := 0.0
var frame := 0            # photos taken so far
var game_time := 0.0
var _started := 0
var _filming := false
var _since := 0.0
var _keeps := []          # {"dir", "from", "to"}: film frames to copy into a failure's folder once they exist
var _tasks: Array[int] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	for a in OS.get_cmdline_user_args():
		if a.ends_with("test"):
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
	Engine.time_scale = speed
	Engine.max_fps = 0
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

func _process(dt: float) -> void:
	_since += dt
	game_time += dt
	for id in _tasks.duplicate():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tasks.erase(id)
	for k in _keeps.duplicate():
		if frame > k.to + 4:
			_copy(k)
			_keeps.erase(k)

func _drawn() -> void:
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
