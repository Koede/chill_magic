extends Node3D
## One of the castle's other rooms (observatory, potion lab, greenhouse, garden, library), put together from what
## scripts/godot/export_rooms.py saved out of the web room: model/wings/<id>.glb and .json. The web room itself said what
## each thing you use shows, sounds like and moves; this plays it back. Room-only moving parts are in wing_<id>.gd.

const RainyDay := preload("res://scripts/rainy_day.gd")
const Weather := preload("res://scripts/weather.gd")
const Mend := preload("res://scripts/wing_mend.gd")
const Castle := preload("res://scripts/castle.gd")
const Style := preload("res://scripts/style.gd")
const Journal := preload("res://scripts/journal.gd")
const Trinkets := preload("res://scripts/trinkets.gd")
const WindowSky := preload("res://scripts/window_sky.gd")
const ROOMS := ["observatory", "potion-lab", "greenhouse", "garden", "library", "entrance-hall", "dining-hall",
	"kitchen",    # exported from web/kitchen (scripts/godot/export_rooms.py)
	"study",    # exported from web/study (the same way)
	"laundry", "infirmary", "headmaster-office", "bell-tower", "boathouse", "post-room", "cove-hut",    # these seven: scripts/godot/make_simple_rooms.py
	"fountain-court", "tree-court", "apiary-court", "cloister-walk", "west-corridor", "lantern-alcoves", "herb-garth", "orchard-court",
	"founders-court", "washing-court", "sea-terrace", "cliff-garden", "moonwell-pavilion",    # these thirteen: scripts/godot/make_maze_rooms.py (the labyrinth)
	"headmaster", "elenwes-room", "common-room", "rain-room", "wine-cellar", "dungeon-archive", "catacomb", "tide-cistern",
	"deep-stacks", "bindery", "lecture-hall", "spell-gallery", "scriptorium",
	"library-balcony", "library-restricted", "charms",
	"attic",
	"portrait-hall", "candle-alcove", "east-hall", "lamp-alcove", "undercroft",
	"whispering-passage", "hall-of-hours", "cartographers-room", "crooked-stair", "clerestory-walk", "owl-loft", "bell-gallery", "gull-turret", "pillar-hall", "drip-passage",
	"copyists-chute", "trimmers-cell", "cartographers-closet", "ringers-nook", "green-room",
	"tune-barrel", "adjourned-game", "playhouse", "vine-house", "cove-lamp", "seal-slip", "tube-exchange", "hour-bay", "weather-bellows", "corvain"]    # corvain: the village (scripts/godot/make_village.py, built at run time by wing_corvain.gd); before it the last nine: the hidden rooms, reached only by hidden ways (hidden_rooms.py, milestone 4); the last ten: the labyrinth overhaul (labyrinth_rooms.py); before them five: the halls round the Entrance Hall (hub_rooms.py); before them the last four: the tower landings (phase_rooms.py); the first thirteen: scripts/godot/phase_rooms.py (build plan P20 to P34)
## web doors that lead out of the ported rooms: these bring you back to the circle room
const EXITS := {"observatory": ["headmaster"], "potion-lab": ["headmaster", "towers"], "greenhouse": ["headmaster", "towers"],
	"garden": ["tree-court"], "library": ["entrance-hall", "circle"], "entrance-hall": ["circle"],
	"kitchen": ["circle"], "laundry": ["circle"], "infirmary": ["circle"], "headmaster-office": ["circle"], "bell-tower": ["circle"],
	"boathouse": ["circle"], "post-room": ["circle"], "cove-hut": ["circle"], "library-balcony": ["circle"], "attic": ["circle"]}
