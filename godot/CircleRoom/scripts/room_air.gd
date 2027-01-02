extends Node
## The air of each room, from the recordings in assets/audio: the sea under the tower and now and then a rafter, the
## foghorn or (at night) an owl in the circle room, the crackle of its small downstairs fire, a soft wash of rain over the
## bath, each other room's beds (wing.gd AMBIENT, and MORE here) and what is heard there now and then
## (web/shared/rooms.js), each room's echo, your footsteps in the circle room and the bath, and in the other rooms the
## floors chosen by what is under your feet, with gravel, grass, moss, wet stone and brass made here as the web kit makes
## them. (The other steps there are in wing_walk.gd. Rain on the roof and windows, the stove and the clock are the rooms'
## own, in room.gd and bath_sound.gd; how the weather sounds is in sky.gd.)

const NOW_AND_THEN := ["beam_creak_1", "beam_creak_2", "owl_hoot_distant", "foghorn_distant"]
const FADE := 1.0
## room -> [sound, at least and at most so many seconds apart, dB, the moods it is for (none: any)]
const EVENTS := {
	"observatory": [["creak", 25.0, 60.0, -24.0, []], ["gust", 10.0, 30.0, -28.0, []], ["owl", 60.0, 120.0, -26.0, ["night"]], ["foghorn", 70.0, 160.0, -32.0, []]],
	"potion-lab": [["creak", 40.0, 100.0, -30.0, []], ["bubble", 0.4, 1.6, -30.0, ["brewing"]], ["bubble", 3.0, 8.0, -34.0, ["cooling"]], ["clink", 8.0, 22.0, -30.0, []], ["drip", 3.0, 7.0, -30.0, []]],
	"greenhouse": [["drip", 3.0, 9.0, -28.0, []], ["chime", 20.0, 50.0, -32.0, []], ["bird", 30.0, 80.0, -34.0, ["day"]]],
	"garden": [["bird", 3.0, 9.0, -32.0, ["time_dawn", "time_day", "time_golden"]], ["frog", 3.0, 10.0, -32.0, ["time_night", "time_moon"]],
		["chime", 12.0, 30.0, -32.0, ["time_night", "time_moon"]], ["owl", 30.0, 80.0, -24.0, ["time_night", "time_moon"]], ["foghorn", 90.0, 200.0, -34.0, []]],
	"bath": [["bubble", 4.0, 10.0, -32.0, []], ["splash", 25.0, 60.0, -28.0, []], ["creak", 50.0, 120.0, -32.0, []]],
	"entrance-hall": [["chatter", 20.0, 55.0, -30.0, []], ["steps", 12.0, 35.0, -30.0, []], ["thud", 40.0, 100.0, -26.0, []], ["gust", 15.0, 35.0, -24.0, ["storm"]]],
	"dining-hall": [["chatter", 15.0, 40.0, -28.0, []], ["candle", 3.0, 9.0, -28.0, ["drizzle", "rain", "storm"]], ["clink", 4.0, 12.0, -32.0, ["time_day", "time_gold"]],
		["scrape", 25.0, 60.0, -30.0, ["time_day", "time_gold"]], ["creak", 60.0, 140.0, -30.0, []]],
	# the little rooms (5 Dec 2026, scripts/room_polish.gd dressed them)
	"kitchen": [["chatter", 25.0, 60.0, -30.0, []], ["clink", 5.0, 14.0, -30.0, []], ["bubble", 1.5, 5.0, -32.0, []], ["scrape", 20.0, 50.0, -32.0, []], ["creak", 60.0, 140.0, -32.0, []]],
	"laundry": [["drip", 2.0, 6.0, -28.0, []], ["bubble", 2.0, 6.0, -30.0, []], ["splash", 30.0, 70.0, -32.0, []]],
	"infirmary": [["creak", 40.0, 100.0, -32.0, []], ["clink", 20.0, 50.0, -34.0, []], ["bird", 25.0, 60.0, -36.0, []]],
	"headmaster-office": [["creak", 40.0, 90.0, -30.0, []], ["foghorn", 80.0, 180.0, -34.0, []], ["gust", 25.0, 60.0, -32.0, []]],
	"bell-tower": [["gust", 8.0, 22.0, -26.0, []], ["creak", 15.0, 40.0, -26.0, []], ["bird", 10.0, 30.0, -32.0, []], ["owl", 60.0, 120.0, -28.0, []]],
	"boathouse": [["splash", 6.0, 16.0, -28.0, []], ["drip", 3.0, 8.0, -30.0, []], ["creak", 20.0, 50.0, -28.0, []], ["foghorn", 70.0, 160.0, -30.0, []]],
	"post-room": [["creak", 40.0, 100.0, -32.0, []], ["steps", 30.0, 80.0, -32.0, []], ["bird", 20.0, 50.0, -36.0, []]],
	"cove-hut": [["splash", 8.0, 20.0, -30.0, []], ["creak", 25.0, 60.0, -30.0, []], ["gust", 20.0, 45.0, -30.0, []], ["foghorn", 70.0, 160.0, -30.0, []]],
	# the labyrinth (5 Dec 2026)
	"fountain-court": [["splash", 4.0, 10.0, -30.0, []], ["bubble", 1.0, 3.0, -32.0, []], ["bird", 8.0, 22.0, -30.0, ["time_dawn", "time_day", "time_golden"]], ["owl", 70.0, 160.0, -32.0, ["time_night", "time_moon"]]],
	"tree-court": [["bird", 5.0, 14.0, -28.0, ["time_dawn", "time_day", "time_golden"]], ["gust", 25.0, 60.0, -32.0, []], ["owl", 60.0, 140.0, -30.0, ["time_night", "time_moon"]], ["creak", 40.0, 90.0, -34.0, []]],
	"apiary-court": [["bird", 8.0, 20.0, -30.0, ["time_dawn", "time_day", "time_golden"]], ["gust", 30.0, 70.0, -34.0, []], ["chime", 40.0, 90.0, -36.0, []]],
	"herb-garth": [["bird", 6.0, 16.0, -30.0, ["time_dawn", "time_day", "time_golden"]], ["drip", 8.0, 20.0, -32.0, []], ["clink", 40.0, 100.0, -34.0, []], ["frog", 30.0, 80.0, -34.0, ["time_night", "time_moon"]]],
	"orchard-court": [["bird", 5.0, 14.0, -28.0, ["time_dawn", "time_day", "time_golden"]], ["clink", 30.0, 70.0, -34.0, []], ["thud", 40.0, 100.0, -34.0, []], ["owl", 70.0, 160.0, -30.0, ["time_night", "time_moon"]]],
	"founders-court": [["bird", 6.0, 16.0, -30.0, ["time_dawn", "time_day", "time_golden"]], ["steps", 40.0, 100.0, -34.0, []], ["owl", 60.0, 140.0, -30.0, ["time_night", "time_moon"]], ["chime", 60.0, 140.0, -36.0, []]],
	"washing-court": [["drip", 3.0, 9.0, -30.0, []], ["splash", 20.0, 50.0, -32.0, []], ["bird", 8.0, 22.0, -30.0, ["time_dawn", "time_day", "time_golden"]], ["gust", 20.0, 50.0, -32.0, []]],
	"sea-terrace": [["bird", 4.0, 12.0, -26.0, ["time_dawn", "time_day", "time_golden"]], ["gust", 10.0, 30.0, -28.0, []], ["foghorn", 60.0, 140.0, -28.0, []], ["chime", 40.0, 100.0, -34.0, []]],
	"corvain": [["bird", 3.0, 9.0, -24.0, ["time_dawn", "time_day", "time_golden"]], ["gust", 10.0, 26.0, -28.0, []], ["foghorn", 50.0, 120.0, -26.0, []], ["chime", 25.0, 70.0, -32.0, []]],
	"cliff-garden": [["bird", 4.0, 12.0, -26.0, ["time_dawn", "time_day", "time_golden"]], ["gust", 8.0, 24.0, -26.0, []], ["foghorn", 70.0, 160.0, -28.0, []]],
	"moonwell-pavilion": [["chime", 12.0, 30.0, -32.0, []], ["bubble", 3.0, 9.0, -34.0, []], ["owl", 30.0, 80.0, -30.0, []], ["gust", 25.0, 60.0, -32.0, []]],
	"cloister-walk": [["steps", 30.0, 80.0, -32.0, []], ["candle", 20.0, 50.0, -34.0, []], ["bird", 20.0, 50.0, -36.0, []]],
	"west-corridor": [["creak", 30.0, 80.0, -32.0, []], ["steps", 40.0, 100.0, -32.0, []], ["gust", 30.0, 70.0, -34.0, []]],
	"lantern-alcoves": [["candle", 10.0, 30.0, -32.0, []], ["creak", 40.0, 100.0, -34.0, []], ["scrape", 60.0, 140.0, -36.0, []]],
	# the grand halls and the rooms that had none (19 Dec 2026): who is about, far off; the drip and the draught of the deep ones
	"library": [["creak", 30.0, 80.0, -32.0, []], ["chatter", 40.0, 100.0, -33.0, []], ["steps", 40.0, 110.0, -32.0, []]],
	"portrait-hall": [["steps", 15.0, 40.0, -28.0, []], ["chatter", 25.0, 60.0, -30.0, []], ["thud", 50.0, 120.0, -28.0, []], ["creak", 40.0, 90.0, -30.0, []]],
	"east-hall": [["steps", 15.0, 40.0, -28.0, []], ["chatter", 30.0, 70.0, -30.0, []], ["gust", 20.0, 50.0, -30.0, []], ["thud", 60.0, 140.0, -28.0, []]],
	"pillar-hall": [["drip", 3.0, 8.0, -26.0, []], ["steps", 20.0, 50.0, -30.0, []], ["creak", 40.0, 90.0, -30.0, []], ["thud", 60.0, 140.0, -28.0, []]],
	"hall-of-hours": [["chime", 18.0, 40.0, -30.0, []], ["creak", 20.0, 50.0, -30.0, []], ["thud", 45.0, 110.0, -30.0, []]],
	"candle-alcove": [["candle", 6.0, 16.0, -30.0, []], ["creak", 40.0, 100.0, -34.0, []]],
	"lamp-alcove": [["candle", 6.0, 16.0, -30.0, []], ["creak", 40.0, 100.0, -34.0, []]],
	"undercroft": [["drip", 3.0, 9.0, -28.0, []], ["creak", 30.0, 80.0, -32.0, []], ["thud", 60.0, 140.0, -30.0, []]],
	"whispering-passage": [["creak", 25.0, 60.0, -32.0, []], ["steps", 40.0, 100.0, -34.0, []], ["chatter", 40.0, 90.0, -34.0, []]],
	"drip-passage": [["drip", 1.5, 5.0, -26.0, []], ["splash", 30.0, 80.0, -32.0, []]],
	"bell-gallery": [["gust", 8.0, 22.0, -28.0, []], ["creak", 15.0, 40.0, -28.0, []], ["bird", 12.0, 35.0, -32.0, []]],
	"gull-turret": [["gust", 6.0, 18.0, -26.0, []], ["bird", 6.0, 18.0, -28.0, []], ["foghorn", 70.0, 160.0, -30.0, []]],
	"owl-loft": [["owl", 25.0, 70.0, -26.0, []], ["gust", 15.0, 40.0, -30.0, []], ["creak", 25.0, 60.0, -30.0, []]],
	"crooked-stair": [["creak", 10.0, 30.0, -28.0, []], ["steps", 30.0, 80.0, -32.0, []]],
	"clerestory-walk": [["gust", 10.0, 30.0, -30.0, []], ["bird", 12.0, 35.0, -32.0, []], ["drip", 8.0, 20.0, -32.0, []]],
	"cartographers-room": [["scrape", 25.0, 60.0, -32.0, []], ["creak", 40.0, 90.0, -32.0, []], ["candle", 15.0, 40.0, -34.0, []]],
	"common-room": [["chatter", 20.0, 50.0, -29.0, []], ["candle", 6.0, 15.0, -30.0, []], ["clink", 15.0, 40.0, -32.0, []], ["creak", 40.0, 100.0, -32.0, []]],
	"lecture-hall": [["chatter", 25.0, 60.0, -30.0, []], ["scrape", 30.0, 70.0, -32.0, []], ["steps", 40.0, 100.0, -32.0, []]],
	"spell-gallery": [["chime", 15.0, 40.0, -30.0, []], ["gust", 20.0, 50.0, -32.0, []], ["creak", 40.0, 100.0, -32.0, []]],
	"scriptorium": [["scrape", 20.0, 50.0, -32.0, []], ["creak", 40.0, 100.0, -32.0, []], ["candle", 10.0, 30.0, -34.0, []]],
	"bindery": [["scrape", 15.0, 40.0, -32.0, []], ["creak", 40.0, 100.0, -32.0, []], ["candle", 8.0, 25.0, -34.0, []]],
	"deep-stacks": [["creak", 25.0, 70.0, -32.0, []], ["steps", 30.0, 80.0, -32.0, []], ["drip", 8.0, 25.0, -34.0, []]],
	"library-balcony": [["steps", 30.0, 80.0, -32.0, []], ["creak", 30.0, 80.0, -32.0, []], ["gust", 15.0, 40.0, -30.0, []]],
	"library-restricted": [["creak", 30.0, 80.0, -32.0, []], ["candle", 12.0, 35.0, -34.0, []]],
	"wine-cellar": [["drip", 3.0, 9.0, -28.0, []], ["creak", 30.0, 80.0, -32.0, []], ["clink", 30.0, 80.0, -34.0, []]],
	"dungeon-archive": [["drip", 4.0, 12.0, -28.0, []], ["creak", 30.0, 80.0, -32.0, []]],
	"catacomb": [["drip", 2.0, 7.0, -26.0, []], ["gust", 20.0, 50.0, -30.0, []], ["thud", 60.0, 140.0, -30.0, []]],
	"tide-cistern": [["drip", 1.5, 5.0, -26.0, []], ["splash", 8.0, 22.0, -28.0, []], ["bubble", 6.0, 16.0, -32.0, []]],
	"rain-room": [["drip", 2.0, 6.0, -28.0, []], ["gust", 15.0, 40.0, -32.0, []]],
	"attic": [["creak", 12.0, 35.0, -26.0, []], ["gust", 8.0, 24.0, -28.0, []], ["bird", 30.0, 80.0, -34.0, []]],
	"headmaster": [["creak", 40.0, 90.0, -30.0, []], ["foghorn", 80.0, 180.0, -34.0, []]],
}
const FILES := {"creak": "res://audio/beam_creak_1.ogg", "foghorn": "res://audio/foghorn_distant.ogg", "owl": "res://audio/owl_hoot_distant.ogg", "clink": "res://audio/cup_clink_1.ogg"}
## loops a room has besides its recordings in wing.gd: the orrery's clockwork, the hall's long-case clock, the lab's hum
const MORE := {"observatory": [["res://audio/wings/castle/clock_tick.ogg", -26.0]], "entrance-hall": [["res://audio/wings/castle/clock_tick.ogg", -24.0]],
	"potion-lab": [["made:hum82", -34.0]], "bell-tower": [["res://audio/wings/castle/clock_tick.ogg", -18.0]],
	"headmaster-office": [["res://audio/wings/castle/clock_tick.ogg", -28.0]], "kitchen": [["res://audio/wings/castle/clock_tick.ogg", -30.0]]}
