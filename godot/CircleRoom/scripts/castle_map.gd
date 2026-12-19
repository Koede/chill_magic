extends CanvasLayer
## The castle map: a page of the journal that draws itself as you explore. N opens it from any room, N or Esc puts it away,
## A and D (or the arrows, or the wheel) turn to another floor. It is optional and nothing asks for it: it is never on
## screen until you ask, and it holds no markers or goals.
##
## What it knows is what you have done: a room you have been in is drawn with its name (Journal.visited, which every room
## writes the first time you come in); a room that a door of one of those leads to, which you have not been in, is only a
## dotted outline with a question mark, no name. Rooms that stay hidden until you find them are not drawn at all until you
## have been in them. Doors and halls are the lines between rooms; a stair or a way up or down is a small arrow on the room.
## Places come from data/castle.json (`at` and `size`: metres on the one castle plan, x east, z south, y the floor's height).
##
## Errands (quests.gd): a room that holds a goal of an errand you have taken up, and have not met yet, gets a small red ribbon, but
## only once you have been in that room (the map never says where something is that you have not seen).
##
## model() is the whole of what is known and drawn, with no window needed (castle_map_check.gd tests it).

const Castle := preload("res://scripts/castle.gd")
const Journal := preload("res://scripts/journal.gd")

## the castle's floors by the height of a room's floor: [lowest y, name]
const BANDS := [[-1000.0, "The deepest cellars"], [-5.5, "The undercroft and cellars"], [-1.0, "The ground floor"], [2.5, "A half-landing up"],
	[6.5, "The upper floor"], [9.0, "The galleries and the tower"], [11.0, "The roofs"]]

const PAPER := Color(0.88, 0.8, 0.64)
const PAPER_DARK := Color(0.78, 0.68, 0.5)
const INK := Color(0.24, 0.16, 0.1)
const KNOWN := Color(0.95, 0.89, 0.72)
const HERE := Color(0.98, 0.82, 0.45)
const RIBBON := Color(0.62, 0.2, 0.22)

var room: Node
var here := "circle"
var open := false
var level := 2
var view: Control
var dim := ColorRect.new()

# ------------------------------------------------------------------ what is known

static func level_of(y: float) -> int:
	var lv := 0
	for i in BANDS.size():
		if y >= BANDS[i][0]:
			lv = i
	return lv

static func _room_id(ref: String) -> String:
	return ref.get_slice("/", 0)

## everything the map draws, from what you have visited (a dictionary room -> true) and where you stand. Per level:
## {name, rooms: [{id, title, x, z, w, d, state: here|known|glimpsed, ribbon}], links: [{a, b, solid}], marks: [{id, up}]}
static func model(visited: Dictionary, here_id: String, ribbon_rooms: Dictionary = {}) -> Dictionary:
	var rooms: Dictionary = Castle.layout().rooms
	var known := {"circle": true}      # you start in your own room
	for k in visited:
		if visited[k] and rooms.has(k):
			known[k] = true
	if rooms.has(here_id):
		known[here_id] = true
	var glimpsed := {}
	for k in known:
		for d in rooms[k].get("doors", {}).values():
			var to := _room_id(str(d.get("to", "")))
			if to != "" and rooms.has(to) and not known.has(to) and not rooms[to].get("hidden", false):
				glimpsed[to] = true
	var ribbons := ribbon_rooms
	var levels := {}
	for k in rooms:
		if not known.has(k) and not glimpsed.has(k):
			continue
		var r: Dictionary = rooms[k]
		var lv := level_of(float(r.at[1]))
		if not levels.has(lv):
			levels[lv] = {"name": BANDS[lv][1], "rooms": [], "links": [], "marks": []}
		levels[lv].rooms.append({"id": k, "title": str(r.get("title", k)), "x": float(r.at[0]), "z": float(r.at[2]),
			"w": float(r.size[0]), "d": float(r.size[2]),
			"state": "here" if k == here_id else ("known" if known.has(k) else "glimpsed"), "ribbon": known.has(k) and ribbons.has(k)})
	var seen := {}
	for k in known:
		for d in rooms[k].get("doors", {}).values():
			var to := _room_id(str(d.get("to", "")))
			if to == "" or not rooms.has(to) or not (known.has(to) or glimpsed.has(to)):
				continue
			var key := "%s>%s" % [k, to] if k < to else "%s>%s" % [to, k]
			if seen.has(key):
				continue
			seen[key] = true
			var la := level_of(float(rooms[k].at[1]))
			var lb := level_of(float(rooms[to].at[1]))
			if la == lb:
				levels[la].links.append({"a": k, "b": to, "solid": known.has(to)})
			else:      # a stair or a way through the floor: an arrow on each side
				levels[la].marks.append({"id": k, "up": lb > la})
				if known.has(to):
					levels[lb].marks.append({"id": to, "up": la > lb})
	return levels

