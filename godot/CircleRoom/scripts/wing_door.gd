extends Node3D
## The circle room's way to the other rooms: a small arched door up on the gallery. Climb the ladder, look at it,
## press E and pick a room by number. Also the debug flag: godot --path . -- --room=observatory

const ROOMS := [["observatory", "The Observatory"], ["potion-lab", "The Potion Lab"], ["greenhouse", "The Greenhouse"],
	["garden", "The Overgrown Garden"], ["library", "The Library"], ["entrance-hall", "The Entrance Hall"], ["dining-hall", "The Grand Dining Hall"],
	["kitchen", "The Kitchen"], ["laundry", "The Laundry"], ["infirmary", "The Infirmary"], ["headmaster-office", "The Headmaster's Office"],
	["bell-tower", "The Bell Tower"], ["boathouse", "The Boathouse"], ["post-room", "The Post Room"], ["cove-hut", "The Cove Hut"],
	["fountain-court", "The Fountain Court"], ["tree-court", "The Tree Court"], ["apiary-court", "The Apiary Court"], ["cloister-walk", "The Cloister Walk"], ["west-corridor", "The West Corridor"],
	["lantern-alcoves", "The Lantern Alcoves"], ["herb-garth", "The Herb Garth"], ["orchard-court", "The Orchard Court"], ["founders-court", "The Founders' Court"], ["washing-court", "The Washing Court"],
	["sea-terrace", "The Sea Terrace"], ["cliff-garden", "The Cliff Garden"], ["moonwell-pavilion", "The Moonwell Pavilion"]]
const BEARING := 245.0   # round the gallery from the north, away from the ladder

static var jumped := false

var room: Node3D
var at := Vector3()
var rooms := []
var menu := PanelContainer.new()

func setup(r: Node3D) -> void:
	room = r
	for e in ROOMS:
		if ResourceLoader.exists("res://model/wings/%s.glb" % e[0]):
			rooms.append(e)
	for a in Slot.args(self):
		if a.begins_with("--room=") and not jumped:
			jumped = true
			Slot.change_scene.call_deferred(self, "res://scenes/wings/%s.tscn" % a.trim_prefix("--room=").to_lower())
	if rooms.is_empty():
		return
	var d: Dictionary = room.data
	var a := deg_to_rad(BEARING)
	var out := Vector3(sin(a), 0, -cos(a))
	position = Vector3(d.centre[0], 2.34, d.centre[2]) + out * (float(d.radius) - 0.16)
	rotation.y = -a
	at = position + Vector3(0, 1.05, 0)
	_build()
	_menu()
	if Slot.has(self, "--doortest"):
		add_child(load("res://scripts/wing_door_check.gd").new())

func _part(mesh: Mesh, colour: Color, p: Vector3, glow := 0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = 0.7
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = colour
		m.emission_energy_multiplier = glow
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.position = p
	add_child(i)

func _box(w: float, h: float, t: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(w, h, t)
	return b

# local +z points into the room
func _build() -> void:
	var oak := Color(0.30, 0.19, 0.10)
	var brass := Color(0.72, 0.55, 0.24)
	var arch := CylinderMesh.new()
	arch.top_radius = 0.4
	arch.bottom_radius = 0.4
	arch.height = 0.05
	_part(_box(0.8, 1.35, 0.05), oak, Vector3(0, 0.675, 0))
	_part(arch, oak, Vector3(0, 1.35, 0))
	get_child(-1).rotation.x = PI / 2
	for x in [-0.45, 0.45]:
		_part(_box(0.09, 1.4, 0.08), Color(0.45, 0.42, 0.36), Vector3(x, 0.7, 0))
	for y in [0.35, 1.15]:
		_part(_box(0.74, 0.05, 0.02), Color(0.12, 0.12, 0.13), Vector3(0, y, 0.035))
	var knob := SphereMesh.new()
	knob.radius = 0.035
	knob.height = 0.07
	_part(knob, brass, Vector3(0.25, 0.85, 0.06), 0.4)
	var sign_ := Label3D.new()
	sign_.text = "to the other rooms"
	sign_.font_size = 40
	sign_.pixel_size = 0.0018
	sign_.modulate = Color(0.95, 0.84, 0.6)
	sign_.position = Vector3(0, 1.45, 0.05)
	add_child(sign_)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 0.5
	lamp.omni_range = 1.4
	lamp.position = Vector3(0, 1.75, 0.35)
	add_child(lamp)

func _menu() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var card := StyleBoxFlat.new()
	card.bg_color = Color(0.1, 0.07, 0.04, 0.9)
	card.set_corner_radius_all(12)
	card.set_content_margin_all(22)
	menu.add_theme_stylebox_override("panel", card)
	var text := Label.new()
	var lines := "The tower stair goes to:\n"
	for i in rooms.size():
		lines += "\n%d   %s" % [i + 1, rooms[i][1]]
	text.text = lines + "\n\nEsc   stay here"
	text.add_theme_font_size_override("font_size", 22)
	text.add_theme_color_override("font_color", Color(0.95, 0.91, 0.81))
	menu.add_child(text)
	layer.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu.visible = false

## are you on the gallery, looking at the door?
func facing(me: Camera3D) -> bool:
	if rooms.is_empty():
		return false
	var to := at - me.position
	return to.length() < 1.9 and (-me.global_basis.z).dot(to.normalized()) > 0.8

func open() -> void:
	menu.visible = true

func _input(e: InputEvent) -> void:
	if not menu.visible or not e is InputEventKey:
		return
	if not e.pressed or e.echo:
		return
	var k: int = e.physical_keycode
	var n := k - KEY_1
	if n >= 0 and n < rooms.size():
		get_viewport().set_input_as_handled()
		menu.visible = false
		Slot.change_scene(self, "res://scenes/wings/%s.tscn" % rooms[n][0])
	elif k in [KEY_ESCAPE, KEY_E, KEY_ENTER]:
		get_viewport().set_input_as_handled()
		menu.visible = false

func _process(_dt: float) -> void:
	# walking away shuts it
	if menu.visible and room.player.position.distance_to(at) > 2.4:
		menu.visible = false