## where a room's fire burns (web coordinates: the observatory's stove stands at polar(36, 3.5), the lab's furnace at .1, .15):
## its crackle swells as you walk up to it and thins as you cross the room, as the library's does (wing_library.gd)
const FIRE_AT := {"observatory": Vector2(2.057, -2.832), "potion-lab": Vector2(0.1, 0.15)}
## web/shared/rooms.js REVERBS, put on your steps and the small sounds (the Effects bus): [room size, damping, wet, predelay ms]
const ECHOES := {"snug": [0.25, 0.6, 0.05, 12.0], "room": [0.4, 0.55, 0.07, 18.0], "stone": [0.55, 0.5, 0.1, 22.0], "hall": [0.75, 0.5, 0.13, 35.0],
	"atrium": [0.82, 0.58, 0.13, 45.0], "glass": [0.5, 0.2, 0.09, 18.0], "outdoors": [0.15, 0.5, 0.025, 25.0],
	# the grand halls (portrait, east, pillars, hours): a long tail and a late first answer from the far wall; the cellars: wet stone and long
	"great": [0.9, 0.42, 0.18, 55.0], "cave": [0.88, 0.3, 0.2, 40.0]}
const ECHO_OF := {"circle": "snug", "hallway": "stone", "bath": "room", "observatory": "stone", "potion-lab": "stone", "greenhouse": "glass",
	"garden": "outdoors", "library": "atrium", "entrance-hall": "hall", "dining-hall": "hall",
	"kitchen": "room", "laundry": "stone", "infirmary": "room", "headmaster-office": "room", "bell-tower": "stone", "boathouse": "room", "post-room": "room",
	"cove-hut": "snug", "cloister-walk": "stone", "west-corridor": "stone", "lantern-alcoves": "stone", "fountain-court": "outdoors", "tree-court": "outdoors",
	"apiary-court": "outdoors", "herb-garth": "outdoors", "orchard-court": "outdoors", "founders-court": "outdoors", "washing-court": "outdoors",
	"sea-terrace": "outdoors", "corvain": "outdoors", "cliff-garden": "outdoors", "moonwell-pavilion": "outdoors",
	"portrait-hall": "great", "candle-alcove": "stone", "east-hall": "great", "lamp-alcove": "stone", "undercroft": "stone",
	"whispering-passage": "snug", "hall-of-hours": "great", "cartographers-room": "room", "crooked-stair": "stone", "clerestory-walk": "snug", "owl-loft": "snug", "bell-gallery": "hall", "gull-turret": "snug", "pillar-hall": "great", "drip-passage": "snug", "copyists-chute": "snug", "trimmers-cell": "snug", "cartographers-closet": "snug", "ringers-nook": "snug", "green-room": "snug",
	"headmaster": "room", "elenwes-room": "room", "common-room": "room", "rain-room": "glass", "wine-cellar": "cave", "dungeon-archive": "stone", "catacomb": "cave",
	"tide-cistern": "cave", "deep-stacks": "atrium", "bindery": "room", "lecture-hall": "hall", "spell-gallery": "hall", "scriptorium": "room", "library-balcony": "atrium",
	"library-restricted": "room", "charms": "room", "attic": "snug", "study": "room",
	"tune-barrel": "snug", "adjourned-game": "room", "playhouse": "room", "vine-house": "glass", "cove-lamp": "snug", "seal-slip": "snug", "tube-exchange": "stone",
	"hour-bay": "snug", "weather-bellows": "snug"}
