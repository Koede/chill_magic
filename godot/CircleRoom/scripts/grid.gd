extends Control
## Debug only: four copies of the game in a letterboxed 2 x 2 grid, each running a different self-check at the same time.
##   godot --path . res://scenes/grid.tscn
##   godot --path . res://scenes/grid.tscn -- --grid=test,bedtest,moretest,pipetest [--stay]
## Names: test, bedtest, moretest (circle room); bathtest, bath-test, pipetest (bath). "room" and "bath" just open the room.
## Quits when all four are done, with a failing exit code if any check failed (--stay keeps the window up).

const SIZE := Vector2i(960, 540)
const BATH := ["bathtest", "bath-test", "pipetest", "bath"]

var slots := []
var left := 0
var failures := 0

func _ready() -> void:
	var names := ["test", "bedtest", "pipetest", "bathtest"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--grid="):
			names = Array(a.trim_prefix("--grid=").split(",", false))
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = SIZE * 2
	get_window().move_to_center()
	get_window().title = "Circle Room: debug grid"
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var cells := GridContainer.new()
	cells.columns = 2
	cells.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cells.add_theme_constant_override("h_separation", 4)
	cells.add_theme_constant_override("v_separation", 4)
	add_child(cells)
	for i in mini(4, names.size()):
		var name_: String = names[i]
		var vp := SubViewport.new()
		vp.size = SIZE
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.positional_shadow_atlas_size = 4096
		vp.audio_listener_enable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var flags := PackedStringArray() if name_ in ["room", "bath"] else PackedStringArray(["--" + name_])
		vp.set_meta("slot", i)
		vp.set_meta("host", self)
		vp.set_meta("args", flags)
		vp.set_meta("keys", {})
		add_child(vp)
		var view := TextureRect.new()
		view.texture = vp.get_texture()
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		view.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cells.add_child(view)
		var tag := Label.new()
		tag.text = " %d  %s  running " % [i + 1, name_]
		tag.position = Vector2(6, 4)
		tag.add_theme_font_size_override("font_size", 18)
		tag.add_theme_color_override("font_outline_color", Color.BLACK)
		tag.add_theme_constant_override("outline_size", 6)
		view.add_child(tag)
		slots.append({"vp": vp, "name": name_, "tag": tag, "scene": null, "done": flags.is_empty()})
		if not flags.is_empty():
			left += 1
		swap(vp, "res://scenes/bath.tscn" if name_ in BATH else "res://main.tscn")

func swap(vp: SubViewport, path: String) -> void:
	var s: Dictionary = slots[vp.get_meta("slot")]
	if s.scene != null:
		vp.remove_child(s.scene)
		s.scene.queue_free()
	s.scene = load(path).instantiate()
	vp.add_child(s.scene)

func done(vp: SubViewport, bad: int) -> void:
	var s: Dictionary = slots[vp.get_meta("slot")]
	if s.done:
		return
	s.done = true
	failures += bad
	left -= 1
	s.tag.text = " %d  %s  %s " % [vp.get_meta("slot") + 1, s.name, "passed" if bad == 0 else "%d FAILED" % bad]
	s.tag.add_theme_color_override("font_color", Color(0.5, 1.0, 0.5) if bad == 0 else Color(1.0, 0.4, 0.4))
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	s.scene.process_mode = Node.PROCESS_MODE_DISABLED
	print("GRID %s: %d failures" % [s.name, bad])
	if left == 0:
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_absolute("res://shots")
		get_viewport().get_texture().get_image().save_png("res://shots/grid.png")
		print("GRID DONE, failures: ", failures)
		if not "--stay" in OS.get_cmdline_user_args():
			get_tree().quit(1 if failures else 0)
