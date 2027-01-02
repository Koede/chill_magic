class_name Slot
## One running copy of the game. Normally that is the whole program. In the debug grid (scenes/grid.tscn) there are four,
## each in its own SubViewport with its own flags, keys and scene, so the self-checks can run side by side.
## Scripts ask here instead of Input, OS or the scene tree for anything the four copies must not share.

static func _vp(n: Node) -> Viewport:
	return n.get_viewport()

static func grid(n: Node) -> bool:
	return _vp(n).has_meta("slot")

static func args(n: Node) -> PackedStringArray:
	var vp := _vp(n)
	return vp.get_meta("args") if vp.has_meta("args") else OS.get_cmdline_user_args()

static func has(n: Node, flag: String) -> bool:
	return flag in args(n)

# true while any self-check is running here: your saved memory is then left alone
static func testing(n: Node) -> bool:
	for a in OS.get_cmdline_args():
		if a.ends_with("grid.tscn"):
			return true
	for a in args(n):
		if a.ends_with("test"):
			return true
	return grid(n)

static func down(n: Node, key: Key) -> bool:
	var vp := _vp(n)
	if vp.has_meta("menu"):
		return false
	if vp.has_meta("slot"):
		return vp.get_meta("keys").has(key)
	var at: int = Settings.key_at(key)      # the key you have given this one's work to (settings_menu.gd)
	return Input.is_physical_key_pressed(at) or (at != key and sent.has(key))

static var sent := {}      # keys the controller is holding

# the settings screen is up: the room hears no held keys
static func hold(n: Node, on: bool) -> void:
	if on:
		_vp(n).set_meta("menu", true)
	else:
		_vp(n).remove_meta("menu")

# a key pressed by a self-check or the controller, or a controller event from a self-check
static func send(n: Node, e: InputEvent) -> void:
	var vp := _vp(n)
	if not vp.has_meta("slot"):
		if e is InputEventKey and e.pressed and e.has_meta("pad"):
			sent[e.physical_keycode] = true
		elif e is InputEventKey:
			sent.erase(e.physical_keycode)
		Input.parse_input_event(e)
		return
	if e is InputEventKey:
		var keys: Dictionary = vp.get_meta("keys")
		if e.pressed:
			keys[e.physical_keycode] = true
		else:
			keys.erase(e.physical_keycode)
	vp.push_input(e)

## A click that lands while the cursor is already captured (or in a test) is a use; the click that takes the cursor back is not.
static func click_live(n: Node) -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or testing(n)

static func mouse(n: Node, mode: Input.MouseMode) -> void:
	if not testing(n):      # a test never takes your cursor
		Input.mouse_mode = mode

## Words, dots and cards on the screen must not eat the mouse: a Control under the captured cursor swallows the motion
## before the room hears it, and the look goes dead. Every plain Control under `n` lets the mouse through.
static func ignore_mouse(n: Node) -> void:
	if n is Control and not (n is BaseButton or n is LineEdit or n is Slider or n is OptionButton):
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		ignore_mouse(c)

## Plain Controls still in the way of the mouse look under `n`, as paths.
static func mouse_eaters(n: Node, found: Array = []) -> Array:
	if n is Control and n.mouse_filter != Control.MOUSE_FILTER_IGNORE and not (n is BaseButton or n is LineEdit or n is Slider or n is OptionButton):
		found.append(str(n.get_path()))
	for c in n.get_children():
		mouse_eaters(c, found)
	return found

static func change_scene(n: Node, path: String) -> void:
	var vp := _vp(n)
	if vp.has_meta("slot"):
		vp.get_meta("host").swap.call_deferred(vp, path)
	else:
		Loading.go(path)

# leave the game from inside it
static func quit(n: Node) -> void:
	if grid(n):
		finish(n, 0)
	else:
		n.get_tree().quit()

# a self-check found something wrong: photograph it (the whole grid, when there is one)
static func issue(n: Node, what: String) -> void:
	var vp := _vp(n)
	if vp.has_meta("slot"):
		vp.get_meta("host").issue(vp, what)
	else:
		DirAccess.make_dir_recursive_absolute("res://shots/issues")
		DebugFilm.photo(vp, "res://shots/issues/%s.png" % what.validate_filename().left(60).replace(" ", "_"))

# one assertion of a self-check: counted in the grid's tallies, photographed if it failed
static func result(n: Node, what: String, good: bool) -> void:
	var vp := _vp(n)
	if vp.has_meta("slot"):
		vp.get_meta("host").result(vp, what, good)
	elif not good:
		DebugFilm.moment("FAIL " + what)
		issue(n, what)

# a self-check is done
static func finish(n: Node, failures: int) -> void:
	var vp := _vp(n)
	if vp.has_meta("slot"):
		vp.get_meta("host").done(vp, failures)
	else:
		n.get_tree().quit(1 if failures else 0)
