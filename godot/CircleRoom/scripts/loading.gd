extends CanvasLayer
## The screen you see while a room loads (autoload "Loading"), instead of black. Slot.change_scene goes through here.
## The room's file and its big models load on another thread first, so the little flame keeps moving; the last part,
## when the room puts itself together, holds still for a moment. The very first launch shows art/loading.png.

const MODELS := {
	"main": ["CircleRoom", "Elenwe", "Juniper", "BedLinen"],
	"bath": ["LanternBath", "LBTake", "PipeSet"],
}
const NAMES := {"main": "the circle room", "bath": "the Lantern Bath", "observatory": "the observatory", "potion-lab": "the potion lab",
	"greenhouse": "the greenhouse", "garden": "the garden", "library": "the library"}

var showing := false
var shown_for := ""          # the last room it covered (the self-check reads it)
var back := ColorRect.new()
var flame := ColorRect.new()
var words := Label.new()
var _t := 0.0
var _kept := []              # holds the loaded models until the room has taken them

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	back.color = Color(0.085, 0.06, 0.045)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_top = 70
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 24)
	words.add_theme_color_override("font_color", Color(0.94, 0.86, 0.72))
	back.add_child(words)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item; uniform float t; void fragment() { vec2 p = (UV - vec2(0.5, 0.62)) * vec2(2.0, 1.5); p.x += 0.12 * sin(t * 5.0 + UV.y * 6.0) * (0.62 - UV.y); float w = 0.34 * smoothstep(-0.95, 0.15, p.y) * (1.0 - smoothstep(0.1, 0.5, p.y)); float a = 1.0 - smoothstep(w * 0.45, w + 0.02, abs(p.x)); COLOR = vec4(mix(vec3(1.0, 0.5, 0.12), vec3(1.0, 0.88, 0.5), a), a * step(0.01, w)); }"
	flame.material = m
	flame.set_anchors_preset(Control.PRESET_CENTER)
	flame.offset_left = -30
	flame.offset_right = 30
	flame.offset_top = -70
	flame.offset_bottom = 20
	back.add_child(flame)
	visible = false

func _process(dt: float) -> void:
	if visible:
		_t += dt
		(flame.material as ShaderMaterial).set_shader_parameter("t", _t)

func go(path: String) -> void:
	if showing:
		return
	showing = true
	var id := path.get_file().get_basename()
	shown_for = id
	words.text = "On the way to %s..." % NAMES.get(id, "the next room")
	back.modulate.a = 1.0
	visible = true
	var tree := get_tree()
	await tree.process_frame
	await tree.process_frame      # it is on screen now
	tree.paused = true            # nothing can be touched in the room you are leaving
	var wanted := [path]
	for m in MODELS.get(id, [id] if path.contains("/wings/") else []):
		var file := "res://model/%s%s.glb" % ["wings/" if path.contains("/wings/") else "", m]
		if ResourceLoader.exists(file):
			wanted.append(file)
	for w in wanted:
		ResourceLoader.load_threaded_request(w)
	for w in wanted:
		while ResourceLoader.load_threaded_get_status(w) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		_kept.append(ResourceLoader.load_threaded_get(w))
	tree.paused = false
	var scene: PackedScene = _kept[0]
	if scene == null:
		push_error("loading: could not load " + path)
	else:
		tree.change_scene_to_packed(scene)
		for i in 4:
			await tree.process_frame
	_kept.clear()
	var fade := create_tween()
	fade.tween_property(back, "modulate:a", 0.0, 0.35)
	await fade.finished
	visible = false
	showing = false
