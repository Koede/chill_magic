extends Node3D
## The two leaves of a castle door (castle.gd door_at), hung on hinges: they swing toward you as you go through and close behind
## you where you come in. A door is heavy: it gathers, runs, and settles; shutting, it meets its frame and gives once.

const WIDE := 1.1              # radians the first leaf opens; the second keeps a little back
const GO := 0.45               # seconds from your hand on the ring until you are through

var leaves := []               # [pivot, side]
var beyond: MeshInstance3D     # the dark the other side, seen only past an open leaf
var glow: OmniLight3D
var to := ""                   # the door it leads to, as castle.json writes it
var ref := ""                  # and its own name there
var open := 0.0
var run: Tween

static func all(n: Node) -> Array:
	return n.get_tree().get_nodes_in_group("castle_door").filter(func(d): return d.get_viewport() == n.get_viewport())

## the door you are going through: the one that leads to `to_`, else the one right in front of you
static func leading(n: Node, to_: String) -> Node:
	var cam := n.get_viewport().get_camera_3d()
	var best: Node = null
	var near := 2.8
	for d in all(n):
		if d.to == to_:
			return d
		if cam != null and d.to == "":
			var v: Vector3 = d.global_position + Vector3(0, 1.2, 0) - cam.global_position
			if v.length() < near and (-cam.global_basis.z).dot(v.normalized()) > 0.5:
				near = v.length()
				best = d
	return best

func _ready() -> void:
	add_to_group("castle_door")

func _pose(k: float) -> void:
	open = k
	for l in leaves:
		var mine: float = k if l[1] < 0.0 else maxf(0.0, k * 1.06 - 0.06) * 0.9
		(l[0] as Node3D).rotation.y = l[1] * WIDE * mine
	var ajar := absf(k) > 0.002
	beyond.visible = ajar
	if ajar and glow == null:
		glow = OmniLight3D.new()
		glow.light_color = Color(1.0, 0.76, 0.48)
		glow.omni_range = 2.4
		glow.position = Vector3(0, 1.3, 0.12)
		glow.shadow_enabled = false
		glow.light_specular = 0.0
		add_child(glow)
	if glow != null:
		glow.visible = ajar
		glow.light_energy = 0.7 * clampf(k, 0.0, 1.0)

func _fresh() -> Tween:
	if run != null:
		run.kill()
	run = create_tween()
	return run

## it opens, and `then` is called when you would be through
func pass_through(then: Callable) -> void:
	var t := _fresh()
	t.tween_method(_pose, open, 1.0, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	get_tree().create_timer(GO).timeout.connect(then)

## you have just come in by it: it is on its way shut
func close_behind() -> void:
	_pose(0.75)
	var t := _fresh()
	t.tween_interval(0.35)
	t.tween_method(_pose, 0.75, 0.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_thud)
	t.tween_method(_pose, 0.0, 0.035, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_method(_pose, 0.035, 0.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _thud() -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://audio/wings/foley/wardrobe_door.ogg")
	p.volume_db = -9.0
	p.pitch_scale = 0.72
	p.max_distance = 9.0
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