## web/shared/sfx-synth.js SURFACES without a recording: [thump Hz, body filter, Hz, Q, body decay, how loud it is played]
const SURFACES := {"gravel": [85.0, "bandpass", 1800.0, 0.6, 0.08, -15.0], "grass": [70.0, "lowpass", 600.0, 0.7, 0.08, -18.0],
	"moss": [65.0, "lowpass", 700.0, 0.7, 0.12, -18.0], "metal": [110.0, "bandpass", 2500.0, 0.8, 0.03, -18.0]}
## the garden's paths (web/courtyards/garden.js): [width, points]; the pond's middle and the gazebo's
const GRAVEL := [[1.7, [Vector2(26.4, 9), Vector2(23, 9.1), Vector2(20.6, 9.1), Vector2(19.1, 9)]],
	[1.5, [Vector2(10.9, 9), Vector2(8.6, 8.7), Vector2(6, 8.1), Vector2(3, 7.7), Vector2(0.5, 7.5)]],
	[1.2, [Vector2(13.4, 3.5), Vector2(12, 6.2), Vector2(10.8, 8.2)]], [1.3, [Vector2(20.2, 9.1), Vector2(20.8, 11), Vector2(21, 12.6)]],
	[1.1, [Vector2(21, 6.4), Vector2(20.6, 8), Vector2(20.2, 9.1)]]]