## loops under each room ("" always, otherwise only in that mood)
const AMBIENT := {
	"observatory": {"": [["fire/fire_small", -14.0], ["../sea_surf_distant", -22.0], ["../wind_storm", -30.0]], "drizzle": [["rain/rain_roof_slate_drizzle", -14.0]]},
	"potion-lab": {"": [["rain/rain_window_steady", -9.0]], "brewing": [["fire/fire_small", -11.0]], "cooling": [["fire/fire_small", -18.0]]},
	"greenhouse": {"day": [["rain/rain_greenhouse_glass", -18.0]], "rain": [["rain/rain_greenhouse_glass", -7.0], ["rain/rain_ambient_steady", -18.0]],
		"storm": [["rain/rain_greenhouse_glass", -4.0], ["rain/rain_ambient_storm", -14.0], ["../wind_storm", -20.0]]},
	# the garden is never silent: the sea below the cliff (garden.js: sound sea .35) under every hour and weather
	"garden": {"": [["../sea_surf_distant", -16.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -15.0]],
		"rain_steady": [["rain/rain_ambient_steady", -11.0]], "rain_storm": [["rain/rain_ambient_storm", -9.0], ["../wind_storm", -16.0]]},
	"fountain-court": {"": [["../sea_surf_distant", -16.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -15.0]], "rain_steady": [["rain/rain_ambient_steady", -11.0]], "rain_storm": [["rain/rain_ambient_storm", -9.0], ["../wind_storm", -16.0]]},
	"library": {"": [["fire/fire_hearth", -12.0], ["castle/clock_tick", -22.0]], "drizzle": [["rain/rain_window_drizzle", -10.0]], "rain": [["rain/rain_window_steady", -9.0]], "storm": [["rain/rain_window_storm", -8.0]]},
	"entrance-hall": {"drizzle": [["rain/rain_window_drizzle", -10.0]], "rain": [["rain/rain_window_steady", -9.0]], "storm": [["rain/rain_window_storm", -8.0]],
		"time_dawn": [["rain/rain_window_drizzle", -12.0]], "time_day": [["rain/rain_window_drizzle", -12.0]], "time_gold": [["rain/rain_window_drizzle", -12.0]]},
	# the side hearth and the rain on the alcove's window are heard from where they are (wing_dining_hall.gd)
	# the kitchen: the great hearth always, the rain on the sink window under it (kitchen.js: rainVol .3)
	"kitchen": {"": [["fire/fire_hearth", -12.0], ["rain/rain_window_steady", -16.0]]},
	# the study: the fire always (study.js fire loop), the rain on the sea window by the weather
	"study": {"": [["fire/fire_hearth", -13.0]], "drizzle": [["rain/rain_window_drizzle", -12.0]], "rain": [["rain/rain_window_steady", -11.0]], "storm": [["rain/rain_window_storm", -9.0]]},
	# the seven simple rooms and the labyrinth's covered ways have no moods: their beds start with the room (_ready)
	"laundry": {"": [["fire/fire_small", -16.0], ["rain/rain_window_drizzle", -14.0]]},
	"infirmary": {"": [["castle/clock_tick", -20.0], ["rain/rain_window_steady", -14.0]]},
	"headmaster-office": {"": [["fire/fire_hearth", -13.0], ["castle/clock_tick", -18.0]]},
	"bell-tower": {"": [["../wind_storm", -20.0], ["castle/clock_tick", -14.0]]},
	"boathouse": {"": [["../sea_surf_distant", -12.0]]},
	"post-room": {"": [["castle/clock_tick", -20.0], ["rain/rain_window_drizzle", -14.0]]},
	"cove-hut": {"": [["../sea_surf_distant", -14.0], ["fire/fire_small", -15.0]]},
	"cloister-walk": {"": [["../sea_surf_distant", -26.0], ["rain/rain_ambient_drizzle", -24.0]]},
	"west-corridor": {"": [["castle/clock_tick", -24.0], ["rain/rain_window_drizzle", -18.0]]},
	"lantern-alcoves": {"": [["fire/fire_small", -22.0], ["../sea_surf_distant", -28.0]]},
	# the courts: the sea below the walls, louder the nearer the cliff, and the weather on them
	"tree-court": {"": [["../sea_surf_distant", -16.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -15.0]], "rain_steady": [["rain/rain_ambient_steady", -11.0]], "rain_storm": [["rain/rain_ambient_storm", -9.0], ["../wind_storm", -16.0]]},
	"apiary-court": {"": [["../sea_surf_distant", -16.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -15.0]], "rain_steady": [["rain/rain_ambient_steady", -11.0]], "rain_storm": [["rain/rain_ambient_storm", -9.0], ["../wind_storm", -16.0]]},
	"herb-garth": {"": [["../sea_surf_distant", -16.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -15.0]], "rain_steady": [["rain/rain_ambient_steady", -11.0]], "rain_storm": [["rain/rain_ambient_storm", -9.0], ["../wind_storm", -16.0]]},
	"orchard-court": {"": [["../sea_surf_distant", -16.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -15.0]], "rain_steady": [["rain/rain_ambient_steady", -11.0]], "rain_storm": [["rain/rain_ambient_storm", -9.0], ["../wind_storm", -16.0]]},
	"founders-court": {"": [["../sea_surf_distant", -16.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -15.0]], "rain_steady": [["rain/rain_ambient_steady", -11.0]], "rain_storm": [["rain/rain_ambient_storm", -9.0], ["../wind_storm", -16.0]]},
	"washing-court": {"": [["../sea_surf_distant", -16.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -15.0]], "rain_steady": [["rain/rain_ambient_steady", -11.0]], "rain_storm": [["rain/rain_ambient_storm", -9.0], ["../wind_storm", -16.0]]},
	"sea-terrace": {"": [["../sea_surf_distant", -12.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -15.0]], "rain_steady": [["rain/rain_ambient_steady", -11.0]], "rain_storm": [["rain/rain_ambient_storm", -9.0], ["../wind_storm", -16.0]]},
	"corvain": {"": [["../sea_surf_distant", -13.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -14.0]], "rain_steady": [["rain/rain_ambient_steady", -10.0]], "rain_storm": [["rain/rain_ambient_storm", -8.0], ["../wind_storm", -15.0]]},
	"cliff-garden": {"": [["../sea_surf_distant", -14.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -15.0]], "rain_steady": [["rain/rain_ambient_steady", -11.0]], "rain_storm": [["rain/rain_ambient_storm", -9.0], ["../wind_storm", -16.0]]},
	"moonwell-pavilion": {"": [["../sea_surf_distant", -16.0]], "rain_drizzle": [["rain/rain_ambient_drizzle", -15.0]], "rain_steady": [["rain/rain_ambient_steady", -11.0]], "rain_storm": [["rain/rain_ambient_storm", -9.0], ["../wind_storm", -16.0]]},
	# the thirteen phase rooms (P20-P34): no moods of their own, so one bed each that starts with the room
	"headmaster": {"": [["fire/fire_hearth", -13.0], ["castle/clock_tick", -18.0]]},
	"elenwes-room": {"": [["fire/fire_small", -16.0], ["rain/rain_window_drizzle", -16.0]]},
	"common-room": {"": [["fire/fire_hearth", -12.0], ["rain/rain_window_drizzle", -16.0]]},
	"rain-room": {"": [["rain/rain_ambient_steady", -9.0]]},
	"wine-cellar": {"": [["castle/clock_tick", -26.0], ["../sea_surf_distant", -30.0]]},
	"dungeon-archive": {"": [["castle/clock_tick", -22.0], ["../wind_storm", -32.0]]},
	"catacomb": {"": [["../wind_storm", -30.0], ["castle/clock_tick", -26.0]]},
	"tide-cistern": {"": [["../sea_surf_distant", -14.0]]},
	"deep-stacks": {"": [["castle/clock_tick", -22.0]]},
	"bindery": {"": [["fire/fire_small", -16.0], ["castle/clock_tick", -22.0]]},
	"lecture-hall": {"": [["castle/clock_tick", -20.0], ["rain/rain_window_drizzle", -16.0]]},
	"spell-gallery": {"": [["fire/fire_small", -20.0], ["castle/clock_tick", -24.0]]},
	"scriptorium": {"": [["fire/fire_small", -18.0], ["rain/rain_window_drizzle", -16.0]]},
	"library-balcony": {"": [["rain/rain_roof_slate_drizzle", -14.0], ["castle/clock_tick", -22.0]]},
	"library-restricted": {"": [["rain/rain_roof_slate_drizzle", -16.0], ["castle/clock_tick", -24.0]]},
	"charms": {"": [["fire/fire_small", -20.0], ["rain/rain_window_drizzle", -16.0]]},
	# the attic: rain on the slates just overhead, louder than anywhere (rooms.js attic: roof slate, sea .2), and the wind round the ridge
	"attic": {"": [["rain/rain_roof_slate_drizzle", -8.0], ["../wind_storm", -28.0]]},
	# the halls round the Entrance Hall and the labyrinth's grand rooms (19 Dec 2026): a far fire, the rain on tall windows, the wind in the high ones.
	# Each is one bed that starts with the room (they have no moods).
	"portrait-hall": {"": [["fire/fire_hearth", -22.0], ["rain/rain_window_drizzle", -15.0]]},
	"east-hall": {"": [["fire/fire_hearth", -24.0], ["rain/rain_window_drizzle", -15.0], ["castle/clock_tick", -28.0]]},
	"candle-alcove": {"": [["fire/fire_small", -22.0]]},
	"lamp-alcove": {"": [["fire/fire_small", -24.0], ["../sea_surf_distant", -28.0]]},
	"undercroft": {"": [["../sea_surf_distant", -26.0], ["../wind_storm", -34.0]]},
	"whispering-passage": {"": [["../wind_storm", -32.0]]},
	"hall-of-hours": {"": [["castle/clock_tick", -13.0], ["rain/rain_window_drizzle", -16.0]]},
	"cartographers-room": {"": [["fire/fire_small", -18.0], ["rain/rain_window_drizzle", -18.0]]},
	"crooked-stair": {"": [["rain/rain_window_drizzle", -16.0], ["../wind_storm", -30.0]]},
	"clerestory-walk": {"": [["rain/rain_window_drizzle", -14.0], ["../wind_storm", -30.0]]},
	"owl-loft": {"": [["../wind_storm", -24.0], ["rain/rain_window_drizzle", -18.0]]},
	"bell-gallery": {"": [["../wind_storm", -22.0], ["castle/clock_tick", -20.0]]},
	"gull-turret": {"": [["../wind_storm", -20.0], ["../sea_surf_distant", -20.0]]},
	"pillar-hall": {"": [["../wind_storm", -34.0], ["castle/clock_tick", -30.0]]},
	"drip-passage": {"": [["../sea_surf_distant", -30.0]]},
	"ringers-nook": {"": [["castle/clock_tick", -18.0], ["../wind_storm", -28.0]]},
	# the hidden rooms' beds: what is on the other side of the wall (the bells, the sea, the tubes), so none is silent
	"tune-barrel": {"": [["castle/clock_tick", -18.0], ["../wind_storm", -30.0]]},
	"adjourned-game": {"": [["../sea_surf_distant", -22.0]]},
	"playhouse": {"": [["castle/clock_tick", -28.0]]},
	"tube-exchange": {"": [["../wind_storm", -32.0], ["castle/clock_tick", -30.0]]},
	"hour-bay": {"": [["castle/clock_tick", -22.0], ["../wind_storm", -34.0]]},
	"weather-bellows": {"": [["../wind_storm", -24.0]]},
	"dining-hall": {"drizzle": [["rain/rain_window_drizzle", -11.0]], "rain": [["rain/rain_window_steady", -10.0]], "storm": [["rain/rain_window_storm", -9.0]],
		"time_dawn": [["rain/rain_window_drizzle", -13.0]], "time_day": [["rain/rain_window_drizzle", -13.0]], "time_gold": [["rain/rain_window_drizzle", -13.0]]},
}
## brightness by web engine: how much of its exposure, light and bounced light to keep
## what your feet sound like on each room's floor (rugs only in the library's reading corner, so fir there)
const STEPS := {"observatory": ["foley/footstep_fir_%d", 4], "library": ["foley/footstep_fir_%d", 4], "potion-lab": ["foley/footstep_stone_%d", 5],
	"greenhouse": ["foley/footstep_stone_%d", 5], "garden": ["../footstep_rug_%d", 4], "entrance-hall": ["foley/footstep_stone_%d", 5], "dining-hall": ["foley/footstep_fir_%d", 4],
	"kitchen": ["foley/footstep_stone_%d", 5], "study": ["foley/footstep_fir_%d", 4], "laundry": ["foley/footstep_stone_%d", 5], "infirmary": ["foley/footstep_fir_%d", 4],
	"headmaster-office": ["foley/footstep_fir_%d", 4], "bell-tower": ["foley/footstep_fir_%d", 4], "boathouse": ["foley/footstep_fir_%d", 4],
	"post-room": ["foley/footstep_fir_%d", 4], "cove-hut": ["foley/footstep_fir_%d", 4], "fountain-court": ["foley/footstep_stone_%d", 5],
	"tree-court": ["../footstep_rug_%d", 4], "apiary-court": ["../footstep_rug_%d", 4], "cloister-walk": ["foley/footstep_stone_%d", 5],
	"west-corridor": ["foley/footstep_stone_%d", 5], "lantern-alcoves": ["foley/footstep_stone_%d", 5], "herb-garth": ["../footstep_rug_%d", 4],
	"orchard-court": ["../footstep_rug_%d", 4], "founders-court": ["foley/footstep_stone_%d", 5], "washing-court": ["foley/footstep_stone_%d", 5],
	"sea-terrace": ["foley/footstep_stone_%d", 5], "corvain": ["foley/footstep_stone_%d", 5], "cliff-garden": ["../footstep_rug_%d", 4], "moonwell-pavilion": ["foley/footstep_stone_%d", 5],
	# the rooms added since, by their floors (stone and flags; boards; soft ground and carpet): what a room's style does not make itself
	"adjourned-game": ["foley/footstep_stone_%d", 5], "bell-gallery": ["foley/footstep_stone_%d", 5], "candle-alcove": ["foley/footstep_stone_%d", 5],
	"cartographers-closet": ["foley/footstep_stone_%d", 5], "cartographers-room": ["foley/footstep_stone_%d", 5],
	"catacomb": ["foley/footstep_stone_%d", 5], "charms": ["foley/footstep_stone_%d", 5], "clerestory-walk": ["foley/footstep_stone_%d", 5],
	"cove-lamp": ["foley/footstep_stone_%d", 5], "drip-passage": ["foley/footstep_stone_%d", 5], "dungeon-archive": ["foley/footstep_stone_%d", 5],
	"east-hall": ["foley/footstep_stone_%d", 5], "green-room": ["foley/footstep_stone_%d", 5], "gull-turret": ["foley/footstep_stone_%d", 5],
	"hall-of-hours": ["foley/footstep_stone_%d", 5], "hour-bay": ["foley/footstep_stone_%d", 5], "lamp-alcove": ["foley/footstep_stone_%d", 5],
	"portrait-hall": ["foley/footstep_stone_%d", 5], "rain-room": ["foley/footstep_stone_%d", 5], "ringers-nook": ["foley/footstep_stone_%d", 5],
	"seal-slip": ["foley/footstep_stone_%d", 5], "tide-cistern": ["foley/footstep_stone_%d", 5], "trimmers-cell": ["foley/footstep_stone_%d", 5],
	"undercroft": ["foley/footstep_stone_%d", 5], "whispering-passage": ["foley/footstep_stone_%d", 5], "wine-cellar": ["foley/footstep_stone_%d", 5],
	"attic": ["foley/footstep_fir_%d", 4], "bindery": ["foley/footstep_fir_%d", 4], "common-room": ["foley/footstep_fir_%d", 4],
	"crooked-stair": ["foley/footstep_fir_%d", 4], "deep-stacks": ["foley/footstep_fir_%d", 4], "elenwes-room": ["foley/footstep_fir_%d", 4],
	"headmaster": ["foley/footstep_fir_%d", 4], "lecture-hall": ["foley/footstep_fir_%d", 4], "owl-loft": ["foley/footstep_fir_%d", 4],
	"playhouse": ["foley/footstep_fir_%d", 4], "scriptorium": ["foley/footstep_fir_%d", 4], "spell-gallery": ["foley/footstep_fir_%d", 4],
	"tube-exchange": ["foley/footstep_fir_%d", 4], "tune-barrel": ["foley/footstep_fir_%d", 4], "weather-bellows": ["foley/footstep_fir_%d", 4],
	"copyists-chute": ["../footstep_rug_%d", 4], "library-balcony": ["../footstep_rug_%d", 4], "library-restricted": ["../footstep_rug_%d", 4],
	"pillar-hall": ["../footstep_rug_%d", 4], "vine-house": ["../footstep_rug_%d", 4]}
