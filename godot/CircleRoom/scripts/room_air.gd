extends Node
## The air of each room, from the recordings in assets/audio: the sea under the tower and now and then a rafter, an owl or
## the foghorn in the circle room, a soft wash of rain over the bath, and your footsteps on the circle room's floor.
## (Rain on the roof and windows, the fires and the clock are the rooms' own, in room.gd and bath_sound.gd.)

const STRIDE := 0.72
const RUN_STRIDE := 1.1
const NOW_AND_THEN := ["beam_creak_1", "beam_creak_2", "owl_hoot_distant", "foghorn_distant"]

var room: Node
var beds := []
var step := AudioStreamPlayer.new()
var gone := 0.0
var last := Vector2()
var steps := 0
var next := 0.0

func _ready() -> void:
	room = get_node("../..")
	var bath: bool = room.get("wash") != null
	var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % ("rain_ambient_drizzle" if bath else "sea_surf_distant"))
	s.loop = true
	beds.append(_play(s, -22.0 if bath else -20.0))
	step.volume_db = -17.0
	step.bus = &"Effects"
	add_child(step)
	if bath:
		set_process(false)
		return
	last = room.player.pos
	next = randf_range(25.0, 60.0)

func _play(s: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	p.play()
	return p

func _process(dt: float) -> void:
	next -= dt
	if next <= 0.0:
		next = randf_range(35.0, 90.0)
		var once := _play(load("res://audio/%s.ogg" % NOW_AND_THEN.pick_random()), -18.0)
		once.finished.connect(once.queue_free)
	var me = room.player
	var moved: float = me.pos.distance_to(last)
	last = me.pos
	if me.occupied() or moved > 0.5:      # a jump, or a scene moving you, is not walking
		return
	gone += moved
	if gone < (RUN_STRIDE if Slot.down(self, KEY_SHIFT) else STRIDE):
		return
	gone = 0.0
	steps += 1
	# the sunken den is laid with rugs, the rest is fir boards
	step.stream = load("res://audio/footstep_%s_%d.ogg" % ["rug" if me.floor_y < -0.1 else "fir", randi_range(1, 4)])
	step.pitch_scale = randf_range(0.94, 1.06)
	step.play()