const MOSS := [[0.6, [Vector2(10.2, 9.6), Vector2(9.6, 11.3), Vector2(8.9, 12.6), Vector2(8.4, 14)]]]
const POND := Vector2(15, 9)
const GAZEBO := Vector2(4.6, 14.2)
const NEST := Vector2(-1.0, 1.5)           # the observatory's round rug under the cushions (web/towers/observatory.js)

static var made := {}      # sound -> AudioStreamWAV, kept between rooms

var room: Node
var beds := []             # the loops: [player, path]
var step := AudioStreamPlayer.new()
var foot := 0.0
var last := Vector2()
var steps := 0
var next := 0.0
var id := ""
var due := []              # seconds to each of the room's EVENTS
var heard := {}            # sound -> how often (for the check)
var fire_db := {}                    # a fire bed's player -> its level at two metres, which the fire's distance works from
var hearth: AudioStreamPlayer3D      # the downstairs fire's crackle (only with the kitchen upstairs)
var under := ""                      # the floor your last step fell on, where it was chosen here
var water := AudioStreamPlayer.new() # what goes over a step on wet stone
var moss: AudioStreamPlayer          # the garden's humming moss, by night
var echo := AudioEffectReverb.new()
var echo_name := ""

func _ready() -> void:
	var wing := room != null
	if not wing:
		room = get_node("../..")
	var bath: bool = room.get("wash") != null
	id = room.id if wing else ("bath" if bath else "circle")
	for e in EVENTS.get(id, []):
		due.append(randf_range(e[1], e[2]))
	step.volume_db = -17.0
	step.bus = &"Effects"
	add_child(step)
	water.volume_db = -17.0
	water.bus = &"Effects"
	add_child(water)
	for s in {"garden": ["gravel", "grass", "moss"], "observatory": ["metal"], "greenhouse": ["splash"], "bath": ["splash"]}.get(id, []):
		for k in 4:      # made as the room loads, not at your first step
			footstep(s, k)
	_echo(ECHO_OF.get(id, "room"), _size())
	if id == "garden":
		moss = AudioStreamPlayer.new()
		moss.stream = stream("hum196")
		moss.volume_db = -60.0
		moss.bus = &"Ambience"
		add_child(moss)
		moss.play(Settings.clock_at(moss.stream))
	if not wing:
		bed([["res://audio/%s.ogg" % ("rain_ambient_drizzle" if bath else "sea_surf_distant"), -22.0 if bath else -20.0]], 0.0)
		last = room.pos if bath else room.player.pos
	if id != "circle":
		return
	next = randf_range(25.0, 60.0)
	_hearth.call_deferred()      # once the room is built: made sooner, it would be carried upstairs with the old bay