const TUNE := {"tower": {"exposure": 0.8, "light": 1.0, "ambient": 1.0},
	"court": {"exposure": 0.68, "light": 0.8, "ambient": 0.9}, "library": {"exposure": 0.8, "light": 1.0, "ambient": 1.4}, "halls": {"exposure": 0.8, "light": 1.0, "ambient": 1.4}}

## Rooms that washed to flat cream or sank to black (seen turning round in them, 25 Dec). Only for rooms with no moods: their
## exposure is otherwise the tone mapper's plain 1.0, since nothing ever applies data.start or the kit's to them.
const ROOM_EXPOSURE := {"attic": 1.0, "library-balcony": 2.0, "tide-cistern": 1.8, "pillar-hall": 1.25, "library-restricted": 1.35, "bindery": 0.8, "copyists-chute": 1.9, "dungeon-archive": 1.8, "portrait-hall": 0.95}

const LightLook := preload("res://scripts/light_look.gd")      # the film, the fill and the air
## the generated rooms' lamps were made to fall off gently (0.8), which lit a room as evenly as an office: nearer a flame's
## own inverse square they make a pool of light and leave the corners, and are made brighter for it
const LAMP_FALL := 1.5
const LAMP_GAIN := 1.4
const COZY_LAMP := Color(1.0, 0.78, 0.55)
const LAMP_WHITE := Color(1.0, 0.86, 0.69)

static var checking := false

@export var id := ""

var data: Dictionary
var tune: Dictionary
var nodes := {}
var player: Camera3D
var extra: Node
var seats: Node3D      # sitting down, and who comes to see you (seats.gd)
var close_look: Node3D    # "look at" and "read" lean you in (close_look.gd)
var touches: Node3D    # small things that happen where you touch them (touches.gd)
var style: Node3D      # the building style this room was made in (scripts/style.gd; null with --nostyle)
var env: Environment
var sky_mat: ShaderMaterial
var lights := {}       # node name -> Light3D
var ambient_lights := {}   # node name -> info, hemisphere and ambient lights
var looks := {}        # node name -> {a, e} as last set
var base := {}         # node name -> [{mat, alpha, energy, color}]
var cursor := []
var labels := []
var enabled := []
var plays := []
var sways := {}
var spins := []
var puffs := []
var windows := []      # the library's rain-streaked panes
var weather: Node      # scripts/weather_room.gd: the castle's sky in this room
var mood := -1
var clock := 0.0
var secrets := {}
var journal := []       # what has been written in your journal
var log_events := []   # for the self-check

# on screen
var ui := CanvasLayer.new()
var hint := Label.new()
var dot := ColorRect.new()
var toast_box := PanelContainer.new()
var toast := RichTextLabel.new()
var toast_t := 0.0
var found := Label.new()
var title_label := Label.new()
var panel := ColorRect.new()
var page := RichTextLabel.new()
var page_foot := Label.new()
var pages := []
var page_i := 0
var air: Node

func v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func colour(a: Array) -> Color:
	return Color(a[0], a[1], a[2]).linear_to_srgb()

func _ready() -> void:
	load("res://scripts/wing_door.gd").jumped = true   # you are in a room now: --room has done its work
	if id == "":
		for a in Slot.args(self):
			if a.begins_with("--room="):
				id = a.trim_prefix("--room=").to_lower()
	if not id in ROOMS or not FileAccess.file_exists("res://model/wings/%s.json" % id):
		id = "observatory"
	data = JSON.parse_string(FileAccess.get_file_as_string("res://model/wings/%s.json" % id))
	tune = TUNE[data.kit]
	var model: Node3D = load("res://model/wings/%s.glb" % id).instantiate()
	add_child(model)
	style = Style.make(self)      # before the lights and the sound, which ask it (FWI-325)
	_index(model)
	for n in data.hidden:
		if nodes.has(n):
			nodes[n].visible = false
	_hide_proxies()
	_environment()
	_lights()
	_shaders()
	_glows()
	_points()
	_instances()
	Mend.model(self)     # after the copies are made: some mends swap their meshes
	for s in data.spins:
		if nodes.has(s.n):
			spins.append({"n": nodes[s.n], "id": s.n, "axis": v3(s.axis).normalized(), "rate": float(s.rate)})
	for s in data.sways:
		if nodes.has(s.n):
			sways[s.n] = s
	Mend.floor_(self)
	# the lived-in pass: textures, real props, small moving life (scripts/room_polish.gd, data/room_polish.json). Before
	# you are put in the room, since its furniture takes floor
	var polish: Node3D = load("res://scripts/room_polish.gd").new()
	add_child(polish)
	if not Slot.has(self, "--nopolish"):      # (the room as it was, to compare)
		polish.setup(self, id)
	if style != null:
		style.shape()      # the style's painted surfaces and bones, over the polish (FWI-325)
	_hall_windows()      # after the polish, which paints the panes flat
	labels =data.labels.duplicate()
	enabled = data.enabled.duplicate()
	cursor.resize(data.ix.size())
	cursor.fill(0)
	_ui()
	var script := "res://scripts/wing_%s.gd" % id.replace("-", "_")
	if ResourceLoader.exists(script):
		extra = load(script).new()
	player = preload("res://scripts/wing_walk.gd").new()
	player.room = self
	add_child(player)
	seats = preload("res://scripts/seats.gd").new()
	add_child(seats)
	seats.setup(self)
	touches = preload("res://scripts/touches.gd").new()
	add_child(touches)
	touches.setup(self)
	close_look = preload("res://scripts/close_look.gd").new()
	add_child(close_look)
	close_look.setup(self)
	if extra != null:
		add_child(extra)
		extra.setup(self)
	if data.kit == "court" and id != "corvain":      # the hour and the weather in a courtyard (court_sky.gd; the garden's script is one)
		if extra != null and extra.has_method("both"):
			court_sky = extra
		else:
			court_sky = load("res://scripts/court_sky.gd").new()
			court_sky.name = "CourtSky"
			add_child(court_sky)
			court_sky.setup(self)
	var decor := preload("res://scripts/season_dress.gd")      # what the castle puts out for the season
	if decor.has(id) and not Slot.has(self, "--noseason"):
		var d := decor.new()
		d.name = "SeasonDress"
		add_child(d)
		d.dress(self, id)
	var start := 0
	if data.kit == "court":
		for i in data.moods.size():
			if data.moods[i].id == ("time_moon" if data.get("night", false) else "time_golden"):
				start = i
	elif id in ["library", "entrance-hall", "dining-hall"]:
		start = 1
	if not data.moods.is_empty():
		start = RainyDay.start_mood(data.moods, start)      # the castle's weather goes through the door with you
	if not data.moods.is_empty():
		RainyDay.set_raining(_wet(str(data.moods[start].id), true))      # who is here depends on the weather the room opens in
	var residents = load("res://scripts/residents.gd").new()   # the castle's people placed in this wing (data/residents.json)
	residents.name = "Residents"
	add_child(residents)
	if not Slot.has(self, "--noresidents"):      # (to tell a check's failure that is the residents' from one that is not)
		residents.setup(self, id)
	_discoveries()
	_trinkets()
	Castle.enter(self)
	load("res://scripts/fine_arch.gd").room(self)      # the open arches dressed in cut stone (fine_arch.gd; --plainarches to compare)
	load("res://scripts/arch_way.gd").add_to(self)      # open arches: the room beyond seen, and walked into with no card
	Journal.place(self, id, data.title)      # the first time in here is the first line of its page in your journal
	var walker_with: Node = load("res://scripts/companion_walk.gd").new()      # Elenwë, if she is walking the castle with you
	walker_with.name = "WalkWith"
	add_child(walker_with)
	walker_with.setup(self, id)
	var ways: Node = load("res://scripts/passages.gd").new()      # the hidden ways in the walls (data/passages.json)
	ways.name = "Passages"
	add_child(ways)
	ways.setup(self, id)
	weather = load("res://scripts/weather_room.gd").new()      # the castle's one sky, here (scripts/weather.gd)
	add_child(weather)
	weather.setup(self)
	load("res://scripts/landmarks.gd").add_to(self)      # the castle's landmarks above the roofline, seen from an open sky (landmarks.gd)
	weather.start(start)
	if data.moods.is_empty():      # a room with no moods has its beds and music from the start, not from set_mood
		_ambient_sound("")
	_recall()
	if style != null:
		style.start()
	load("res://scripts/real_dress.gd").room(self)      # last: real material on whatever is still one flat colour
	# the castle's day and night here: candles at dusk, lights out late, the people in bed after midnight (rhythm.gd)
	var rhythm: Node = load("res://scripts/rhythm.gd").new()
	add_child(rhythm)
	rhythm.setup(self, id, _tended(), player.global_position if player is Node3D else Vector3.ZERO)
	# The settings screen, as in the circle room and the bath. It sits first, so that Esc comes to it last: a page, the
	# telescope and a seat have it before.
	var extras := Node.new()
	extras.name = "Extras"
	add_child(extras)
	move_child(extras, 0)
	var pad: Node = load("res://scripts/pad.gd").new()      # a controller speaks to the rooms as the keyboard does
	pad.body = player
	extras.add_child(pad)
	pad.menu = load("res://scripts/settings_menu.gd").new()
	extras.add_child(pad.menu)
	var castle_map: Node = load("res://scripts/castle_map.gd").new()      # N: the castle as far as you know it
	extras.add_child(castle_map)
	castle_map.setup(self, id)
	var keep: Node = load("res://scripts/wing_keep.gd").new()      # where you stood, for the next time the game starts
	extras.add_child(keep)
	keep.setup(self)
	_daylight()
	var real: Node = load("res://scripts/real_furniture.gd").new()      # scanned chairs and turned globes in place of the boxes
	add_child(real)
	real.setup(self, id)
	var fewer: Node = load("res://scripts/fewer_draws.gd").new()      # the lived-in pass's hundreds of boxes, drawn as a few big meshes
	add_child(fewer)
	fewer.setup(self)
	load("res://scripts/dark_lamps.gd").watch(self)
	if data.intro != "":
		say(data.intro, 7.0)
	print("%s: %d nodes, %d things, %d lights" % [id, nodes.size(), data.ix.size(), lights.size()])
	if Slot.has(self, "--npcwalklog"):
		add_child(load("res://scripts/npc_walk_log.gd").new())
	if Slot.has(self, "--rainytest"):
		add_child(load("res://scripts/rainy_check.gd").new())      # who is here when it rains (rainy_day.gd)
	if Slot.has(self, "--npcshots"):
		add_child(load("res://scripts/npc_shots.gd").new())       # pictures of the residents here (dev tool)
	if Slot.has(self, "--visualshots"):
		add_child(load("res://scripts/visual_shots.gd").new())    # fixed views at set moods for scripts/godot/visual_check.py (dev tool)
	if Slot.has(self, "--motion"):
		add_child(load("res://scripts/motion_shots.gd").new())    # turns in a few places, for flicker and depth fighting (dev tool)
	if Slot.has(self, "--fpslog"):
		add_child(load("res://scripts/perf_log.gd").new())        # frame rate from the dearest places (dev tool)
	if Slot.has(self, "--arrivalscan"):
		add_child(load("res://scripts/arrival_scan.gd").new())    # which way is the best first look at each way in (dev tool)
	if Slot.has(self, "--viewshots"):
		add_child(load("res://scripts/view_shots.gd").new())       # pictures from your own eyes, at the window's size (dev tool)
	# only the room the check starts in: a door it goes through must not start a second one
	if Slot.has(self, "--wingtest") and not checking:
		checking = true
		add_child(load("res://scripts/wing_check.gd").new())
	if Slot.has(self, "--walkwithtest") and not checking:      # Elenwë walks the castle with you (walk_with_check.gd)
		checking = true
		add_child(load("res://scripts/walk_with_check.gd").new())
	if Slot.has(self, "--rhythmtest") and not checking:
		checking = true
		add_child(load("res://scripts/rhythm_check.gd").new())
	if Slot.has(self, "--seasontest") and not checking:      # what the castle puts out for each season (season_check.gd)
		checking = true
		add_child(load("res://scripts/season_check.gd").new())
	if Slot.has(self, "--windowlighttest") and not checking:
		checking = true
		add_child(load("res://scripts/window_light_check.gd").new())
	if Slot.has(self, "--wingcliptest") and not checking:
		checking = true
		add_child(load("res://scripts/wing_check.gd").new())
	if Slot.has(self, "--wingsighttest") and not checking:      # prompts need their thing in view, eyes stay out of walls (wing_sight_check.gd)
		checking = true
		add_child(load("res://scripts/wing_sight_check.gd").new())
	if Slot.has(self, "--spelltest"):      # casting by tracing: the sigil read, Luma lights a lamp (spell_check.gd)
		add_child(load("res://scripts/spell_check.gd").new())
	if Slot.has(self, "--wingdarktest"):      # surfaces that draw flat black (wing_dark_check.gd)
		add_child(load("res://scripts/wing_dark_check.gd").new())
	if Slot.has(self, "--winglook"):      # chosen pictures in chosen moods (wing_look.gd)
		add_child(load("res://scripts/wing_look.gd").new())
	if Slot.has(self, "--listmeshes"):      # every visible mesh and where it is (dev_list_meshes.gd)
		add_child(load("res://scripts/dev_list_meshes.gd").new())
	if Slot.has(self, "--quicktour"):      # four shots round the arrival spot (quick_tour.gd)
		add_child(load("res://scripts/quick_tour.gd").new())
	if Slot.has(self, "--walkaudit"):      # walkable floor against visible things: walk-throughs and invisible walls (walk_audit.gd)
		add_child(load("res://scripts/walk_audit.gd").new())
	if Slot.has(self, "--walkfilm"):      # a filmed walk round the room, pushing into its walls and furniture (walk_film.gd)
		add_child(load("res://scripts/walk_film.gd").new())
	if Slot.has(self, "--wingsweeptest") and not checking:      # the 3 x 3 room sweep (scripts/wing_sweep.gd)
		checking = true
		add_child(load("res://scripts/wing_sweep.gd").new())

