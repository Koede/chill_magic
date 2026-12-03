extends Node3D
## The library as you see it from over its rail (design bible row 68): a light stand-in, not the real room loaded. It is
## laid out in the library's own measures (x -9..9, z -1.4..11.3, floor 0, galleries 4.8 and 9.6, the vault springing at
## 12.6) after web/library-balcony/index.html and the built room: the walls of books, the galleries, the hearth, the
## reading tables, the serpent globe, the chandelier, the two iron stairs, the three tall windows onto the forest, the
## floating books and the coffered vault with its sky. scripts/castle_run.gd builds it and lights your way over it.

const Castle := preload("res://scripts/castle.gd")
const X := 9.0
const NEAR := -1.4
const CLEAR := 0.55              # the gallery you walk, with its doorway and stair head, lies between this and NEAR
const FAR := 11.3
const SPRING := 12.6
const RISE := 2.3
const LEVELS := [4.8, 9.6]
const HEARTH := Vector3(-8.25, 0.0, 5.0)
const WINDOWS := [-4.6, 0.0, 4.6]

var run: Node3D
var mats := {}
var panes := []
var floaters := []
var lights := []        # [light, energy, flicker (-1 none), kind]
var posts := []
var books_tex: ImageTexture
var clock := 0.0

func setup(r: Node3D) -> void:
	run = r
	books_tex = _books_picture()
	_floor()
	_walls()
	_galleries()
	_windows()
	_hearth()
	_furniture()
	_stairs()
	_chandelier()
	_vault()
	_floaters()
	_gather()
	_light()

func m(key: String) -> StandardMaterial3D:
	return run.m(key)

func box(from: Vector3, to: Vector3, mat: Material) -> MeshInstance3D:
	return Castle.box(self, from, to, mat)