# one echo on your steps and the small sounds, that of where you are; it goes when the room does
func _echo(kind: String, size := Vector3.ZERO) -> void:
	if kind == echo_name:
		return
	echo_name = kind
	var e: Array = sized(ECHOES[kind], size)
	echo.room_size = e[0]
	echo.damping = e[1]
	echo.wet = e[2]
	echo.dry = 1.0 - e[2]
	echo.predelay_msec = e[3]
	echo.hipass = 0.1
	if echo.resource_name != "":
		return
	echo.resource_name = "room echo"
	var bus := AudioServer.get_bus_index(&"Effects")
	_no_echo(bus)
	AudioServer.add_bus_effect(bus, echo)

## the room's real size in metres (wide, high, deep) from the castle plan; zero for the circle room and the bath, which are not in it
func _size() -> Vector3:
	var r: Array = load("res://scripts/castle.gd").room(id).get("size", [])
	return Vector3(float(r[0]), float(r[1]), float(r[2])) if r.size() == 3 else Vector3.ZERO

## an echo [room size, damping, wet, predelay ms] grown or shrunk for the air in a room of this size: a 22 m hall with a 7 m
## ceiling rings longer, a little wetter and answers later (the far wall is further) than a 6 m alcove with the same walls.
## 200 cubic metres (and 14 m from floor to far wall and ceiling) is what the presets were chosen for; no size (zero) leaves the preset as it is.
static func sized(e: Array, size: Vector3) -> Array:
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		return e
	var k := clampf(pow(size.x * size.y * size.z / 200.0, 0.3), 0.75, 1.5)
	var far := maxf(size.x, size.z)
	return [e[0] * k if k < 1.0 else lerpf(e[0], 0.98, clampf((k - 1.0) * 1.2, 0.0, 1.0)), e[1], clampf(e[2] * pow(k, 0.5), 0.0, 0.35), clampf(e[3] * (size.y + far) / 14.0, 8.0, 90.0)]

func _no_echo(bus: int) -> void:
	for k in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(bus, k).resource_name == "room echo":
			AudioServer.remove_bus_effect(bus, k)

func _exit_tree() -> void:
	var bus := AudioServer.get_bus_index(&"Effects")
	for k in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(bus, k) == echo:      # the next room's may be there already
			AudioServer.remove_bus_effect(bus, k)

# the small fireplace raised on the old bay's sill (bubble_kitchen.gd _downstairs): quieter than the stove
func _hearth() -> void:
	var kitchen = load("res://scripts/bubble_kitchen.gd")
	if not kitchen.on(room):
		return
	var s: AudioStreamOggVorbis = load("res://audio/fire_small.ogg")
	s.loop = true
	hearth = AudioStreamPlayer3D.new()
	hearth.stream = s
	hearth.volume_db = -9.0
	hearth.unit_size = 1.2
	hearth.max_db = -4.0
	hearth.max_distance = 4.0
	hearth.position = kitchen.frame(135.0, kitchen.C) * Vector3(0, 0.62, 2.45)
	room.add_child(hearth)
	hearth.play(fmod(Settings.clock_at(s) + s.get_length() * 0.5, s.get_length()))      # the stove plays the same recording: not in step with it

# the loops that should be heard now: [path, dB] each. One already playing goes on, at its new level; the rest fade.
func bed(want: Array, secs := FADE) -> void:
	want = want + MORE.get(id, [])
	var keep := []
	for b in beds:
		var w: Array = want.filter(func(e): return e[0] == b[1])
		if w.is_empty():
			var t: Tween = b[0].create_tween()
			t.tween_property(b[0], "volume_db", -60.0, secs)
			t.tween_callback(b[0].queue_free)
			fire_db.erase(b[0])
		else:
			if fire_db.has(b[0]):
				fire_db[b[0]] = w[0][1]      # the fire's level follows you in _process, from this (no tween: an empty one is an error)
			else:
				b[0].create_tween().tween_property(b[0], "volume_db", w[0][1], secs)
			keep.append(b)
	beds = keep
	for e in want:
		var own: bool = e[0].begins_with("made:")
		if beds.any(func(b): return b[1] == e[0]) or not (own or ResourceLoader.exists(e[0])):
			continue
		var s: AudioStream = stream(e[0].trim_prefix("made:")) if own else load(e[0])
		var p := AudioStreamPlayer.new()
		if own:
			p.bus = &"Ambience"      # there is no file name for the settings to go by
		else:
			s.loop = true
		p.stream = s
		var by_distance: bool = FIRE_AT.has(id) and not own and (e[0] as String).get_file().begins_with("fire")
		if by_distance:
			fire_db[p] = e[1]      # _process brings it up to the level for where you stand
		p.volume_db = -50.0 if secs > 0.0 or by_distance else e[1]
		add_child(p)
		p.play(Settings.clock_at(s))
		if secs > 0.0 and not by_distance:
			p.create_tween().tween_property(p, "volume_db", e[1], secs)
		beds.append([p, e[0]])

# what may call now and then just now: the owl keeps to the night
func calls() -> Array:
	var sky = room.get_node_or_null("Sky")
	return NOW_AND_THEN.filter(func(n): return n != "owl_hoot_distant" or sky == null or sky.tod == 0)