## the lights the castle may tend at dusk and at night: those the room's hours ever light. One that is dark in every
## hour is worked by the room's own code (the storm through the great doors, an instrument's glow) and is left to it
func _tended() -> Array:
	var most := {}
	for l in data.lights:
		most[l.n] = maxf(most.get(l.n, 0.0), float(l.get("intensity", 0.0)))
	for m in data.moods:
		for n in m.lights:
			most[n] = maxf(most.get(n, 0.0), float(m.lights[n].get("intensity", 0.0)))
	var out := lights.keys().filter(func(n): return most.get(n, 0.0) > 0.0).map(func(n): return lights[n])
	# and the castle's own wall lanterns, hung where the web room had none (castle.gd, entrance_dress.gd)
	for l in find_children("*", "OmniLight3D", true, false):
		if l.has_meta("lantern") and not l in out:
			out.append(l)
	return out

## the small things to find, read and try in this room (scripts/discover.gd), or the one-off search for where they go
func _discoveries() -> void:
	var d: Node = load("res://scripts/discover_bake.gd" if Slot.has(self, "--discoverbake") else "res://scripts/discover.gd").new()
	d.name = "Discoveries"
	add_child(d)
	d.setup(self, id)

## the little things to keep, about one a room in fourteen rooms (scripts/trinkets.gd; J lists what you have kept)
func _trinkets() -> void:
	var t: Node = load("res://scripts/trinkets.gd").new()
	t.name = "Trinkets"
	add_child(t)
	t.setup(self, id)

## the web rooms' invisible click boxes (A.proxy) came through the export as plain white blocks standing in the room
## (the Study's ladder had a 3 m one). They are unlit, untextured white boxes: put them away, still there to aim at.
func _hide_proxies() -> void:
	for n in nodes.values():
		if not n is MeshInstance3D or n.mesh == null or n.mesh.get_surface_count() != 1:
			continue
		var m = n.get_active_material(0)
		if m is BaseMaterial3D and m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and m.albedo_texture == null \
				and m.albedo_color == Color.WHITE and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
				and not m.vertex_color_use_as_albedo and n.mesh.surface_get_array_len(0) == 24 and n.get_aabb().get_shortest_axis_size() > 0.05:
			n.visible = false
			n.set_meta("aim_hidden", true)

func _index(n: Node) -> void:
	if n is Node3D:
		nodes[str(n.name)] = n
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m is BaseMaterial3D:
				if n.mesh is ArrayMesh and n.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
					m.vertex_color_use_as_albedo = true
				if m.resource_name.begins_with("fx_add_"):
					m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
					n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
					n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if (m.emission_enabled and n.mesh.get_surface_count() == 1) or ["lampbracket", "lampcup", "lampfoot", "lampchain"].any(func(k): return str(n.name).begins_with(k)):      # (each lamp's: the second is lampcup2)
					# a lamp's own glass and bracket sit right by its light: shadowed, they throw a big black wedge down the wall
					n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_index(c)

# --- light and air

func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	LightLook.film(env)
	env.tonemap_exposure = ROOM_EXPOSURE.get(id, 1.0) * LightLook.EV
	env.ssao_radius = 0.6
	var sky := Sky.new()
	if data.start.has("sky"):
		sky_mat = ShaderMaterial.new()
		sky_mat.shader = load("res://shaders/wing_sky.gdshader")
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
	elif data.env != null:
		# the web room's own warm surroundings, for brass, copper and glass to reflect
		var g := ProceduralSkyMaterial.new()
		var c: Array = data.env
		g.sky_top_color = Color(c[0]).lightened(0.15)
		g.sky_horizon_color = Color(c[1]).lightened(0.15)
		g.ground_horizon_color = Color(c[1]).darkened(0.2)
		g.ground_bottom_color = Color(c[c.size() - 1])
		sky.sky_material = g
	else:
		sky = null
	if sky != null:
		env.sky = sky
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	LightLook.watch(self, env)
	if data.kit == "court" or id == "greenhouse":      # half of what you see is sky: it must not close the eye to the ground
		LightLook.eye(w, 0.3, 0.75, 1.1)
	else:
		LightLook.eye(w)

func _apply_env(e: Dictionary) -> void:
	env.tonemap_exposure = e.get("exposure", 1.0) * tune.exposure * LightLook.EV
	if e.has("bg"):
		# the web page shows its plain sky just as the numbers are, but here the tone mapper dims it: brighten to match
		env.background_color = Color(e.bg[0], e.bg[1], e.bg[2])
		# dim colours need lifting more than bright ones
		env.background_energy_multiplier = lerpf(1.5, 0.85, clampf(maxf(e.bg[0], maxf(e.bg[1], e.bg[2])), 0.0, 1.0))
	if sky_mat != null and e.has("sky"):
		for k in e.sky:
			var v = e.sky[k]
			if v is Array:
				if v.size() == 3:
					sky_mat.set_shader_parameter(k, v3(v))
			else:
				sky_mat.set_shader_parameter(k, v)
	if e.has("fog"):
		env.fog_enabled = true
		env.fog_light_color = colour(e.fog.color)
		env.fog_sky_affect = 0.0
		if e.fog.density > 0:
			# three.js thickens this fog with the square of the distance: matched to Godot's at about 30 m
			env.fog_density = e.fog.density * e.fog.density * 30.0
		else:
			env.fog_mode = Environment.FOG_MODE_DEPTH
			env.fog_depth_begin = e.fog.near
			env.fog_depth_end = e.fog.far
			env.fog_density = 0.9