func soft(from: Vector3, to: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	return Castle.soft_box(self, from, to, radius, mat)

# four shelves of painted books, 1.6 m by 1.6 m
func _books_picture() -> ImageTexture:
	var img := Image.create(512, 512, false, Image.FORMAT_RGB8)
	img.fill(Color("1c110a"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for row in 4:
		var foot := row * 128 + 114
		var x := 4
		while x < 506:
			if rng.randf() < 0.04:
				x += rng.randi_range(8, 22)
				continue
			var w := mini(rng.randi_range(8, 17), 508 - x)
			var h := rng.randi_range(66, 104)
			var c := Color(run.INKS[rng.randi() % run.INKS.size()]).darkened(rng.randf_range(0.0, 0.2))
			img.fill_rect(Rect2i(x, foot - h, w - 1, h), c)
			img.fill_rect(Rect2i(x + 1, foot - h, 2, h), c.lightened(0.14))
			img.fill_rect(Rect2i(x + w - 3, foot - h, 2, h), c.darkened(0.3))
			if rng.randf() < 0.6:
				var gold := Color("c9a455").darkened(rng.randf_range(0.05, 0.3))
				img.fill_rect(Rect2i(x + 1, foot - h + 9, w - 3, 3), gold)
				img.fill_rect(Rect2i(x + 1, foot - 17, w - 3, 3), gold)
			x += w
		img.fill_rect(Rect2i(0, foot, 512, 11), Color("8d6438"))
		img.fill_rect(Rect2i(0, foot + 11, 512, 3), Color("3a2413"))
	img.fill_rect(Rect2i(0, 0, 7, 512), Color("6b4a2c"))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# a flat piece facing `normal`, its picture laid on by the metre: corners in order round it
func _face(corners: Array, normal: Vector3, mat: Material, tile := 1.6) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := Vector3.UP.cross(normal).normalized()
	if across.length() < 0.5:
		across = Vector3.RIGHT
	var up := normal.cross(across).normalized()
	for k in range(1, corners.size() - 1):
		var tri := [corners[0], corners[k], corners[k + 1]]
		if (tri[1] - tri[0]).cross(tri[2] - tri[0]).dot(normal) > 0.0:      # Godot's front faces run clockwise
			tri = [tri[0], tri[2], tri[1]]
		for p: Vector3 in tri:
			st.set_normal(normal)
			st.set_uv(Vector2(p.dot(across), -p.dot(up)) / tile)
			st.add_vertex(p)
	return Castle.part(self, st.commit(), mat)

func _wall_books(a: Vector2, b: Vector2, y0: float, y1: float, normal: Vector3, axis: int, at: float) -> void:
	var mat: StandardMaterial3D = mats.get("books")
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.albedo_texture = books_tex
		mat.albedo_color = Color(1.0, 0.94, 0.88)
		mat.roughness = 0.85
		mats["books"] = mat
	# a, b: from and to along the wall; axis 0: the wall stands at x = at, 2: at z = at
	var p := func(s: float, y: float) -> Vector3: return Vector3(at, y, s) if axis == 0 else Vector3(s, y, at)
	_face([p.call(a.x, y0), p.call(b.x, y0), p.call(b.x, y1), p.call(a.x, y1)], normal, mat)
	# the cases' uprights and cornice stand proud of the books
	var count := maxi(1, roundi((b.x - a.x) / 1.6))
	for i in count + 1:
		var s := clampf(a.x + i * (b.x - a.x) / count, a.x + 0.05, b.x - 0.05)
		var q: Vector3 = p.call(s, y0)
		var half := Vector3(0.1, 0, 0.055) if axis == 0 else Vector3(0.055, 0, 0.1)
		box(q - half, q + half + Vector3(0, y1 - y0, 0), m("honey"))
	var half := Vector3(0.16, 0, 0) if axis == 0 else Vector3(0, 0, 0.16)
	box(p.call(a.x, y1 - 0.14) - half, p.call(b.x, y1) + half, m("honey"))
	box(p.call(a.x, y0) - half, p.call(b.x, y0 + 0.16) + half, m("walnut"))

func _floor() -> void:
	box(Vector3(-X, -0.2, NEAR), Vector3(X, 0.0, FAR), m("fir"))
	var rug := StandardMaterial3D.new()
	rug.albedo_texture = load("res://model/wings/tex/paint_rug.jpg")
	rug.roughness = 0.97
	var q := PlaneMesh.new()
	q.size = Vector2(4.6, 6.8)
	var r := Castle.part(self, q, rug, Vector3(-4.4, 0.012, 5.0))
	r.rotation.y = PI / 2.0

func _walls() -> void:
	for lv in [[0.0, 4.55], [4.8, 9.35], [9.6, SPRING]]:
		var y0: float = lv[0]
		var y1: float = lv[1]
		# the two end walls stop short of your doorway and of the stair head, which stand where they would be
		var west := CLEAR if y0 > 9.0 else NEAR
		var east := CLEAR if y0 > 4.0 else NEAR
		# the hearth's wall (x -9), broken by the chimney on the floor
		if y0 < 1.0:
			_wall_books(Vector2(west, 0), Vector2(3.3, 0), y0, y1, Vector3.RIGHT, 0, -X + 0.01)
			_wall_books(Vector2(6.7, 0), Vector2(FAR, 0), y0, y1, Vector3.RIGHT, 0, -X + 0.01)
		else:
			_wall_books(Vector2(west, 0), Vector2(FAR, 0), y0, y1, Vector3.RIGHT, 0, -X + 0.01)
		_wall_books(Vector2(east, 0), Vector2(FAR, 0), y0, y1, Vector3.LEFT, 0, X - 0.01)
		if y0 > 4.0 and y0 < 9.0:      # under the stair's going down
			_wall_books(Vector2(NEAR, 0), Vector2(CLEAR, 0), y0, 7.65, Vector3.LEFT, 0, X - 0.01)
		for span in [[-X, -5.55], [-3.65, -0.95], [0.95, 3.65], [5.55, X]]:      # between the great windows
			_wall_books(Vector2(span[0], 0), Vector2(span[1], 0), y0, y1, Vector3.FORWARD, 2, FAR - 0.01)
		if y0 < 9.0:      # under the gallery you walk on
			_wall_books(Vector2(-X, 0), Vector2(X, 0), y0, y1, Vector3.BACK, 2, NEAR + 0.01)
	for x in WINDOWS:
		_wall_books(Vector2(x - 0.95, 0), Vector2(x + 0.95, 0), 9.55, SPRING, Vector3.FORWARD, 2, FAR - 0.01)
		_wall_books(Vector2(x - 0.95, 0), Vector2(x + 0.95, 0), 0.0, 0.85, Vector3.FORWARD, 2, FAR - 0.01)
	box(Vector3(-X, SPRING - 0.05, CLEAR), Vector3(-X + 0.2, SPRING + 0.2, FAR), m("walnut"))
	box(Vector3(X - 0.2, SPRING - 0.05, CLEAR), Vector3(X, SPRING + 0.2, FAR), m("walnut"))
	box(Vector3(-X, SPRING - 0.05, FAR - 0.2), Vector3(X, SPRING + 0.2, FAR), m("walnut"))

func _rail(a: Vector3, b: Vector3) -> void:
	var along := b - a
	var half := Vector3(0.045, 0, 0.045)
	box(Vector3(minf(a.x, b.x), a.y + 0.94, minf(a.z, b.z)) - half, Vector3(maxf(a.x, b.x), a.y + 1.02, maxf(a.z, b.z)) + half, m("walnut"))
	var n := maxi(1, floori(along.length() / 0.19))
	for i in n:
		posts.append(Transform3D(Basis.IDENTITY, a.lerp(b, (i + 0.5) / n)))
	var k := maxi(1, roundi(along.length() / 2.4))
	for i in k + 1:
		var p := a.lerp(b, float(i) / k)
		box(p - Vector3(0.055, 0.0, 0.055), p + Vector3(0.055, 1.1, 0.055), m("walnut"))
		if i % 2 == 0:      # a little lamp on the post
			var bulb := SphereMesh.new()
			bulb.radius = 0.055
			bulb.height = 0.11
			bulb.radial_segments = 12
			bulb.rings = 6
			Castle.part(self, bulb, _glow_paint(Color(1.0, 0.72, 0.36), 2.4), p + Vector3(0, 1.16, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Castle.glow(self, Vector2(0.5, 0.5), Vector3(1.0, 0.55, 0.2), 0.3, 2.4, p + Vector3(0, 0.98, 0))

func _glow_paint(c: Color, k: float) -> StandardMaterial3D:
	var key := "glow%s%s" % [c, k]
	if not mats.has(key):
		mats[key] = Castle.plain(c, 0.5, k)
	return mats[key]

func _galleries() -> void:
	for y: float in LEVELS:
		for s in [-1.0, 1.0]:
			var near := 0.0 if y < 9.0 else 0.55
			box(Vector3(minf(s * X, s * (X - 1.3)), y - 0.26, near), Vector3(maxf(s * X, s * (X - 1.3)), y, FAR), m("fir"))
			_rail(Vector3(s * (X - 1.3), y, 0.6), Vector3(s * (X - 1.3), y, FAR - 1.3))
			for k in 5:      # brackets under it
				var z := 1.2 + k * 2.4
				soft(Vector3(minf(s * X, s * (X - 0.7)), y - 0.65, z - 0.08), Vector3(maxf(s * X, s * (X - 0.7)), y - 0.22, z + 0.08), 0.1, m("walnut"))
		box(Vector3(-X + 1.3, y - 0.26, FAR - 1.3), Vector3(X - 1.3, y, FAR), m("fir"))
		_rail(Vector3(-X + 1.3, y, FAR - 1.3), Vector3(X - 1.3, y, FAR - 1.3))
	box(Vector3(-X, 4.54, NEAR), Vector3(X, 4.8, 0.0), m("fir"))      # the lower gallery under your feet
	_rail(Vector3(-X + 1.3, 4.8, -0.08), Vector3(X - 1.3, 4.8, -0.08))
	for k in 7:      # posts under the gallery you walk on
		var x := -7.7 + k * 2.55
		soft(Vector3(x - 0.09, 4.8, 0.15), Vector3(x + 0.09, 9.25, 0.33), 0.05, m("walnut"))

func _windows() -> void:
	var stone := m("stone")
	var iron := Castle.mat("iron")
	var turned := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	for x: float in WINDOWS:
		var w := 1.7
		var h := 8.6
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim := [Vector2(-w / 2.0, 0.0)]
		for k in 25:
			var a := PI - PI * k / 24.0
			rim.append(Vector2(cos(a) * w / 2.0, h - w / 2.0 + sin(a) * w / 2.0))
		rim.append(Vector2(w / 2.0, 0.0))
		for k in rim.size() - 1:
			for p: Vector2 in [Vector2(0, 0), rim[k], rim[k + 1]]:
				st.set_normal(Vector3.FORWARD)
				st.set_uv(Vector2((p.x + w / 2.0) / w, 1.0 - p.y / h))
				st.add_vertex(Vector3(x + p.x, 0.9 + p.y, FAR + 0.12))
		var glass := ShaderMaterial.new()
		glass.shader = load("res://shaders/wing_window.gdshader")
		glass.set_shader_parameter("uSize", Vector2(w, h))
		glass.set_shader_parameter("uT", Vector3(1, 0, 0))
		panes.append(glass)
		Castle.part(self, st.commit(), glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var frame := Castle.part(self, Castle.surround(w, h, 0.16, 0.14), stone, Vector3(x, 0.9, FAR - 0.01))
		frame.rotation.y = PI
		for side in [-1.0, 1.0]:      # the reveals
			box(Vector3(x + side * w / 2.0 - 0.02, 0.9, FAR - 0.02), Vector3(x + side * w / 2.0 + 0.02, 0.9 + h - w / 2.0, FAR + 0.14), stone)
		soft(Vector3(x - w / 2.0 - 0.2, 0.8, FAR - 0.2), Vector3(x + w / 2.0 + 0.2, 0.94, FAR + 0.14), 0.04, stone)
		for dx in [-0.28, 0.28]:
			Castle.rod(self, Vector3(x + dx, 0.9, FAR + 0.08), Vector3(x + dx, 0.9 + h - 0.45, FAR + 0.08), 0.022, iron, 8)
		var y := 1.8
		while y < 9.0:
			Castle.rod(self, Vector3(x - w / 2.0, y, FAR + 0.08), Vector3(x + w / 2.0, y, FAR + 0.08), 0.02, iron, 8)
			y += 0.9

func _hearth() -> void:
	var stone := m("stone")
	var x := -X
	soft(Vector3(x, 0.0, 3.35), Vector3(x + 0.75, 2.0, 3.95), 0.07, stone)
	soft(Vector3(x, 0.0, 6.05), Vector3(x + 0.75, 2.0, 6.65), 0.07, stone)
	soft(Vector3(x, 1.8, 3.35), Vector3(x + 0.75, 2.35, 6.65), 0.07, stone)
	soft(Vector3(x, 2.35, 3.9), Vector3(x + 0.55, 4.55, 6.1), 0.12, stone)
	soft(Vector3(x, 2.35, 3.2), Vector3(x + 0.95, 2.52, 6.8), 0.05, m("walnut"))
	soft(Vector3(x, 0.0, 3.2), Vector3(x + 1.3, 0.14, 6.8), 0.05, Castle.mat("slate"))
	box(Vector3(x + 0.02, 0.1, 3.9), Vector3(x + 0.08, 1.82, 6.1), Castle.plain(Color(0.05, 0.03, 0.02), 1.0))
	for k in 3:
		var log_ := Castle.rod(self, Vector3(x + 0.35 + 0.12 * k, 0.22 + 0.03 * (k % 2), 4.2), Vector3(x + 0.45 + 0.08 * k, 0.22, 5.8), 0.085, m("cedar"), 24)
		log_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fire := ShaderMaterial.new()
	fire.shader = load("res://shaders/fire.gdshader")
	for k in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var px := x + 0.34 + 0.24 * k
		for c in [[3.95, 0.0], [6.05, 0.0], [6.05, 1.0], [3.95, 0.0], [6.05, 1.0], [3.95, 1.0]]:
			st.set_normal(Vector3.RIGHT)
			st.set_uv(Vector2((c[0] - 3.95) / 2.1, c[1]))
			st.add_vertex(Vector3(px, 0.2 + c[1] * 1.35, c[0]))
		Castle.part(self, st.commit(), fire).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Castle.glow(self, Vector2(4.6, 3.6), Vector3(1.0, 0.45, 0.12), 0.45, 2.0, Vector3(x + 1.0, -0.3, 5.0))
	for z in [3.55, 3.85, 6.15, 6.45]:
		Castle.rod(self, Vector3(x + 0.65, 2.52, z), Vector3(x + 0.65, 2.78, z), 0.035, _glow_paint(Color("efe3c4"), 0.25), 12)
		Castle.glow(self, Vector2(0.07, 0.16), Vector3(1.0, 0.62, 0.2), 3.0, 1.3, Vector3(x + 0.65, 2.84, z), "flame")

func _furniture() -> void:
	var brass := Castle.mat("brass")
	var shade := Castle.plain(Color("2c6a3a"), 0.4)
	shade.emission_enabled = true
	shade.emission = Color("1c5a2a")
	shade.emission_energy_multiplier = 0.7
	shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cap := Castle.lathe([Vector2(0.19, 0.0), Vector2(0.15, 0.09), Vector2(0.07, 0.14), Vector2(0.0, 0.15)], 24)
	var foot := Castle.lathe([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.09, 0.025), Vector2(0.018, 0.05), Vector2(0.015, 0.36), Vector2(0.0, 0.37)], 24)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for at: Vector2 in [Vector2(2.4, 3.4), Vector2(2.4, 7.4)]:
		soft(Vector3(at.x - 2.2, 0.72, at.y - 0.6), Vector3(at.x + 2.2, 0.81, at.y + 0.6), 0.03, m("honey"))
		for dx in [-2.0, 0.0, 2.0]:
			for dz in [-0.45, 0.45]:
				Castle.rod(self, Vector3(at.x + dx, 0.0, at.y + dz), Vector3(at.x + dx, 0.73, at.y + dz), 0.055, m("walnut"), 12)
		for dx in [-1.15, 1.15]:
			Castle.part(self, foot, brass, Vector3(at.x + dx, 0.81, at.y))
			Castle.part(self, cap, shade, Vector3(at.x + dx, 1.13, at.y))
			Castle.glow(self, Vector2(1.1, 0.55), Vector3(1.0, 0.7, 0.35), 0.45, 2.2, Vector3(at.x + dx, 0.82, at.y))
		for k in 9:      # books left open and stacked
			var w := rng.randf_range(0.2, 0.34)
			var p := Vector3(at.x + rng.randf_range(-1.9, 1.9), 0.815, at.y + rng.randf_range(-0.36, 0.36))
			var open_one := k % 3 == 0
			var b := box(Vector3(-w / 2.0, 0.0, -0.1), Vector3(w / 2.0, 0.02 if open_one else 0.065, 0.1), m("linen") if open_one else m(["oxblood", "moss", "wool"][k % 3]))
			b.position += p
			b.rotation.y = rng.randf_range(-0.7, 0.7)
		for dx in [-1.3, 0.4, 1.5]:
			for side in [-1.0, 1.0]:
				var c := Vector3(at.x + dx + rng.randf_range(-0.15, 0.15), 0.0, at.y + side * 0.95)
				soft(c + Vector3(-0.23, 0.42, -0.23), c + Vector3(0.23, 0.5, 0.23), 0.035, m("oxblood"))
				soft(c + Vector3(-0.23, 0.46, 0.17 * side - 0.035), c + Vector3(0.23, 1.02, 0.17 * side + 0.035), 0.03, m("walnut"))
				for lx in [-0.18, 0.18]:
					for lz in [-0.18, 0.18]:
						Castle.rod(self, c + Vector3(lx, 0.0, lz), c + Vector3(lx, 0.43, lz), 0.025, m("walnut"), 8)
	# the two long sofas by the fire, and the serpent globe under the windows
	for z in [3.6, 6.4]:
		var back: float = -0.42 if z < 5.0 else 0.42
		soft(Vector3(-6.0, 0.08, z - 0.45), Vector3(-3.9, 0.46, z + 0.45), 0.13, m("oxblood"))
		soft(Vector3(-6.0, 0.35, z + back - 0.14), Vector3(-3.9, 0.98, z + back + 0.14), 0.13, m("oxblood"))
		for x in [-6.05, -3.85]:
			soft(Vector3(x - 0.15, 0.1, z - 0.48), Vector3(x + 0.15, 0.7, z + 0.48), 0.14, m("oxblood"))
	var ball := SphereMesh.new()
	ball.radius = 0.55
	ball.height = 1.1
	ball.radial_segments = 32
	ball.rings = 16
	Castle.part(self, ball, Castle.plain(Color("3f6a78"), 0.45), Vector3(-1.4, 1.5, 9.1))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.58
	ring.outer_radius = 0.62
	ring.rings = 32
	ring.ring_segments = 8
	var r := Castle.part(self, ring, brass, Vector3(-1.4, 1.5, 9.1))
	r.rotation = Vector3(PI / 2.0 - 0.35, 0.2, 0.0)
	Castle.part(self, Castle.lathe([Vector2(0.0, 0.0), Vector2(0.4, 0.0), Vector2(0.34, 0.08), Vector2(0.07, 0.2), Vector2(0.06, 0.88), Vector2(0.0, 0.9)], 28), m("walnut"), Vector3(-1.4, 0.0, 9.1))

# the two cast-iron stairs; the eastern one climbs on to the gallery you walk, behind the door that says "Down"
func _stairs() -> void:
	var iron := Castle.mat("iron")
	for s in [[-5.0, 4.8], [5.0, 9.6]]:
		var cx: float = s[0]
		var top: float = s[1]
		var z := 2.15
		Castle.rod(self, Vector3(cx, 0.0, z), Vector3(cx, top + 1.0, z), 0.08, iron, 24)
		var steps := int(top / 0.2)
		var rail := PackedVector3Array()
		for k in steps + 1:
			var a := PI * 0.5 + k * TAU / 17.0
			var y := top * k / steps
			var out := Vector3(cos(a), 0, sin(a))
			var t := box(Vector3(0.05, -0.04, -0.17), Vector3(1.05, 0.0, 0.17), m("honey"))
			t.transform = Transform3D(Basis(Vector3.UP, -a), Vector3(cx, y - 0.02, z)) * t.transform
			Castle.rod(self, Vector3(cx, y, z) + out, Vector3(cx, y + 0.95, z) + out, 0.012, iron, 6)
			rail.append(Vector3(cx, y + 0.95, z) + out)
		Castle.part(self, Castle.tube(rail, 0.03, 10), m("walnut"))

func _chandelier() -> void:
	var iron := Castle.mat("iron")
	var at := Vector3(0.0, 8.6, 5.2)
	Castle.rod(self, at + Vector3(0, 0.2, 0), Vector3(0, SPRING + RISE - 0.05, 5.2), 0.012, iron, 8)
	for ring in [[0.95, 0.0, 12], [0.5, 0.55, 6]]:
		var t := TorusMesh.new()
		t.inner_radius = ring[0] - 0.025
		t.outer_radius = ring[0] + 0.025
		t.rings = 32
		t.ring_segments = 10
		Castle.part(self, t, iron, at + Vector3(0, ring[1], 0))
		for k in ring[2]:
			var a: float = TAU * k / ring[2]
			var p: Vector3 = at + Vector3(cos(a) * ring[0], ring[1] + 0.03, sin(a) * ring[0])
			Castle.rod(self, p, p + Vector3(0, 0.15, 0), 0.022, _glow_paint(Color("efe3c4"), 0.5), 10)
			Castle.glow(self, Vector2(0.07, 0.17), Vector3(1.0, 0.66, 0.24), 3.4, 1.3, p + Vector3(0, 0.2, 0), "flame")
			Castle.glow(self, Vector2(0.55, 0.55), Vector3(1.0, 0.55, 0.2), 0.22, 2.4, p + Vector3(0, 0.04, 0))
		for k in 4:
			var a := TAU * k / 4.0 + 0.4
			Castle.rod(self, at + Vector3(cos(a) * ring[0], ring[1], sin(a) * ring[0]), at + Vector3(0, 1.2, 0), 0.009, iron, 6)
	Castle.rod(self, at + Vector3(0, 0.2, 0), at + Vector3(0, 1.2, 0), 0.03, iron, 12)

# the coffered cedar barrel vault, the enchanted sky down its crown
func _vault() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var wood := Image.create(1024, 512, false, Image.FORMAT_RGB8)
	var glows := Image.create(1024, 512, false, Image.FORMAT_RGB8)
	wood.fill(Color("5d3a22"))
	glows.fill(Color.BLACK)
	for x in range(0, 1024, 52):
		for y in range(0, 512, 36):
			wood.fill_rect(Rect2i(x + 6, y + 4, 40, 28), Color("3a2213"))
			wood.fill_rect(Rect2i(x + 11, y + 8, 30, 20), Color("2c190d"))
			wood.fill_rect(Rect2i(x + 23, y + 15, 6, 6), Color("9a7434"))
	wood.fill_rect(Rect2i(0, 190, 1024, 132), Color("0b1024"))
	glows.fill_rect(Rect2i(0, 190, 1024, 132), Color(0.035, 0.055, 0.12))
	for y in [182, 322]:
		wood.fill_rect(Rect2i(0, y, 1024, 9), Color("8d6438"))
	for x in range(0, 1025, 208):
		wood.fill_rect(Rect2i(x - 4, 190, 9, 132), Color("6b4a2c"))
		glows.fill_rect(Rect2i(x - 4, 190, 9, 132), Color.BLACK)
	for i in 520:
		var x := rng.randi_range(2, 1020)
		var y := rng.randi_range(194, 317)
		var k := pow(rng.randf(), 3.0)
		var c := Color(0.78, 0.84, 1.0) * (0.3 + 0.7 * k)
		var size := 3 if k > 0.55 else (2 if k > 0.2 else 1)
		glows.fill_rect(Rect2i(x, y, size, size), c)
	wood.generate_mipmaps()
	glows.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(wood)
	mat.emission_enabled = true
	mat.emission = Color.WHITE
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_texture = ImageTexture.create_from_image(glows)
	mat.emission_energy_multiplier = 1.5
	mat.roughness = 0.85
	mats["vault"] = mat
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cz := (NEAR + FAR) / 2.0
	var half := (FAR - NEAR) / 2.0
	var at := func(t: float) -> Array:
		var p := Vector2(cz - half * cos(PI * t), SPRING + RISE * sin(PI * t))      # (z, y)
		var n := Vector2(cos(PI * t) / half, -sin(PI * t) / RISE).normalized()
		return [p, n]
	for k in 32:
		var a: Array = at.call(k / 32.0)
		var b: Array = at.call((k + 1) / 32.0)
		for c in [[a, -X, k], [b, X, k + 1], [b, -X, k + 1], [a, -X, k], [a, X, k], [b, X, k + 1]]:
			var s: Array = c[0]
			st.set_normal(Vector3(0, s[1].y, s[1].x))
			st.set_uv(Vector2((c[1] + X) / (2.0 * X), c[2] / 32.0))
			st.add_vertex(Vector3(c[1], s[0].y, s[0].x))
	var v := Castle.part(self, st.commit(), mat)
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s in [-1.0, 1.0]:      # the rounded ends
		var rim := [Vector3(s * X, SPRING, NEAR)]
		for k in range(1, 32):
			var a: Array = at.call(k / 32.0)
			rim.append(Vector3(s * X, a[0].y, a[0].x))
		rim.append(Vector3(s * X, SPRING, FAR))
		_face(rim, Vector3(-s, 0, 0), m("panel"), 1.0)
	for x in range(-6, 7, 3):      # cedar ribs across it
		var rib := PackedVector3Array()
		for k in 33:
			var a: Array = at.call(k / 32.0)
			rib.append(Vector3(x, a[0].y - 0.04 * sin(PI * k / 32.0), a[0].x))
		Castle.part(self, Castle.tube(rib, 0.09, 8), m("cedar"))

func _floaters() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 8:
		var g := Node3D.new()
		add_child(g)
		Castle.box(g, Vector3(-0.15, -0.035, -0.11), Vector3(0.15, 0.035, 0.11), m(["oxblood", "moss", "wool"][i % 3]))
		Castle.box(g, Vector3(-0.135, -0.027, -0.1), Vector3(0.135, 0.027, 0.118), m("linen"))
		var home := Vector3(rng.randf_range(-6.5, 6.5), rng.randf_range(6.0, 11.4), rng.randf_range(2.6, 9.0))
		g.position = home
		floaters.append({"n": g, "home": home, "ph": rng.randf() * 9.0, "sp": rng.randf_range(0.15, 0.3), "r": rng.randf_range(0.5, 1.4)})

func _gather() -> void:
	var turned := Castle.lathe([Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.018, 0.12), Vector2(0.038, 0.42), Vector2(0.018, 0.72), Vector2(0.03, 0.94)], 8)
	run.many(self, turned, m("walnut"), posts)
	var moving := []
	for f in floaters:
		moving.append_array(f.n.get_children())
	var still := find_children("*", "MeshInstance3D", true, false).filter(func(n):
		return not n in moving and not n.has_meta("soft") and n.material_override is StandardMaterial3D and n.material_override.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED)
	Castle.merge(self, still, 7.0)
	for n in still:
		n.queue_free()

func _omni(at: Vector3, c: Color, energy: float, reach: float, flicker := -1.0, kind := "warm") -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.1
	l.light_specular = 0.25
	add_child(l)
	lights.append([l, energy, flicker, kind])

func _light() -> void:
	_omni(Vector3(-7.0, 1.8, 5.0), Color(1.0, 0.54, 0.23), 5.5, 13.0, 3.0)
	_omni(Vector3(2.4, 2.8, 5.4), Color(1.0, 0.78, 0.48), 4.2, 9.5)      # the two tables' lamps
	_omni(Vector3(0.0, 9.0, 5.2), Color(1.0, 0.68, 0.38), 4.2, 12.0, 17.0)
	_omni(Vector3(1.0, 6.8, 7.6), Color(1.0, 0.66, 0.36), 3.0, 12.0)      # the lamps along the galleries
	_omni(Vector3(0.0, 8.0, 9.6), Color(0.55, 0.66, 0.85), 2.4, 12.0, -1.0, "day")

## how much daylight comes in at the great windows, 0 at night to 1 under a thin sky
func daylight(sky) -> float:
	return maxf(sky.gold, sky.dawn) * (1.0 - 0.55 * clampf((sky.rain_level - 0.25) / 0.75, 0.0, 1.0))

## and its colour: cool, rosy at dawn, grey in a storm
func sky_colour(sky) -> Color:
	var c := Color(0.74, 0.83, 1.0).lerp(Color(1.0, 0.8, 0.66), 0.6 * sky.dawn)
	return c.lerp(Color(0.6, 0.68, 0.8), clampf((sky.rain_level - 0.6) / 0.4, 0.0, 1.0))

## the hour and the weather, as the tower's windows show them; `along`: how far down the hallway you are
func weather(sky, along: float, dt: float) -> void:
	clock += dt
	var gold: float = maxf(sky.gold, sky.dawn)
	for p: ShaderMaterial in panes:
		p.set_shader_parameter("to_room", global_transform.affine_inverse())
		p.set_shader_parameter("uRain", sky.rain_level)
		p.set_shader_parameter("uFlash", sky.flash)
		p.set_shader_parameter("uGold", gold)
	var seen := along < 14.5      # past the last window nothing of it shows
	if visible != seen:
		visible = seen
	for l in lights:
		var k := 1.0
		if l[2] >= 0.0:
			k = 1.0 + 0.07 * sin(clock * 7.7 + l[2]) + 0.05 * sin(clock * 13.3 + l[2] * 2.0)
		if l[3] == "day":
			k = 0.45 + 5.0 * daylight(sky) + sky.flash * 3.0
			l[0].omni_range = lerpf(12.0, 17.0, daylight(sky))
			l[0].light_color = Color(0.55, 0.66, 0.85).lerp(sky_colour(sky), daylight(sky))
		elif l[1] < 3.5:      # the gallery lamps are turned down while the windows do the work
			k *= 1.0 - 0.45 * daylight(sky)
		l[0].light_energy = l[1] * maxf(k, 0.0)
	for f in floaters:
		var a: float = clock * f.sp + f.ph
		f.n.position = f.home + Vector3(sin(a) * f.r, sin(a * 2.3) * 0.18, cos(a * 0.8) * f.r * 0.6)
		f.n.rotation = Vector3(sin(a * 1.7) * 0.15, a * 0.8, sin(a * 1.1) * 0.2)