func once(s: AudioStream, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.bus = &"Ambience"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

# one of a room's now-and-then sounds
func sound(kind: String, db: float) -> void:
	heard[kind] = heard.get(kind, 0) + 1
	if kind == "steps":      # someone crossing a floor far off
		var t := create_tween()
		for i in randi_range(4, 9):
			t.tween_callback(once.bind(load("res://audio/wings/foley/footstep_stone_%d.ogg" % randi_range(1, 5)), db + randf_range(-3.0, 0.0)))
			t.tween_interval(randf_range(0.48, 0.6))
		return
	once(load(FILES[kind]) if FILES.has(kind) else stream("chatter%d" % randi_range(1, 3) if kind == "chatter" else kind), db)

func _process(dt: float) -> void:
	var now: Array = EVENTS.get(id, [])
	var mood: String = room.data.moods[room.mood].id if not now.is_empty() and id != "bath" and room.mood >= 0 and room.mood < room.data.moods.size() else ""
	var rain := ""
	if id == "garden":      # the hour and the weather are two choices there
		mood = room.extra.hour
		rain = room.extra.weather
		moss.volume_db = move_toward(moss.volume_db, -34.0 if mood in ["time_night", "time_moon"] else -60.0, dt * 20.0)
	for i in now.size():
		due[i] -= dt
		if due[i] <= 0.0:
			due[i] = randf_range(now[i][1], now[i][2])
			if (now[i][4].is_empty() or mood in now[i][4]) and not (now[i][0] in ["bird", "chime"] and rain in ["rain_drizzle", "rain_steady", "rain_storm"]):
				sound(now[i][0], now[i][3])
	if FIRE_AT.has(id):
		_fire(dt)
	if id == "circle":
		_echo(ECHO_OF["hallway" if room.player.in_hall() else "circle"])
		next -= dt
		if next <= 0.0:
			next = randf_range(35.0, 90.0)
			once(load("res://audio/%s.ogg" % calls().pick_random()), -18.0)
	if id == "circle" or id == "bath":
		_walk()

## how loud a fire at distance d metres is, against its level at two metres (1.0 there): about twice as loud
## at the grate, and down some 6 dB across the far side of the room
static func fire_gain(d: float) -> float:
	return clampf(2.6 / (1.0 + d * 0.7), 0.1, 2.0)

func _fire(dt: float) -> void:
	var me = room.player
	if me == null:
		return
	var d: float = me.pos.distance_to(FIRE_AT[id])
	for p in fire_db:
		if is_instance_valid(p):
			p.volume_db = lerpf(p.volume_db, fire_db[p] + linear_to_db(fire_gain(d)), minf(1.0, dt * 3.0))

func _walk() -> void:
	var bath := id == "bath"
	var at: Vector2 = room.pos if bath else room.player.pos
	var moved: float = at.distance_to(last)
	last = at
	var held: bool = (room.use.seat != null or room.use.locked or room.wash.on) if bath else room.player.occupied()
	if held or moved > 0.5:      # a jump, or a scene moving you, is not walking
		return
	var gait = room.gait if bath else room.player.gait
	if floorf(gait.phase) == foot:      # the sound is the foot your head dipped for (gait.gd)
		return
	foot = floorf(gait.phase)
	if bath:
		lay("wetstone")
		return
	steps += 1
	# the sunken den is laid with rugs, the rest is fir boards, and so is the hallway beyond the blue door
	var boards: bool = room.player.floor_y >= -0.1 or room.player.in_hall()
	step.stream = load("res://audio/footstep_%s_%d.ogg" % ["fir" if boards else "rug", randi_range(1, 4)])
	step.pitch_scale = randf_range(0.94, 1.06)
	step.volume_db = -17.0 + clampf((gait.v.length() - 1.55) * 3.0, -4.0, 3.5)      # a stroll is soft, a run is not
	step.play()

# ---------------------------------------------------------------- footsteps by what is under your feet
static func _near(p: Vector2, paths: Array) -> bool:
	for path in paths:
		for i in path[1].size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, path[1][i], path[1][i + 1]).distance_to(p) <= path[0] / 2.0:
				return true
	return false

## the floor at p in a room, where it is chosen here; "" where wing.gd and the room's own script say
static func ground(room_id: String, p: Vector2) -> String:
	match room_id:
		"bath", "greenhouse":
			return "wetstone"
		"garden":
			if p.distance_to(GAZEBO) <= 2.4:
				return "fir"
			var r := p.distance_to(POND)
			if r >= 2.45 and r <= 3.45:      # the pond's flagged rim
				return "flagstone"
			return "gravel" if _near(p, GRAVEL) else ("moss" if _near(p, MOSS) else "grass")
		"observatory":
			if p.distance_to(NEST) <= 1.9:
				return "rug"
			# the brass set in the boards: two rings and the meridian
			if absf(p.length() - 2.33) < 0.09 or absf(p.length() - 0.915) < 0.08 or (absf(p.x) < 0.07 and absf(p.y) < 4.3):
				return "metal"
	return ""

## a step at p, if the floor there is chosen here; wing_walk.gd plays the room's own otherwise
func footfall(p: Vector2) -> bool:
	var surface := ground(id, p)
	if surface == "":
		return false
	lay(surface)
	return true

func lay(surface: String) -> void:
	under = surface
	steps += 1
	step.pitch_scale = randf_range(0.94, 1.06)
	match surface:
		"rug", "fir":
			step.stream = load("res://audio/footstep_%s_%d.ogg" % [surface, randi_range(1, 4)])
			step.volume_db = -17.0
		"flagstone":
			step.stream = load("res://audio/wings/foley/footstep_stone_%d.ogg" % randi_range(1, 5))
			step.volume_db = -13.0
		"wetstone":      # the stone step a little lower, and the water over it
			step.stream = load("res://audio/wings/foley/footstep_stone_%d.ogg" % randi_range(1, 5))
			step.volume_db = -14.0
			step.pitch_scale = randf_range(0.84, 0.94)
			water.stream = footstep("splash", randi() % 4)
			water.play()
		_:
			step.stream = footstep(surface, randi() % 4)
			step.volume_db = SURFACES[surface][5]
	step.play()

# one of the WebAudio filters the web kit uses (for its low and high pass the Q is in dB), run over a buffer
static func filtered(x: PackedFloat32Array, type: String, f: float, q: float) -> PackedFloat32Array:
	var w := TAU * minf(f, 22050.0 * 0.45) / 22050.0
	var a := sin(w) / (2.0 * (q if type == "bandpass" else pow(10.0, q / 20.0)))
	var c := cos(w)
	var b: Array = {"bandpass": [a, 0.0, -a], "lowpass": [(1.0 - c) / 2.0, 1.0 - c, (1.0 - c) / 2.0], "highpass": [(1.0 + c) / 2.0, -1.0 - c, (1.0 + c) / 2.0]}[type]
	var out := PackedFloat32Array()
	out.resize(x.size())
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	for i in x.size():
		var y: float = (b[0] * x[i] + b[1] * x1 + b[2] * x2 + 2.0 * c * y1 - (1.0 - a) * y2) / (1.0 + a)
		x2 = x1
		x1 = x[i]
		y2 = y1
		y1 = y
		out[i] = y
	return out