func _lights() -> void:
	for l in data.lights:
		if not nodes.has(l.n):
			continue
		if l.type in ["hemisphere", "ambient"]:
			ambient_lights[l.n] = l.duplicate()
			continue
		var light: Light3D
		if l.type == "point":
			light = OmniLight3D.new()
		elif l.type == "spot":
			light = SpotLight3D.new()
		else:
			light = DirectionalLight3D.new()
			light.directional_shadow_max_distance = 40.0
		LightLook.lamp(light)
		light.shadow_bias = 0.04
		nodes[l.n].add_child(light)
		lights[l.n] = light
		set_light(l.n, l)
	_ambient()

## three.js fades a light as (1 - d/range)^decay; the library also falls off with the square, as Godot does
func set_light(n: String, l: Dictionary) -> void:
	if ambient_lights.has(n):
		ambient_lights[n].merge(l, true)
		return
	if not lights.has(n):
		return
	var light: Light3D = lights[n]
	if l.has("color"):
		light.light_color = colour(l.color)
		if not (light is DirectionalLight3D) and data.kit != "court":
			light.light_color = light.light_color.lerp(LAMP_WHITE, 0.3 if data.physical else 0.12)      # the eye's white balance: a flame is amber, not orange
		if style != null and not (light is DirectionalLight3D):
			light.light_color = style.light(light.light_color)
			if data.kit == "halls" and light.light_color.s < 0.3 and light.light_color.h < 0.16:      # no style's lamps are as white as daylight: the two must differ
				light.light_color = light.light_color.lerp(COZY_LAMP, 0.45)
	if l.has("intensity"):
		var energy: float = l.intensity * tune.light
		if data.physical:
			energy /= PI
		elif not light is DirectionalLight3D:
			energy *= LAMP_GAIN
		if light is DirectionalLight3D and data.kit in ["halls", "tower"] and l.intensity > 0.3 and light.light_color.b < light.light_color.r * 1.15:
			energy *= 2.2 if data.kit == "halls" else 4.0      # the sun against the fill (LightLook.FILLS): sunlit and shaded are stops apart
		if extra != null and extra.has_method("light_scale"):      # a room's own balance by hour (the Entrance Hall's)
			energy *= extra.light_scale(n)
		if style != null and not (light is DirectionalLight3D):
			energy *= style.energy()
		if light is DirectionalLight3D and data.kit == "court" and light.light_color.b < light.light_color.r * 1.1:
			energy *= 3.0      # out of doors the sun is the light and the sky only fills its shadows
		light.light_energy = energy
		light.visible = energy > 0.001
		light.set_meta("energy", energy)
		if not _setting_mood:
			light.set_meta("hand", Engine.get_process_frames())      # lit or put out by something you did (rhythm.gd)
	if l.has("range"):
		var far: float = l.range if l.range > 0 else 14.0
		if light is OmniLight3D:
			light.omni_range = far
			light.omni_attenuation = 2.0 if data.physical else LAMP_FALL
		elif light is SpotLight3D:
			light.spot_range = far
			light.spot_attenuation = 2.0 if data.physical else LAMP_FALL
			light.spot_angle = l.angle / 2.0
	if l.has("shadow"):
		light.shadow_enabled = l.shadow or (light is OmniLight3D and l.get("intensity", 0.0) > (8.0 if data.physical else 1.2))
	if l.has("dir") and (light is DirectionalLight3D or light is SpotLight3D):
		var d := v3(l.dir)
		if d.length() > 0.1:
			light.top_level = false
			light.global_basis = Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT)
	light.light_specular = 0.4

func _ambient() -> void:
	var sum := Vector3.ZERO     # linear
	for n in ambient_lights:
		var l: Dictionary = ambient_lights[n]
		var c := v3(l.color)
		if l.type == "hemisphere":
			c = (c + v3(l.ground)) * 0.5
		sum += c * float(l.intensity) / (PI if data.physical else 1.0)
	if data.env != null:
		var m := Color(data.env[1]).srgb_to_linear()
		var dim := 1.0 if mood < 0 or data.moods[mood].env.get("exposure", 1.0) < 1.1 else 0.5
		sum += Vector3(m.r, m.g, m.b) * 0.22 * dim
	sum *= tune.ambient
	if data.kit == "court":      # by day the sky fills the shadows and no more; by night it hardly does
		var sun := 0.0
		for n in lights:
			if lights[n] is DirectionalLight3D and lights[n].light_color.b < lights[n].light_color.r * 1.1:
				sun = maxf(sun, lights[n].light_energy)
		var day := smoothstep(0.1, 2.5, sun)
		sum *= lerpf(0.5, 0.7, day)
		env.background_energy_multiplier = lerpf(0.6, 1.55, day)
	if data.kit != "court":
		sum *= Vector3(1.04, 1.0, 0.92)      # bounced light indoors a shade warmer, off the wood and the lamps
	env.ambient_light_color = Color(sum.x, sum.y, sum.z).linear_to_srgb()
	if style != null:
		env.ambient_light_color = style.ambient(env.ambient_light_color)
	env.ambient_light_energy = 1.0

var _setting_mood := false

func set_mood(i: int, quiet := false) -> void:
	if i < 0 or i >= data.moods.size():
		return
	_setting_mood = true
	_set_mood(i, quiet)
	_setting_mood = false

## does it rain, now that this look is set? A look you chose says so itself, if it speaks of the weather at all; one the room
## takes to follow the sky, or one that names only an hour (the kitchen's baking morning, a hall's daylight), leaves that to
## the castle's weather.
## (Walking through the kitchen or the Study in the rain used to dry the whole castle: everyone went back out.)
func _wet(look: String, following: bool) -> bool:
	if Weather.live(self) and (following or Weather.MOODS.get(look, [""])[0] == ""):
		return Weather.kind(self) in ["drizzle", "rain", "storm"]
	return RainyDay.is_rain(look)

func _set_mood(i: int, quiet: bool) -> void:
	mood = i
	var m: Dictionary = data.moods[i]
	if court_sky != null:      # a courtyard's hour and weather are two choices
		m = court_sky.both(m)
	_apply_env(m.env)
	for n in m.lights:
		set_light(n, m.lights[n])
	_ambient()
	for n in m.looks:
		var l: Dictionary = m.looks[n]
		if nodes.has(n):
			nodes[n].visible = l.v > 0.5
			_look(n, l.a, l.e, l.c)
	for p in puffs:
		if m.looks.has(p.id):
			p.mat.set_shader_parameter("opacity", m.looks[p.id].a)
	for w in windows:
		w.set_shader_parameter("uRain", {"drizzle": 0.3, "rain": 0.6, "storm": 1.0}.get(m.id if RainyDay.is_rain(str(m.id)) or not Weather.live(self) else Weather.kind(self), 0.2))
	_mood_sky(str(m.id))
	if extra != null and extra.has_method("mood"):
		extra.mood(m.id)
	if court_sky != null and court_sky != extra:
		court_sky.mood(m.id)
	if weather != null:
		weather.chose(data.moods[i].id)
	if not quiet and m.toast != "":
		say(m.toast, 3.6)
	elif not quiet:
		say(m.label, 2.0)
	_ambient_sound(m.id)
	RainyDay.set_raining(_wet(str(m.id), weather != null and weather.applying))
	_folk_weather()

## the weather turned while the room kept its look (the kitchen, Elenwë's room and the Study go by the hour): the panes and the people
func weather_turned() -> void:
	for w in windows:
		w.set_shader_parameter("uRain", {"drizzle": 0.3, "rain": 0.6, "storm": 1.0}.get(Weather.kind(self), 0.2))
	RainyDay.set_raining(Weather.kind(self) in ["drizzle", "rain", "storm"])
	_folk_weather()

func _folk_weather() -> void:
	var folk = get_node_or_null("Residents")      # people come in out of the rain, or go back out
	if folk != null and folk.has_method("weather"):
		folk.weather(RainyDay.raining())

## the windows' sky for a mood that names an hour; any other mood (rain, fog, a room's own) leaves the sky to the castle's
## clock (_clock_sky), as rooms with no moods have it all the time
const MOOD_SKY := {"time_dawn": [0.35, 0.8], "time_day": [1.0, 0.0], "day": [1.0, 0.0], "morning": [1.0, 0.0], "morning_bake": [1.0, 0.0],
	"work": [1.0, 0.0], "time_golden": [0.0, 1.0], "time_gold": [0.0, 1.0], "gold": [0.0, 1.0], "time_night": [0.0, 0.0], "time_moon": [0.0, 0.0],
	"night": [0.0, 0.0], "night_embers": [0.0, 0.0], "lamplight": [0.0, 0.0], "fireside": [0.0, 0.0]}
var sky_from_clock := true
var court_sky: Node3D = null      # a courtyard's hour and weather (court_sky.gd): its `hour` and `weather` are the moods chosen
var _sky_wait := 0.0

func _mood_sky(id: String) -> void:
	sky_from_clock = not MOOD_SKY.has(id)
	if sky_from_clock:
		_sky_wait = 0.0
		_clock_sky(0.0)
		return
	for w in windows:
		w.set_shader_parameter("uDay", MOOD_SKY[id][0])
		w.set_shader_parameter("uGold", MOOD_SKY[id][1])
		w.set_shader_parameter("uLight", WindowSky.light(MOOD_SKY[id][0], MOOD_SKY[id][1]))
		w.set_shader_parameter("uWarm", 0.55 * (1.0 - MOOD_SKY[id][0]) * (1.0 - MOOD_SKY[id][1]))

## the windows follow the castle's hour (scripts/window_sky.gd): checked twice a second, the sky moves slowly enough
func _clock_sky(dt: float) -> void:
	_sky_wait -= dt
	if _sky_wait > 0.0 or windows.is_empty() or not sky_from_clock:
		return
	_sky_wait = 0.5
	var h := float(CastleTime.at(self).get("hour", 12.0))
	for w in windows:
		WindowSky.apply(w, h, RainyDay.raining())

