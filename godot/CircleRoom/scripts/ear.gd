extends Node
## What stands between you and a sound. A fire round the corner, rain behind a closed wall, a clock in the next bay: when
## something solid is in the way (sight.gd knows the room's solid pieces), the sound is sent through a muffled copy of its
## bus, duller and a little quieter, until you can see where it comes from again. A child of the Settings autoload, which
## hands over every sound that has a place (Settings._route).

const CUTOFF := 950.0      # Hz
const DROP := -3.5         # dB
const EVERY := 0.1         # seconds
const EACH := 4            # sounds looked at each time
const OWN := 0.7           # metres round a sound that are its own (a grate, a clock's case)
const BEHIND := " behind"

var _all: Array[AudioStreamPlayer3D] = []
var _at := 0
var _wait := 0.0
var _hidden := {}          # player -> how many looks in a row something was in the way

func _ready() -> void:
	name = "Ear"
	for n in ["Ambience", "Effects"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, n + BEHIND)
		AudioServer.set_bus_send(i, n)
		AudioServer.set_bus_volume_db(i, DROP)
		var dull := AudioEffectLowPassFilter.new()
		dull.cutoff_hz = CUTOFF
		dull.resonance = 0.35
		AudioServer.add_bus_effect(i, dull)
	set_process(not Slot.testing(self))

func add(p: AudioStreamPlayer3D) -> void:
	_all.append(p)

func _process(dt: float) -> void:
	_wait -= dt
	if _wait > 0.0 or _all.is_empty():
		return
	_wait = EVERY
	var cam := get_viewport().get_camera_3d()
	var scene := get_tree().current_scene
	var me = scene.get("player") if scene != null else null
	var sight = me.get("sight") if me is Object else null
	if cam == null or sight == null or sight.tri == null:
		return
	for k in mini(EACH, _all.size()):
		_at = (_at + 1) % _all.size()
		var p = _all[_at]
		if not is_instance_valid(p) or not p.is_inside_tree():
			_all.remove_at(_at)
			if _all.is_empty():
				return
			continue
		if p.playing:
			var blocked: bool = not sight.clear_line(cam.global_position, p.global_position, OWN)
			_hidden[p] = _hidden.get(p, 0) + 1 if blocked else 0
			muffle(p, _hidden[p] >= 2)
	for p in _hidden.keys():
		if not is_instance_valid(p):
			_hidden.erase(p)

func muffle(p: AudioStreamPlayer3D, on: bool) -> void:
	var own := String(p.bus).trim_suffix(BEHIND)
	if own in ["Ambience", "Effects"]:
		p.bus = own + BEHIND if on else own