# a burst of filtered noise added into out at `at` seconds: a straight rise, then it dies away (burst() in sfx-synth.js)
static func _burst(out: PackedFloat32Array, rng: RandomNumberGenerator, at: float, type: String, f: float, q: float, peak: float, d: float, rise := 0.002, pink := false) -> void:
	var x := PackedFloat32Array()
	x.resize(int((rise + d * 1.6 + 0.02) * 22050.0))
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	for i in x.size():
		var n := rng.randf_range(-1.0, 1.0)
		if pink:
			b0 = 0.99765 * b0 + n * 0.099046
			b1 = 0.963 * b1 + n * 0.2965164
			b2 = 0.57 * b2 + n * 1.0526913
			x[i] = (b0 + b1 + b2 + n * 0.1848) * 0.12
		else:
			x[i] = n * 0.5
	x = filtered(x, type, f, q)
	var from := int(at * 22050.0)
	for i in mini(x.size(), out.size() - from):
		var t := i / 22050.0
		out[from + i] += x[i] * peak * (t / rise if t < rise else exp(-(t - rise) * 4.0 / d))

# a sine gliding from f0 to f1 over `glide` seconds, rising to peak and dying away
static func _tone(out: PackedFloat32Array, at: float, f0: float, f1: float, glide: float, peak: float, d: float, rise := 0.002) -> void:
	var from := int(at * 22050.0)
	var phase := 0.0
	for i in mini(int((rise + d * 1.8) * 22050.0), out.size() - from):
		var t := i / 22050.0
		phase += TAU * f0 * pow(f1 / f0, minf(1.0, t / glide)) / 22050.0
		out[from + i] += sin(phase) * peak * (t / rise if t < rise else exp(-(t - rise) * 4.0 / d))