## fade, glow and tint of one object, without disturbing others that share its material
func _look(n: String, alpha: float, energy: float, tint = null) -> void:
	var node = nodes.get(n)
	if node == null:
		return
	for c in node.get_children():
		if c.has_meta("soft") and c.get_meta("soft") == "line":
			var lm: StandardMaterial3D = c.material_override
			lm.albedo_color.a = alpha
		elif c.has_meta("soft"):
			var sm: ShaderMaterial = c.material_override
			if c.get_meta("soft") == "glow":
				var plain: bool = tint == null or (tint[0] > 0.98 and tint[1] > 0.98 and tint[2] > 0.98)
				sm.set_shader_parameter("strength", alpha * (0.45 if c.get_meta("plain", false) else 1.3))
				if tint != null and not plain:
					sm.set_shader_parameter("tint", v3(tint))
			else:
				sm.set_shader_parameter("opacity", alpha)
	if not node is MeshInstance3D or node.mesh == null:
		return
	if not base.has(n):
		var list := []
		for i in node.mesh.get_surface_count():
			var src: Material = node.mesh.surface_get_material(i)
			if src is BaseMaterial3D and not src.resource_name.begins_with("fx_shader"):    # those have their own stand-ins
				var m: BaseMaterial3D = src.duplicate()
				node.set_surface_override_material(i, m)
				list.append({"m": m, "energy": m.emission_energy_multiplier, "e0": 0.0, "mode": m.transparency})
		base[n] = {"list": list, "e0": looks.get(n, {}).get("e0", energy)}
	for s in base[n].list:
		var m: BaseMaterial3D = s.m
		if alpha >= 0.0:
			m.albedo_color.a = alpha
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 0.995 else s.mode
		if tint != null:
			var c := colour(tint)
			m.albedo_color = Color(c.r, c.g, c.b, m.albedo_color.a)
		if m.emission_enabled and base[n].e0 > 0.001:
			m.emission_energy_multiplier = s.energy * energy / base[n].e0

func _shaders() -> void:
	var by_name := {}
	for s in data.shaders:
		by_name[s.name] = s
	if by_name.is_empty():
		return
	var made := {}
	for n in nodes:
		var node = nodes[n]
		if not node is MeshInstance3D or node.mesh == null:
			continue
		for i in node.mesh.get_surface_count():
			var m: Material = node.mesh.surface_get_material(i)
			if m == null or not by_name.has(m.resource_name):
				continue
			var s: Dictionary = by_name[m.resource_name]
			if not made.has(s.name):
				made[s.name] = _fx(s)
			var look: Material = made[s.name]
			if s.kind == "window" and id == "library":
				look = _window(node)
			node.set_surface_override_material(i, look)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _fx(s: Dictionary) -> Material:
	if s.kind == "fire":
		var f := ShaderMaterial.new()
		f.shader = load("res://shaders/fire.gdshader")
		return f
	if s.kind == "water":
		var w := ShaderMaterial.new()
		w.shader = load("res://shaders/pond.gdshader")
		w.set_shader_parameter("deep", colour(s.deep))
		if not has_meta("ponds"):
			set_meta("ponds", [])
		get_meta("ponds").append(w)      # the rain rings them (court_sky.gd)
		return w
	if s.kind == "window":
		var g := StandardMaterial3D.new()
		g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		g.cull_mode = BaseMaterial3D.CULL_DISABLED
		g.albedo_color = Color(0.07, 0.12, 0.17)
		return g
	# light beams and other web-only effects: left clear
	var none := StandardMaterial3D.new()
	none.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	none.albedo_color = Color(0, 0, 0, 0)
	return none

## The halls' and little rooms' windows (make_maze_rooms.py "win" boxes) were flat pale panes: give them the library's glass,
## rain on it when the castle has rain, the firs beyond.
func _hall_windows() -> void:
	if data.kit != "halls":
		return
	var wet := 0.35 if RainyDay.raining() else 0.12
	var lit := []      # the daylight and moonlight that comes in at each (window_light.gd)
	var panes := nodes.duplicate()
	if has_node("Polish"):      # and the windows the lived-in pass put in (make_room_polish.py window())
		for c in $Polish.get_children():
			if str(c.name).begins_with("win_pane"):
				panes[str(c.name)] = c
	for n in panes:
		var node = panes[n]
		if not node is MeshInstance3D or node.mesh == null or not str(n).begins_with("win") or str(n).begins_with("winfr") or str(n).begins_with("winsl"):
			continue
		var m := _window(node)
		var box: AABB = node.mesh.get_aabb()
		var thin_x: bool = box.size.x < box.size.z
		if thin_x:
			m.set_shader_parameter("uT", Vector3(0, 0, 1))
		# which wall is it in? Sea to the south and east, forest to the north and west (design bible 5.1), the same two views every window
		# showed as a noisy blue-grey blob before
		var mid: Vector3 = to_local(node.global_transform * box.get_center())
		var room_w: float = float(data.grid.nx) * float(data.grid.cell)
		var room_d: float = float(data.grid.nz) * float(data.grid.cell)
		var sea: bool = (mid.x > room_w * 0.5) if thin_x else (mid.z > room_d * 0.5)
		if str(n).begins_with("win_sea"):      # a sea window is on the sea whichever wall it is in
			sea = true
			m.set_shader_parameter("uNoForest", 1.0)
		m.set_shader_parameter("uMirror", 1.0)
		m.set_shader_parameter("uSide", 1.0 if thin_x else 0.0)
		m.set_shader_parameter("uSea", 1.0 if sea else 0.0)
		m.set_shader_parameter("uForest", 0.0 if sea else 1.0)
		m.set_shader_parameter("uRain", wet)
		node.material_override = m
		var into := (-1.0 if mid.x > room_w * 0.5 else 1.0) if thin_x else (-1.0 if mid.z > room_d * 0.5 else 1.0)
		var e := {"at": mid, "dir": Vector3(into, 0, 0) if thin_x else Vector3(0, 0, into),
			"w": maxf(box.size.x, box.size.z), "h": box.size.y, "node": node}
		# a pane laid on a wall with no opening behind it: its light throws no shadow (the wall would stop it all), and goes out
		# with the pane where a room's own script puts a real window in its place
		if str(n).begins_with("win_pane") or str(n).begins_with("win_sea"):
			e.pane = node
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# a row of slits (a belfry's louvres) lets in one light between them, not one each
		if e.w < 0.3 and lit.any(func(o): return o.dir == e.dir and o.w < 0.3 and o.at.distance_to(e.at) < 1.0):
			continue
		lit.append(e)
	daylit = lit

const GLASS := {"kitchen": ["n349"]}      # a hand-made room's window that is its own picture
var daylit := []           # the windows the day comes in at (_daylight)
var _panes := []           # every pane given the sky (_window)

## every window lets in the sky and the sun (window_light.gd): the halls' own, and those the rooms' scripts have set into
## their walls since, which had a fixed spotlight each at most. Last, once every window is where it will stay
func _daylight() -> void:
	var back := global_transform.affine_inverse()
	var mid := Vector3(float(data.grid.x0) + float(data.grid.nx) * float(data.grid.cell) * 0.5, 0.0, float(data.grid.z0) + float(data.grid.nz) * float(data.grid.cell) * 0.5)
	var list := daylit.filter(func(e): return e.node.is_visible_in_tree() or not e.has("pane"))
	if id != "library" and data.kit != "court":      # (the library keeps its own soft window light, FWI-268)
		for node: MeshInstance3D in _panes + GLASS.get(id, []).filter(func(n): return nodes.has(n)).map(func(n): return nodes[n]):
			if not is_instance_valid(node) or not node.is_visible_in_tree() or daylit.any(func(e): return e.node == node):
				continue
			var t: Transform3D = back * node.global_transform
			var box := node.mesh.get_aabb()
			var n := (t.basis.x if box.size.x < box.size.z else t.basis.z).normalized()
			n = Vector3(n.x, 0.0, n.z).normalized()
			var at: Vector3 = t * box.get_center()
			if n.length() < 0.5:
				continue
			if n.dot(mid - at) < 0.0:
				n = -n
			if absf(n.x) > 0.99 or absf(n.z) > 0.99:
				n = n.round()
			list.append({"at": at, "dir": n, "w": maxf(box.size.x, box.size.z), "h": box.size.y, "node": node, "pane": node})
	if list.is_empty():
		return
	for l in find_children("window_day*", "SpotLight3D", true, false):      # the fixed suns these take the place of
		load("res://scripts/light_look.gd").reach(l, 0)
		l.light_volumetric_fog_energy = 0.0
		l.shadow_enabled = false
	var wl: Node = load("res://scripts/window_light.gd").new()
	add_child(wl)
	wl.setup(self, list)

func _window(node: MeshInstance3D) -> ShaderMaterial:
	_panes.append(node)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/wing_window.gdshader")
	if data.kit == "halls":      # a generated pane has no UVs (or a box's, six faces to a picture): the glass reads 0 to 1 across it
		node.mesh = load("res://scripts/uv_lay.gd").pane(node.mesh)
	var box := node.mesh.get_aabb()
	m.set_shader_parameter("uSize", Vector2(maxf(box.size.x, box.size.z), box.size.y))
	m.set_shader_parameter("uT", node.global_basis.x.normalized())
	windows.append(m)
	return m