func _levels() -> Dictionary:
	return model(Journal.visited, here, errand_rooms(room))

## rooms (id -> true) that hold a goal of an errand you have taken up and not yet met (the goal keys are discovery ids)
static func errand_rooms(n: Node) -> Dictionary:
	var out := {}
	var Quests = load("res://scripts/quests.gd")
	Quests._load(n)
	var where := {}
	var things: Dictionary = Journal._things()
	for r in things:
		for it in things[r]:
			if it is Dictionary and it.has("id"):
				where[str(it.id)] = r
	for id in Quests.active:
		for g in Quests.quest(id).get("goals", []):
			if not Quests._met(n, id, g) and where.has(str(g.key)):
				out[where[str(g.key)]] = true
	return out

## floors that have anything on them, lowest first
static func floors(levels: Dictionary) -> Array:
	var out := levels.keys()
	out.sort()
	return out

# ------------------------------------------------------------------ the page

func setup(node: Node, room_id: String) -> void:
	room = node
	here = room_id
	layer = 18
	dim.color = Color(0.02, 0.015, 0.03, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = false
	add_child(dim)
	view = View.new()
	view.map = self
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(view)

func _blocked() -> bool:
	if get_viewport().has_meta("menu"):      # the settings screen is up
		return true
	if room != null and "panel" in room and room.panel is Control and room.panel.visible:      # a page or a letter
		return true
	if room != null and "player" in room and room.player != null and "hands" in room.player and room.player.hands != null \
			and room.player.hands.get("reading") != null and str(room.player.hands.reading) != "":
		return true
	if room != null and "photo" in room and room.photo != null and room.photo.get("on") == true:
		return true
	return false

func show_map() -> void:
	Journal.enter(room, here)
	level = level_of(_here_y())      # the floor you are standing on (the model always draws where you are)
	open = true
	dim.visible = true
	Slot.hold(self, true)
	view.queue_redraw()

func _here_y() -> float:
	var r: Dictionary = Castle.room(here)
	return float(r.get("at", [0, 0, 0])[1])

func close() -> void:
	if not open:
		return
	open = false
	dim.visible = false
	Slot.hold(self, false)

func turn(step: int) -> void:
	var fl := floors(_levels())
	var i := fl.find(level)
	if i < 0 or fl.size() < 2:
		return
	level = fl[clampi(i + step, 0, fl.size() - 1)]
	view.queue_redraw()

func _exit_tree() -> void:
	if open:
		Slot.hold(self, false)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_N:
		if open:
			close()
		elif not _blocked():
			show_map()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if not open:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode
		if k == KEY_ESCAPE:
			close()
		elif k == KEY_A or k == KEY_LEFT or k == KEY_Q or k == KEY_PAGEDOWN:
			turn(-1)
		elif k == KEY_D or k == KEY_RIGHT or k == KEY_E or k == KEY_PAGEUP:
			turn(1)
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_B:
			close()
		elif e.button_index == JOY_BUTTON_DPAD_LEFT or e.button_index == JOY_BUTTON_LEFT_SHOULDER:
			turn(-1)
		elif e.button_index == JOY_BUTTON_DPAD_RIGHT or e.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			turn(1)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			turn(1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			turn(-1)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey or e is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()      # the room hears nothing while the page is open

# ------------------------------------------------------------------ drawing

class View extends Control:
	var map

	func _draw() -> void:
		if not map.open:
			return
		var levels: Dictionary = map._levels()
		var lv: Dictionary = levels.get(map.level, {})
		if lv.is_empty():
			return
		var font: Font = ThemeDB.fallback_font
		var fs := get_viewport_rect().size
		var page := Rect2(fs.x * 0.07, fs.y * 0.07, fs.x * 0.86, fs.y * 0.86)
		draw_rect(page.grow(6), PAPER_DARK)
		draw_rect(page, PAPER)
		draw_rect(page.grow(-8), INK, false, 1.5)
		draw_string(font, Vector2(page.position.x, page.position.y + 38), "The castle, as far as I know it", HORIZONTAL_ALIGNMENT_CENTER, page.size.x, 26, INK)
		var fl: Array = map.floors(levels)
		var i := fl.find(map.level)
		var foot := "%s%s%s" % ["<  " if i > 0 else "    ", lv.name, "  >" if i < fl.size() - 1 else "    "]
		draw_string(font, Vector2(page.position.x, page.end.y - 40), foot, HORIZONTAL_ALIGNMENT_CENTER, page.size.x, 20, INK)
		draw_string(font, Vector2(page.position.x, page.end.y - 18), "A and D, another floor     N or Esc, put it away", HORIZONTAL_ALIGNMENT_CENTER, page.size.x, 13, INK.lightened(0.3))
		# the floor fitted to the page (a floor with little on it is not blown up past 14 px a metre)
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for r in lv.rooms:
			lo = Vector2(minf(lo.x, r.x), minf(lo.y, r.z))
			hi = Vector2(maxf(hi.x, r.x + r.w), maxf(hi.y, r.z + r.d))
		var area := Rect2(page.position + Vector2(40, 64), page.size - Vector2(80, 140))
		var span := (hi - lo).max(Vector2(8, 8))
		var k := minf(minf(area.size.x / span.x, area.size.y / span.y), 14.0)
		var origin := area.position + (area.size - span * k) * 0.5 - lo * k
		var rects := {}
		for r in lv.rooms:
			var sz := Vector2(r.w, r.d) * k
			rects[r.id] = Rect2(origin + Vector2(r.x, r.z) * k + sz * 0.06, sz * 0.88)      # drawn a little smaller than the plan, so walls do not touch
		for l in lv.links:      # halls and doors: a line from room to room, under the rooms
			var a: Vector2 = rects[l.a].get_center()
			var b: Vector2 = rects[l.b].get_center()
			if l.solid:
				draw_line(a, b, INK, 2.5)
			else:
				draw_dashed_line(a, b, INK.lightened(0.35), 1.5, 5.0)
		var order: Array = lv.rooms.duplicate()      # big rooms first, so a small one drawn over it is not lost (the plan's footprints overlap a little)
		order.sort_custom(func(a, b): return a.w * a.d > b.w * b.d)
		for r in order:
			var rc: Rect2 = rects[r.id]
			if r.state == "glimpsed":
				for e in [[rc.position, Vector2(rc.end.x, rc.position.y)], [Vector2(rc.end.x, rc.position.y), rc.end], [rc.end, Vector2(rc.position.x, rc.end.y)], [Vector2(rc.position.x, rc.end.y), rc.position]]:
					draw_dashed_line(e[0], e[1], INK.lightened(0.3), 1.5, 5.0)
				draw_string(font, rc.get_center() + Vector2(-6, 7), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK.lightened(0.3))
				continue
			draw_rect(rc, HERE if r.state == "here" else KNOWN)
			draw_rect(rc, INK, false, 2.0)
		for r in order:      # names on top of every room, so none is covered by a neighbour
			if r.state == "glimpsed":
				continue
			var rc: Rect2 = rects[r.id]
			var size := clampi(int(rc.size.y * 0.5), 10, 15)
			var name_: String = r.title.trim_prefix("The ")
			var at := rc.get_center() + Vector2(-300, size * 0.35)
			draw_string_outline(font, at, name_, HORIZONTAL_ALIGNMENT_CENTER, 600, size, 5, HERE if r.state == "here" else KNOWN)
			draw_string(font, at, name_, HORIZONTAL_ALIGNMENT_CENTER, 600, size, INK)
			if r.ribbon:      # a thread on my mind pinned here: a small red ribbon on the corner
				var c := rc.position + Vector2(rc.size.x - 8, 0)
				draw_colored_polygon(PackedVector2Array([c, c + Vector2(6, 0), c + Vector2(6, 14), c + Vector2(3, 10), c + Vector2(0, 14)]), RIBBON)
		for m in lv.marks:      # a way up or down off this floor
			var rc: Rect2 = rects.get(m.id, Rect2())
			var c := rc.position + Vector2(10, rc.size.y - 10)
			var tip := -6.0 if m.up else 6.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, tip), c + Vector2(-5, -tip), c + Vector2(5, -tip)]), INK)
		draw_string(font, Vector2(page.position.x, page.end.y - 62), "north is up, the sea is below", HORIZONTAL_ALIGNMENT_RIGHT, page.size.x - 60, 13, INK.lightened(0.35))