## one footstep on a floor with no recording, heel then toe with the floor's own texture (footstep() in sfx-synth.js);
## "splash" is only the water that goes over a recorded step on wet stone
static func footstep(surface: String, k: int) -> AudioStreamWAV:
	var key := "step %s %d" % [surface, k]
	if made.has(key):
		return made[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var out := PackedFloat32Array()
	out.resize(int((0.55 if surface == "metal" else 0.35) * 22050.0))
	var toe := rng.randf_range(0.035, 0.07)
	if surface == "splash":
		_burst(out, rng, 0.015, "bandpass", 1100.0, 0.8, 0.18, 0.1, 0.008, true)
		var pitch := rng.randf_range(600.0, 1400.0)
		var at := rng.randf_range(0.025, 0.15)
		_tone(out, at, pitch * 0.7, pitch * 1.5, 0.045, 0.06, 0.05)
		_burst(out, rng, at, "bandpass", 5000.0, 1.0, 0.01, 0.006)
	else:
		var s: Array = SURFACES[surface]
		var soft: bool = surface in ["grass", "moss"]
		for h in [[0.005, 1.0], [0.005 + toe, 0.55]]:
			var f: float = s[0] * rng.randf_range(0.9, 1.1)
			_tone(out, h[0], f, f * 0.5, 0.06, 0.8 * h[1], 0.05)
			_burst(out, rng, h[0], s[1], s[2] * rng.randf_range(0.85, 1.15), s[3], (0.5 if soft else 0.7) * h[1], s[4], 0.01 if soft else 0.001, soft)
		match surface:
			"gravel":
				for i in 18:
					_burst(out, rng, 0.005 + rng.randf() * 0.14, "bandpass", rng.randf_range(1500.0, 5000.0), 1.5, rng.randf_range(0.15, 0.45), rng.randf_range(0.002, 0.008))
			"grass":
				_burst(out, rng, 0.005, "highpass", 2500.0, 0.7, 0.2, 0.15, 0.03)
			"moss":
				_burst(out, rng, 0.025, "bandpass", 450.0, 2.0, 0.18, 0.08, 0.02, true)
			"metal":
				for i in 3:
					_burst(out, rng, 0.005 + rng.randf() * (toe + 0.03), "bandpass", rng.randf_range(4000.0, 8000.0), 2.0, 0.1 * rng.randf_range(0.2, 0.5), 0.003)
				var ring := 310.0 * rng.randf_range(0.98, 1.02)
				for p in [[1.0, 1.0], [2.4, 0.5], [3.9, 0.3]]:
					_tone(out, 0.005, ring * p[0], ring * p[0], 1.0, 0.12 * 0.6 * p[1], 0.25, 0.001)
	var peak := 0.001
	for v in out:
		peak = maxf(peak, absf(v))
	var level: float = 0.3 if surface == "splash" else 0.8
	var fade := 0.01 * 22050.0
	for i in out.size():
		out[i] *= level / peak * minf(1.0, (out.size() - i) / fade)
	made[key] = BathSound._wav(out, false)
	return made[key]

# ---------------------------------------------------------------- small sounds made here, as the web kit makes them
static func stream(kind: String) -> AudioStreamWAV:
	if kind == "chime":
		return load("res://scripts/music.gd").sample("celesta", 6)
	if kind.begins_with("style_"):      # a building style's own bed (scripts/style_sound.gd)
		return load("res://scripts/style_sound.gd").loop(kind.trim_prefix("style_"))
	if made.has(kind):
		return made[kind]
	if kind.begins_with("chatter"):
		made[kind] = _chatter(int(kind.trim_prefix("chatter")))
		return made[kind]
	const RATE := 22050
	var secs: float = {"bubble": 0.14, "drip": 0.12, "bird": 0.6, "frog": 0.5, "gust": 4.0, "splash": 0.6, "thud": 0.5, "scrape": 1.3,
		"candle": 0.12, "hum82": 4.0, "hum196": 4.0}[kind]
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	var phase := 0.0
	var low := 0.0
	var k := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var u := t / secs
		match kind:
			"bubble":      # rises as it breaks the surface
				phase += TAU * (260.0 + 900.0 * u * u) / RATE
				out[i] = sin(phase) * sin(PI * u) * (1.0 - u)
			"drip":
				phase += TAU * (900.0 + 2200.0 * t) / RATE
				out[i] = sin(phase) * exp(-t * 38.0) * 0.7
			"bird":        # three quick falling notes
				k = fmod(u * 3.0, 1.0)
				phase += TAU * (3900.0 - 900.0 * k + 350.0 * floorf(u * 3.0)) / RATE
				out[i] = sin(phase) * pow(sin(PI * minf(1.0, k / 0.7)), 2.0) * 0.6
			"frog":        # two croaks
				k = fmod(u * 2.0, 1.0)
				phase += TAU * (430.0 + 60.0 * k) / RATE
				out[i] = sin(phase) * (0.5 + 0.5 * sin(TAU * 38.0 * t)) * pow(maxf(0.0, sin(PI * minf(1.0, k / 0.8))), 0.7) * 0.7
			"gust":        # wind across the dome's slot: low noise that swells and goes
				low += (randf_range(-1.0, 1.0) - low) * (0.02 + 0.05 * sin(PI * u))
				out[i] = low * pow(sin(PI * u), 1.5) * 1.2
			"splash":
				low += (randf_range(-1.0, 1.0) - low) * 0.3
				out[i] = low * pow(1.0 - u, 2.2) * minf(1.0, t / 0.01)
			"thud":        # a door shutting somewhere far off
				phase += TAU * 80.0 * pow(0.5, minf(1.0, t / 0.2)) / RATE
				low += (randf_range(-1.0, 1.0) - low) * 0.1
				out[i] = (sin(phase) * 0.7 * exp(-t * 27.0) + low * 0.8 * exp(-t * 40.0)) * minf(1.0, t / 0.003)
			"scrape":      # a bench pushed back: rough noise that judders as it goes
				low += (randf_range(-1.0, 1.0) - low) * 0.18
				k += (randf_range(-1.0, 1.0) - k) * 0.004
				out[i] = low * clampf(0.5 + k * 14.0, 0.0, 1.0) * sin(PI * u) * 0.9
			"candle":      # a wick's crackle
				low += (randf_range(-1.0, 1.0) - low) * 0.45
				out[i] = low * (exp(-t * 600.0) + 0.5 * exp(-absf(t - 0.04) * 1300.0))
			"hum82", "hum196":      # every part a whole number of turns in the loop
				var f := 82.0 if kind == "hum82" else 196.0
				out[i] = (sin(TAU * f * t) + 0.7 * sin(TAU * (f + 0.5) * t) + 0.25 * sin(TAU * f * 2.0 * t) + 0.1 * sin(TAU * f * 3.0 * t)) * 0.24
	made[kind] = BathSound._wav(out, kind.begins_with("hum"))
	return made[kind]

## far-off talk through stone and a door: two voices answering each other, the words never clear. A buzzing source (a
## saw at the voice's pitch, wavering) is shaped into vowels by two formant bands, run in short syllables with a pause
## between phrases, and then the highs are taken off, as walls do. k (1 to 3) is which of three conversations.
static func _chatter(k: int) -> AudioStreamWAV:
	const RATE := 22050
	var rng := RandomNumberGenerator.new()
	rng.seed = 7700 + k
	var secs := 3.4 + 0.4 * k
	var out := PackedFloat32Array()
	out.resize(int(secs * RATE))
	var at := 0.15
	var who := 0
	while at < secs - 0.8:
		var f0 := (118.0 if who == 0 else 205.0) * rng.randf_range(0.93, 1.08)      # a low voice and a higher one
		var syllables := rng.randi_range(3, 7)
		for sy in syllables:
			var d := rng.randf_range(0.11, 0.24)
			var buzz := PackedFloat32Array()
			buzz.resize(int((d + 0.04) * RATE))
			var phase := 0.0
			for i in buzz.size():
				var t := float(i) / RATE
				phase += f0 * (1.0 + 0.12 * (1.0 - float(sy) / syllables) - 0.05 * sin(t * 30.0)) / RATE      # the pitch falls through a phrase
				buzz[i] = fmod(phase, 1.0) * 2.0 - 1.0
			var vowel: Array = [[730.0, 1090.0], [530.0, 1840.0], [660.0, 1720.0], [400.0, 800.0], [570.0, 840.0]].pick_random()
			var a := filtered(buzz, "bandpass", vowel[0] * rng.randf_range(0.9, 1.1), 4.0)
			var b := filtered(buzz, "bandpass", vowel[1] * rng.randf_range(0.9, 1.1), 5.0)
			var from := int(at * RATE)
			for i in mini(buzz.size(), out.size() - from):
				var u := float(i) / buzz.size()
				out[from + i] += (a[i] + 0.6 * b[i]) * sin(PI * u) * (0.6 + 0.4 * who)
			at += d * rng.randf_range(0.9, 1.15)
		at += rng.randf_range(0.35, 0.9)      # the other one answers
		who = 1 - who
	out = filtered(out, "lowpass", 1400.0, 0.0)      # through the wall
	var peak := 0.001
	for v in out:
		peak = maxf(peak, absf(v))
	var fade := 0.12 * RATE
	for i in out.size():
		out[i] *= 0.55 / peak * minf(1.0, minf(i / fade, (out.size() - i) / fade))
	return BathSound._wav(out, false)