func _soft(kind: String, n: String, mat: ShaderMaterial, mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta("soft", kind)
	m.extra_cull_margin = 2.0
	nodes[n].add_child(m)
	return m

func _glows() -> void:
	for g in data.glows:
		if not nodes.has(g.n):
			continue
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/glow.gdshader")
		var plain: bool = g.color[0] > 0.98 and g.color[1] > 0.98 and g.color[2] > 0.98
		m.set_shader_parameter("tint", Vector3(1.0, 0.42, 0.1) if plain else v3(g.color))
		m.set_shader_parameter("strength", g.alpha * (0.45 if plain else 1.3))
		m.set_shader_parameter("sharpness", 2.2)
		var q := QuadMesh.new()
		q.center_offset = Vector3(0.5 - g.center[0], 0.5 - g.center[1], 0)
		_soft("glow", g.n, m, q).set_meta("plain", plain)
	var pictures := {}      # a picture is decoded once, however many sprites wear it (the kitchen's steam: hundreds)
	for s in data.sprites:
		var pic: String = s.get("image", "")
		if pic == "" and s.has("pic"):
			pic = data.pictures[int(s.pic)]
		if not nodes.has(s.n) or pic == "":
			continue
		if not pictures.has(pic):
			var img := Image.new()
			img.load_png_from_buffer(Marshalls.base64_to_raw(pic))
			img.generate_mipmaps()
			pictures[pic] = ImageTexture.create_from_image(img)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/wing_sprite.gdshader")
		m.set_shader_parameter("picture", pictures[pic])
		m.set_shader_parameter("tint", v3(s.color))
		m.set_shader_parameter("opacity", s.alpha)
		_soft("sprite", s.n, m, QuadMesh.new())

func floats(b: String) -> PackedFloat32Array:
	return Marshalls.base64_to_raw(b).to_float32_array()

func point_material(size: float, attenuate: bool, tint: Vector3, opacity: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/wing_point.gdshader")
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("attenuate", attenuate)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("opacity", opacity)
	return m

func dots(count: int, mat: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = count
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-80, -80, -80), Vector3(160, 160, 160))
	return i

func _points() -> void:
	for p in data.points:
		if not nodes.has(p.n):
			continue
		var t := colour(p.get("color", [1, 1, 1]))
		var tint := Vector3(t.r, t.g, t.b)
		var size: float = p.get("size", 0.06)    # points drawn by a web shader keep their size to themselves
		if p.has("puff"):
			var u: Dictionary = p.puff
			var mat := point_material(size, true, tint, p.opacity)
			var d := dots(u.count, mat)
			for i in u.count:
				d.multimesh.set_instance_color(i, Color.WHITE)
			d.set_meta("soft", "point")
			nodes[p.n].add_child(d)
			puffs.append({"id": p.n, "u": u, "d": d, "mat": mat})
			continue
		var pos := floats(p.pos)
		var col := floats(p.col) if p.col != "" else PackedFloat32Array()
		var count := pos.size() / 3
		var mat := point_material(size, p.attenuate, tint, p.get("opacity", 1.0))
		if not p.attenuate:
			# specks a few pixels wide fade away without a little help
			mat.set_shader_parameter("size", size * 1.4)
			mat.set_shader_parameter("glow", 1.8)
		var d := dots(count, mat)
		for i in count:
			d.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2])))
			var c := Color.WHITE
			if not col.is_empty():
				c = Color(col[i * 3], col[i * 3 + 1], col[i * 3 + 2])
			d.multimesh.set_instance_color(i, c)
		d.set_meta("soft", "point")
		nodes[p.n].add_child(d)
	for l in data.lines:
		if not nodes.has(l.n):
			continue
		var pos := floats(l.pos)
		var pts := PackedVector3Array()
		for i in pos.size() / 3:
			pts.append(Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]))
		if pts.size() < 2:
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES if l.segments else Mesh.PRIMITIVE_LINE_STRIP, arrays)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var c := colour(l.color)
		m.albedo_color = Color(c.r, c.g, c.b, l.opacity)
		var i := MeshInstance3D.new()
		i.mesh = mesh
		i.material_override = m
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.set_meta("soft", "line")
		nodes[l.n].add_child(i)

func _instances() -> void:
	for e in data.instances:
		var src = nodes.get(e.n + "_src")
		if src == null or not src is MeshInstance3D:
			continue
		var a := floats(e.matrices)
		var c := floats(e.colors)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var mesh: Mesh = src.mesh.duplicate()
		for i in mesh.get_surface_count():
			var m: Material = mesh.surface_get_material(i)
			if m is BaseMaterial3D:
				var own: BaseMaterial3D = m.duplicate()
				own.vertex_color_use_as_albedo = true
				mesh.surface_set_material(i, own)
		mm.mesh = mesh
		mm.instance_count = e.count
		for i in e.count:
			var o: int = i * 16
			mm.set_instance_transform(i, Transform3D(Basis(Vector3(a[o], a[o + 1], a[o + 2]), Vector3(a[o + 4], a[o + 5], a[o + 6]),
				Vector3(a[o + 8], a[o + 9], a[o + 10])), Vector3(a[o + 12], a[o + 13], a[o + 14])))
			mm.set_instance_color(i, Color(c[i * 3], c[i * 3 + 1], c[i * 3 + 2]))     # linear, as vertex colours are read
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		nodes[e.n].add_child(inst)
		src.visible = false

# --- using things

func busy(i: int) -> bool:
	return plays.any(func(p): return p.i == i)

## Use thing number i: play what the web room did the next time round.
func use(i: int) -> void:
	var t: Dictionary = data.ix[i]
	if t.steps.is_empty() or busy(i):
		return
	preload("res://scripts/spell_sources.gd").on_use(self, i)      # a book, a board or a teacher may teach you a spell
	# some things a room's own code works out afresh each time (brewing, herb beds)
	if extra != null and extra.has_method("owns") and extra.owns(i):
		if close_look != null and busy(i) == false:
			close_look.used(i, {"label": labels[i], "lights": [], "tracks": [], "events": []})
		extra.take(i)
		return
	var k: int = cursor[i]
	if k >= t.steps.size():
		k = clampi(int(t.loop), 0, t.steps.size() - 1)
	# play the time that starts from what the thing says now
	if str(t.steps[k].label) != str(labels[i]):
		for j in range(t.steps.size() - 1, -1, -1):
			if str(t.steps[j].label) == str(labels[i]):
				k = j
				break
	cursor[i] = k + 1
	var step: Dictionary = t.steps[k]
	if seats != null:
		step = seats.seated_step(i, step)      # "sit on the bench" sits you down (seats.gd)
	var play := {"i": i, "k": k, "step": step, "t": 0.0, "e": 0, "was_labels": {}, "was_enabled": {}, "lights": {}}
	for l in step.lights:
		if lights.has(l.n):
			play.lights[l.n] = lights[l.n].get_meta("energy", 0.0)
	plays.append(play)
	if touches != null:
		touches.used(i, step)
	if close_look != null:
		close_look.used(i, step)
	if extra != null and extra.has_method("used"):
		extra.used(i, step)
	player.follow(i, step, play)

## only the movements of one recorded use, without its words
func mime(i: int, k: int) -> void:
	var step: Dictionary = data.ix[i].steps[k].duplicate()
	step.merge({"events": [], "labels": {}, "enabled": {}, "lights": []}, true)
	step.erase("grid")
	plays.append({"i": -1, "k": k, "step": step, "t": 0.0, "e": 0, "was_labels": {}, "was_enabled": {}, "lights": {}})

func _step_play(p: Dictionary, dt: float) -> bool:
	p.t += dt
	var step: Dictionary = p.step
	var events: Array = step.events
	while p.e < events.size() and events[p.e].t <= p.t:
		_event(events[p.e])
		p.e += 1
	for tr in step.tracks:
		_track(tr, p.t)
	var end: bool = p.t >= step.dur
	for l in step.lights:
		if lights.has(l.n):
			var w := clampf(p.t / maxf(step.dur, 0.1), 0.0, 1.0)
			var goal: float = l.intensity * tune.light / (PI if data.physical else 1.0)
			var light: Light3D = lights[l.n]
			light.light_color = colour(l.color)
			light.light_energy = lerpf(p.lights[l.n], goal, w)
			light.visible = light.light_energy > 0.001
			if end:
				light.set_meta("energy", goal)
	if not end:
		return false
	while p.e < events.size():
		_event(events[p.e])
		p.e += 1
	for key in step.labels:
		p.was_labels[int(key)] = labels[int(key)]
		labels[int(key)] = step.labels[key]
	for key in step.enabled:
		p.was_enabled[int(key)] = enabled[int(key)]
		enabled[int(key)] = step.enabled[key]
	if step.has("grid"):
		for i in ([step.only] if step.has("only") else range(step.grid.size())):
			data.grid.levels[i].cells = step.grid[i]
		if player.seat.is_empty() and player.ride.is_empty():
			player._step_clear()
	return true

func _track(tr: Dictionary, t: float) -> void:
	var node = nodes.get(tr.n)
	if node == null:
		return
	var keys: Array = tr.k
	var i := 0
	while i < keys.size() - 1 and keys[i + 1][0] <= t:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[mini(i + 1, keys.size() - 1)]
	var w := clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0) if b[0] > a[0] else 0.0
	var q := Quaternion(a[4], a[5], a[6], a[7]).normalized().slerp(Quaternion(b[4], b[5], b[6], b[7]).normalized(), w)
	var s := Vector3(a[8], a[9], a[10]).lerp(Vector3(b[8], b[9], b[10]), w)
	for j in 3:
		if absf(s[j]) < 0.00001:
			s[j] = 0.00001
	var pos := Vector3(a[1], a[2], a[3]).lerp(Vector3(b[1], b[2], b[3]), w)
	var moving := false
	var fading := false
	for key in keys:
		for j in range(1, 11):
			if absf(key[j] - keys[0][j]) > 0.0005:
				moving = true
		if absf(key[12] - keys[0][12]) > 0.01 or absf(key[13] - keys[0][13]) > 0.01:
			fading = true
	if moving:
		node.transform = Transform3D(Basis(q) * Basis.from_scale(s), pos)
	node.visible = (a if w < 1.0 else b)[11] > 0.5
	if fading:
		if not looks.has(tr.n):
			looks[tr.n] = {"e0": keys[0][13]}
		_look(tr.n, lerpf(a[12], b[12], w), lerpf(a[13], b[13], w))

func _event(e: Dictionary) -> void:
	log_events.append(e)
	if e.type == "toast":
		if "journal" in e.text:
			keep(e.text.split("\n")[0])
		say(e.text, 4.5)
	elif e.type == "secret":
		secrets[e.text] = true
		keep(e.get("journal", e.text))
		found.text = "✦"
		say(e.text, 6.0)
		if extra != null and extra.has_method("secret"):
			extra.secret(e.text)
	elif e.type == "read":
		read(e.pages)
	elif e.type == "sfx":
		sfx(e.name, e.get("variants", 0), e.get("db", 0.0), e.get("rate", 1.0))
	elif e.type == "go":
		if e.has("via"):
			Castle.travel(self, e.via)
		else:
			go(e.to)

func keep(line: String, own_voice := false) -> void:
	if not own_voice:      # a line the room wrote itself (a web-room secret): into your journal at home as it stands
		Journal.add(self, id, "w:%d" % line.hash(), line, "secret")
	if not line in journal:
		journal.append(line)
		if extra != null and extra.has_method("kept"):
			extra.kept(line)
		else:
			_remember()

## The other rooms' secrets and journal lines, kept while the game runs and in user://wings.json, as the web pages keep
## them in the browser: room -> {"journal", "secrets"}. A self-check starts with none and leaves the file alone.
const FOUND := "user://wings.json"
static var memory := {}

func _recall() -> void:
	if memory.is_empty() and not Slot.testing(self) and FileAccess.file_exists(FOUND):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(FOUND))
		if saved is Dictionary:
			memory = saved
	if (extra != null and extra.has_method("kept")) or not memory.get(id) is Dictionary:
		return
	journal = memory[id].get("journal", []).duplicate()
	for s in memory[id].get("secrets", []):
		secrets[s] = true
	if not secrets.is_empty():
		found.text = "✦"
	if extra != null and extra.has_method("recalled"):
		extra.recalled()

func _remember() -> void:
	memory[id] = {"journal": journal.duplicate(), "secrets": secrets.keys()}
	if Slot.testing(self):
		return
	var f := FileAccess.open(FOUND, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(memory))

## J: what you have found here
func open_journal() -> void:
	var text := "[font_size=26]Your journal, %s[/font_size]\n\n" % data.title.to_lower().trim_prefix("the ")
	if journal.is_empty():
		text += "Nothing written down yet. The place is quiet and has plenty to say if you wait."
	for line in journal:
		text += "• %s\n\n" % line
	if extra != null and extra.has_method("journal_foot"):
		text += extra.journal_foot()
	var errands: String = load("res://scripts/quests.gd").page(self)
	var book: Array = [text, errands] if errands != "" else [text]
	read(book + Trinkets.pages(self))      # then the little things you have kept, if any

func go(to: String) -> void:
	if Castle.go(self, to):
		return
	if to in ROOMS:
		Slot.change_scene(self, "res://scenes/wings/%s.tscn" % to)
	elif to in EXITS.get(id, []):
		leave()
	else:
		say("The way is stuck. Not that way, not yet.", 3.6)

func leave() -> void:
	Slot.change_scene(self, "res://main.tscn")

# --- sound

## "../name" is one of the circle room's own recordings in audio/, shared rather than copied
static func wing_sound(file: String) -> String:
	return "res://audio/%s.ogg" % file.trim_prefix("../") if file.begins_with("../") else "res://audio/wings/%s.ogg" % file

func sfx(file: String, variants: int, db: float, rate: float) -> void:
	if variants > 0:
		file = file.left(-1) + str(randi() % variants + 1)
	var path := wing_sound(file)
	if not ResourceLoader.exists(path):
		return
	var s := AudioStreamPlayer.new()
	s.stream = load(path)
	s.volume_db = db - 4.0
	s.pitch_scale = clampf(rate, 0.1, 4.0)
	add_child(s)
	s.finished.connect(s.queue_free)
	s.play()

# the beds, what is heard now and then, and the music (room_air.gd, music.gd)
func _ambient_sound(mood_id: String) -> void:
	if air == null:
		air = load("res://scripts/room_air.gd").new()
		air.room = self
		add_child(air)
		var music: Node = load("res://scripts/music.gd").new()
		music.room = self
		add_child(music)
	var table: Dictionary = AMBIENT.get(id, {})
	var list: Array = (table.get("", []) + table.get(mood_id, [])).map(func(e): return [wing_sound(e[0]), e[1]])
	air.bed(style.beds(list) if style != null else list)

# --- words on screen

func _label(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	l.add_theme_color_override("font_color", Color(0.95, 0.91, 0.81))
	# an outline as well as the shadow, so the words hold over a bright window or a white sconce (IC-8)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.85))
	l.add_theme_constant_override("outline_size", 5)

func _card(border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.1, 0.07, 0.04, 0.86)
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(12)
	s.set_content_margin_all(18)
	return s

func _ui() -> void:
	add_child(ui)
	var title := title_label
	title.text = data.title + ("\n" + data.where if data.where != "" else "")
	title.position = Vector2(16, 12)
	_label(title, 24)      # design bible 13 'Art identity': titles in IM Fell English, reading text 20-22, nothing under 16
	title.add_theme_font_override("font", load("res://art/fonts/IMFellEnglish-Regular.ttf"))
	ui.add_child(title)
	found.position = Vector2(16, 80)
	_label(found, 18)
	ui.add_child(found)
	dot.color = Color(1.0, 0.94, 0.82, 0.7)
	dot.size = Vector2(5, 5)
	ui.add_child(dot)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	ui.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_bottom = -70
	_label(hint, 22)
	# the same backing as the spoken lines, or it cannot be read over pale things (FWI-125)
	var back := _card(Color(0.94, 0.84, 0.63, 0.3))
	back.content_margin_top = 5
	back.content_margin_bottom = 5
	hint.add_theme_stylebox_override("normal", back)
	for l in [title, found]:
		l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.85))
		l.add_theme_constant_override("outline_size", 5)
	toast_box.add_theme_stylebox_override("panel", _card(Color(0.94, 0.84, 0.63, 0.4)))
	toast.bbcode_enabled = true
	toast.fit_content = true
	toast.custom_minimum_size = Vector2(600, 0)
	toast.add_theme_font_size_override("normal_font_size", 19)
	toast.add_theme_font_size_override("italics_font_size", 19)
	toast.add_theme_color_override("default_color", Color(0.95, 0.91, 0.81))
	toast_box.add_child(toast)
	ui.add_child(toast_box)
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_box.offset_top = 110
	toast_box.visible = false
	panel.color = Color(0.02, 0.01, 0.0, 0.55)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.visible = false
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(middle)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card(Color(0.85, 0.72, 0.47)))
	middle.add_child(card)
	var rows := VBoxContainer.new()
	card.add_child(rows)
	page.bbcode_enabled = true
	page.custom_minimum_size = Vector2(620, 520)
	page.add_theme_font_size_override("normal_font_size", 20)
	page.add_theme_font_size_override("italics_font_size", 20)
	page.add_theme_font_size_override("bold_font_size", 20)
	page.add_theme_color_override("default_color", Color(0.95, 0.91, 0.81))
	rows.add_child(page)
	_label(page_foot, 16)
	page_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(page_foot)
	ui.add_child(panel)

func speak_line(who: String, text: String) -> void:   # a resident's line, in the wing's subtitle (residents.gd)
	say("%s   %s" % [who, text], 6.0)

func say(text: String, seconds: float) -> void:
	toast.text = "[center]%s[/center]" % text
	toast_box.visible = true
	toast_box.reset_size()
	toast_t = seconds

func read(what: Array) -> void:
	pages = what
	page_i = 0
	_page()
	panel.visible = true

func _page() -> void:
	page.text = pages[page_i]
	page.scroll_to_line(0)
	page_foot.text = "E or Esc to close" if pages.size() < 2 else "← →  page %d of %d  ·  E or Esc to close" % [page_i + 1, pages.size()]

func turn(d: int) -> void:
	if page_i + d >= pages.size():
		close_page()
	elif page_i + d >= 0:
		page_i += d
		_page()

func close_page() -> void:
	panel.visible = false

# --- every frame

func _process(dt: float) -> void:
	dt = minf(dt, maxf(0.1, DebugFilm.max_step))
	clock += dt
	toast_t = maxf(0.0, toast_t - dt)
	toast_box.modulate.a = clampf(toast_t * 2.0, 0.0, 1.0)
	toast_box.visible = toast_t > 0.0
	var moving := {}
	for p in plays:
		for tr in p.step.tracks:
			moving[tr.n] = true
	for s in spins:
		if not moving.has(s.id):
			s.n.quaternion = (Quaternion(s.axis, s.rate * dt) * s.n.quaternion).normalized()
	for n in sways:
		if moving.has(n):
			continue
		var s: Dictionary = sways[n]
		var count: int = s.k.size()
		var f := pingpong(clock / s.dt, count - 1.001)
		var a: Array = s.k[int(f)]
		var b: Array = s.k[int(f) + 1]
		var w := f - int(f)
		var q := Quaternion(a[3], a[4], a[5], a[6]).normalized().slerp(Quaternion(b[3], b[4], b[5], b[6]).normalized(), w)
		nodes[n].transform = Transform3D(Basis(q) * Basis.from_scale(Vector3(a[7], a[8], a[9])), Vector3(a[0], a[1], a[2]).lerp(Vector3(b[0], b[1], b[2]), w))
	for p in plays.duplicate():
		if _step_play(p, dt):
			plays.erase(p)
	for p in puffs:
		_puff(p)
	_clock_sky(dt)

# K.puffs in web/towers/kit.js
func _puff(p: Dictionary) -> void:
	var u: Dictionary = p.u
	var d: MultiMeshInstance3D = p.d
	for i in u.count:
		var seed_: float = u.seed[i]
		var ph := fmod(clock * u.speed + seed_, 1.0)
		var a := seed_ * 43.7
		var at := Vector3(u.base[0] + sin(a + clock * 0.6) * u.spread * ph * 1.4 + cos(a * 2.1) * u.spread * 0.5,
			u.base[1] + ph * u.rise,
			u.base[2] + cos(a + clock * 0.5) * u.spread * ph * 1.4 + sin(a * 1.7) * u.spread * 0.5)
		d.multimesh.set_instance_transform(i, Transform3D(Basis(), at))
