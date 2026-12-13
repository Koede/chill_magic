extends "res://scripts/hall_dress.gd"
## The Attic Loft, built properly (11 Dec 2026, the roof audit). The cloud-soft style (styles.json) stays: its eaves,
## padded round dormer windows, soft floor and cushion heaps. What the generated room had under it was boxes: a slab
## for the hammock, a brown box for the rocking horse, a cream box for the dress form, two boxes for trunks, a box stool,
## a box beam, and a painted forest in a window over each door. Now:
##   windows    the dormers' round panes were flat painted discs (an unshaded colour); now they are glass, and the long
##              walls behind them are cut through, so you see the castle's own sky (and the sea, looking down) on its
##              clock and weather (outside_view.gd, the rooftops' shaders). The two painted windows that sat over the
##              doors at the gable ends are gone (they overlapped the doors; the dormers are the windows now)
##   hammock    sailcloth slung from two eye bolts in a cedar ridge beam, the clews gathered on rings with many lines,
##              a pillow at the head; an iron lantern hangs over it to read by
##   horse      a dapple-grey rocking horse on oak bow rockers: carved body, neck and head, ears, glass eyes, a hair mane
##              and tail, a red velvet saddle with brass stirrups, leather reins. E rocks it: it really rocks
##   dress form a dressmaker's form on a turned oak tripod, the half-made gown pinned in cream silk (bodice and a gathered
##              skirt), brass pins along its edges
##   the rest   a costume trunk and a small leather-covered trunk of photographs (iron straps, brass corners and locks),
##              a turned reading stool with an ink-stained journal and spectacles, books, and the quilt nest (a quilted
##              mattress, a rumpled quilt and pillows)
## `--noatticdress` shows the generated room.

const OutsideView := preload("res://scripts/outside_view.gd")

var view: OutsideView
var sail: StandardMaterial3D
var cord: StandardMaterial3D
var cedar: Material
var paint: StandardMaterial3D
var hair: StandardMaterial3D
var leather: StandardMaterial3D
var silk: StandardMaterial3D
var form_linen: StandardMaterial3D
var quilt: StandardMaterial3D
var black_glass: StandardMaterial3D
var horse: Node3D
var _rock := 0.0                # how hard the horse is rocking (rises when E is pressed, dies away)
var _seen_events := 0
var _rock_max := 0.0
var portholes := []             # [centre (room space), wall ("e"/"w"), radius]

func setup(r: Node3D) -> void:
	room = r
	if Slot.has(self, "--noatticdress"):
		return
	L = 3.0
	W = 9.0
	H = 2.45
	rng.seed = 1213
	root = Node3D.new()
	root.name = "AtticDress"
	room.add_child(root)
	hide_old(["prop_hammock", "prop_rocking_horse", "prop_costume_trunk", "prop_dress_form", "prop_photograph_trunk",
		"prop_reading_stool", "prop_book_stack", "prop_quilt_nest", "prop_ridge_beam", "lampchain", "lampcup", "lampfoot",
		"glow_p"], ["win", "winfr", "winsl", "win2", "winfr2", "winsl2"])
	base_materials()
	glazing_materials()
	# (a few photographs carry a colour that no tint can turn: the blue rough linen, the orange satin. For the sailcloth
	# and the silk the weave's relief and roughness are kept and the albedo is the cloth's own dyed colour)
	sail = _undyed(Kit.pbr("rough_linen", Color.WHITE, 0.45, 0.8, 0.0, 0.95), Color(0.9, 0.86, 0.77))
	sail.cull_mode = BaseMaterial3D.CULL_DISABLED
	cord = Kit.pbr("linen", Color(0.95, 0.85, 0.68), 0.2, 0.6, 0.0, 0.95)
	var kit = room.style.kit if room.style != null else null
	cedar = kit._mat("pine") if kit != null and kit.has_method("_mat") else oak      # the style's own pine, as its rafters
	paint = Kit.flat(Color(0.9, 0.88, 0.84), 0.42)
	hair = Kit.pbr("wool_rug", Color("4a3626"), 0.15, 0.8, 0.0, 0.95)
	leather = Kit.pbr("book_leather", Color(0.75, 0.48, 0.3), 0.4, 0.8, 0.0, 0.6)
	silk = _undyed(Kit.pbr("crepe_satin", Color.WHITE, 0.25, 0.5, 0.0, 0.4), Color(0.95, 0.91, 0.82))
	form_linen = Kit.pbr("linen", Color(0.98, 0.9, 0.74), 0.3, 0.7, 0.0, 0.9)
	quilt = Kit.pbr("linen", Color("a9c0d4"), 0.35, 0.9, 0.0, 0.92).duplicate()
	quilt.cull_mode = BaseMaterial3D.CULL_DISABLED
	black_glass = Kit.flat(Color(0.03, 0.025, 0.02), 0.08)
	_find_portholes()
	_long_walls()
	_ridge()
	_hammock()
	_dress_form(Vector3(0.88, 0.0, 1.95))
	_trunk(Vector3(2.45, 0.0, 2.15), Vector3(0.52, 0.42, 0.88), oak, false)
	_trunk(Vector3(2.52, 0.0, 6.85), Vector3(0.38, 0.3, 0.54), leather, true)
	_stool(Vector3(0.98, 0.0, 5.65))
	_nest()
	lantern(1.5, 4.7, 2.06, 2.2)
	flush()
	_props()
	_horse(Vector3(0.78, 0.0, 4.3))
	view = OutsideView.new()
	root.add_child(view)
	view.setup(room, -46.0)
	view.look()
	print("attic loft: dressed, %d portholes glazed" % portholes.size())

var _test := -1.0

func _process(dt: float) -> void:
	t += dt
	if horse == null:
		return
	if Slot.has(room, "--rocktest"):      # press E at the horse the way the player does, then watch it rock
		if _test < 0.0 and t > 1.0:
			_test = 0.0
			for i in room.data.ix.size():
				if str(room.data.ix[i].label) == "rock the horse":
					room.use(i)
		elif _test >= 0.0:
			_test += dt
			if absf(horse.rotation.x) > _rock_max:
				_rock_max = absf(horse.rotation.x)
			if _test > 3.0:
				print("ROCKTEST ", "ok" if _rock_max > 0.08 else "FAILED", " swing ", snappedf(_rock_max, 0.001))
				room.get_tree().quit()
	# the horse rocks when E is pressed at it (the room's toast for it starts "It creaks along its rockers")
	var evs: Array = room.get("log_events") if room.get("log_events") is Array else []
	while _seen_events < evs.size():
		var e: Dictionary = evs[_seen_events]
		_seen_events += 1
		if e.get("type", "") == "toast" and str(e.get("text", "")).begins_with("It creaks along its rockers"):
			_rock = 1.0
	_rock = move_toward(_rock, 0.0, dt * 0.16)
	horse.rotation.x = sin(t * 3.4) * 0.16 * _rock * _rock

# ---------------------------------------------------------------- the dormers: real glass, the walls cut behind them

func _find_portholes() -> void:
	var kit = room.style.kit if room.style != null else null
	if kit == null or not ("_m" in kit) or not kit._m.has("glass"):
		return
	var painted: Material = kit._m["glass"]
	var inv: Transform3D = room.global_transform.affine_inverse()
	for mi in kit.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.get_active_material(0) != painted:
			continue
		mi.material_override = pane_glass
		if Slot.has(room, "--nopane"):
			mi.visible = false
		# the merged discs: cluster their vertices into windows
		var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var groups := []
		for v in verts:
			var p: Vector3 = inv * (mi.global_transform * v)
			var hit := false
			for g in groups:
				if (g[0] / g[1]).distance_to(p) < 0.6:
					g[0] += p
					g[1] += 1
					g[2] = g[2].merge(AABB(p, Vector3.ZERO))
					hit = true
					break
			if not hit:
				groups.append([p, 1, AABB(p, Vector3.ZERO)])
		for g in groups:
			var c: Vector3 = g[0] / g[1]
			var box: AABB = g[2]
			var wall := "w" if c.x < L / 2.0 else "e"
			var dup := false
			for p in portholes:
				if (p[0] as Vector3).distance_to(c) < 0.1:
					dup = true
			if dup:
				continue
			portholes.append([c, wall, maxf(box.size.y, maxf(box.size.x, box.size.z)) / 2.0])

## the long walls again, in the style's own plaster, with a square hole behind each round pane (the padded ring hides its
## corners) and a lined reveal through the wall's thickness
func _long_walls() -> void:
	if portholes.is_empty():
		return
	var kit = room.style.kit
	var wall_m: Material = kit.mat("wall") if kit.has_method("mat") else plaster
	hide_old(["n_wall_e", "n_wall_w"], [])
	for wall in ["e", "w"]:
		var f := frame(wall)
		var holes := []
		for p in portholes:
			if p[1] != wall:
				continue
			var c: Vector3 = p[0]
			var u := u_of(wall, c.z)
			var r := float(p[2]) + 0.01
			holes.append([u - r, u + r, c.y - r, c.y + r])
			# the round reveal through the wall: a ring from the pane's radius out past the square hole's corners (its
			# outer part lies inside the wall), a hair behind the wall's faces
			var X := f.basis.x
			var Y := -f.basis.z
			var R := r * 1.5
			add(wall_m, _reveal(r - 0.012, R, 0.296, 40), Transform3D(Basis(X, Y, X.cross(Y)), f * Vector3(u, c.y, -0.002)))
		holes.sort_custom(func(a, b): return a[0] < b[0])
		var from := -0.3
		for h in holes:
			wspan(wall_m, f, Vector3(from, 0.0, -0.3), Vector3(h[0], H, 0.0), 0.0)
			wspan(wall_m, f, Vector3(h[0], 0.0, -0.3), Vector3(h[1], h[2], 0.0), 0.0)
			wspan(wall_m, f, Vector3(h[0], h[3], -0.3), Vector3(h[1], H, 0.0), 0.0)
			from = h[1]
		wspan(wall_m, f, Vector3(from, 0.0, -0.3), Vector3(W + 0.3, H, 0.0), 0.0)

## an open round reveal along y from 0 to `depth`: the bore (facing the axis) and the two annular faces from r out to R
## (facing -y and +y). Kit.lathe caps a profile's ends with discs, which closed the window
func _reveal(r: float, R: float, depth: float, sides: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
		if (b - a).cross(c - a).dot(n) > 0.0:      # Godot's front faces wind clockwise
			var x := b
			b = c
			c = x
		for v in [a, b, c]:
			st.set_normal(n)
			st.set_uv(Vector2(v.x, v.z))
			st.add_vertex(v)
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var nin := -(d0 + d1).normalized()
		tri.call(d0 * r, d1 * r, d1 * r + Vector3(0, depth, 0), nin)
		tri.call(d0 * r, d1 * r + Vector3(0, depth, 0), d0 * r + Vector3(0, depth, 0), nin)
		for e in [[0.0, Vector3.DOWN], [depth, Vector3.UP]]:
			var y := Vector3(0, e[0], 0)
			tri.call(d0 * r + y, d1 * r + y, d1 * R + y, e[1])
			tri.call(d0 * r + y, d1 * R + y, d0 * R + y, e[1])
	return st.commit()

# ---------------------------------------------------------------- the ridge, the hammock

func _ridge() -> void:
	beam(cedar, Vector3(1.5, 2.32, -0.05), Vector3(1.5, 2.32, W + 0.05), 0.16, 0.012, 0.2)

func _hammock() -> void:
	var x := 1.5
	var z0 := 3.3
	var z1 := 5.3
	var f := func(u: float, v: float) -> Vector3:
		var s := 2.0 * v - 1.0
		var hw := 0.14 + 0.24 * (1.0 - s * s)
		var q := 2.0 * u - 1.0
		return Vector3(x + q * hw, 0.62 + 0.34 * s * s + 0.13 * q * q * (1.0 - s * s), lerpf(z0, z1, v))
	add(sail, surf(f, 16, 28, Vector3(x, 2.0, (z0 + z1) / 2.0), false), Transform3D.IDENTITY)
	# the hems along its edges: a rolled rope inside the canvas
	for q in [0.0, 1.0]:
		var pts := []
		for k in 29:
			pts.append(f.call(q, k / 28.0))
		for k in pts.size() - 1:
			rod(cord, pts[k], pts[k + 1], 0.011, 6)
	# the clews: lines from each end's edge to a ring, a rope up to an eye bolt in the ridge
	for end in [[0.0, z0 - 0.55], [1.0, z1 + 0.55]]:
		var ringp := Vector3(x, 1.32, end[1])
		for k in 9:
			rod(cord, f.call(k / 8.0, end[0]), ringp, 0.0045, 5)
		ring(iron, ringp, 0.045, 0.008, Basis(Vector3.RIGHT, PI / 2.0), 16)
		var bolt := Vector3(x, 2.21, end[1] + (-0.15 if end[0] == 0.0 else 0.15))
		rod(cord, ringp + Vector3(0, 0.04, 0), bolt + Vector3(0, -0.04, 0), 0.011, 6)
		ring(iron, bolt, 0.035, 0.007, Basis(Vector3.RIGHT, PI / 2.0), 14)
		rod(iron, bolt + Vector3(0, 0.03, 0), bolt + Vector3(0, 0.08, 0), 0.008, 6)

# ---------------------------------------------------------------- the rocking horse

func _horse(at: Vector3) -> void:
	# built in room coordinates about `at`, facing +z, then flushed into its own pivot (at the rockers' lowest point)
	var o := at
	for side in [-1.0, 1.0]:
		var pts := []
		for k in 13:
			var zz := lerpf(-0.42, 0.42, k / 12.0)
			pts.append(o + Vector3(0.12 * side, 0.03 + 1.1 - sqrt(1.1 * 1.1 - zz * zz), zz))
		rib(oak_dark, pts, 0.03, 0.05, 0.008)
		# the stand: two legs each side, splayed, from the rocker up into the belly
		for e in [-1.0, 1.0]:
			beam(oak, o + Vector3(0.115 * side, 0.08, 0.27 * e), o + Vector3(0.06 * side, 0.42, 0.16 * e), 0.032, 0.006)
	for e in [-0.32, 0.32]:      # stretchers between the rockers
		rod(oak, o + Vector3(-0.13, 0.08, e), o + Vector3(0.13, 0.08, e), 0.014, 8)
	# the body, neck and head
	var body := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var s := 2.0 * v - 1.0
		var rr := sqrt(maxf(0.0, 1.0 - s * s))
		return o + Vector3(cos(a) * 0.1 * rr, 0.5 + sin(a) * 0.105 * rr - 0.015 * s, 0.26 * s)
	add(paint, surf(body, 20, 16, o + Vector3(0, 0.5, 0)), Transform3D.IDENTITY)
	var neck := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var c := (o + Vector3(0, 0.55, 0.17)).lerp(o + Vector3(0, 0.76, 0.27), v)
		var r := lerpf(0.07, 0.045, v)
		return c + Vector3(cos(a) * r * 0.8, sin(a) * r * 0.5, sin(a) * r * 0.8)
	add(paint, surf(neck, 14, 6, o + Vector3(0, 0.66, 0.22)), Transform3D.IDENTITY)
	var hb := Basis(Vector3.RIGHT, 0.75)      # the head, its nose turned down
	var head := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var s := 2.0 * v - 1.0
		var rr := sqrt(maxf(0.0, 1.0 - s * s)) * lerpf(1.0, 0.75, v)
		return o + Vector3(0, 0.78, 0.31) + hb * Vector3(cos(a) * 0.042 * rr, sin(a) * 0.05 * rr, 0.1 * s)
	add(paint, surf(head, 16, 12, o + Vector3(0, 0.78, 0.31)), Transform3D.IDENTITY)
	for side in [-1.0, 1.0]:
		turned(paint, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.008, 0.035), Vector2(0.0, 0.045)]), o + Vector3(0.025 * side, 0.835, 0.27), 8, Basis(Vector3.BACK, -0.3 * side))
		var eye := _bead(0.009)
		add(black_glass, eye, Transform3D(Basis.IDENTITY, o + Vector3(0.038 * side, 0.8, 0.32)))
		var nostril := _bead(0.006)
		add(black_glass, nostril, Transform3D(Basis.IDENTITY, o + Vector3(0.018 * side, 0.715, 0.39)))
	# the mane: a crest of hair down the neck, and a forelock; the tail, a hank of hair
	for k in 9:
		var p := (o + Vector3(0, 0.84, 0.27)).lerp(o + Vector3(0, 0.6, 0.13), k / 8.0)
		var flop := Vector3(-0.03, -0.06, -0.015)
		beam(hair, p + Vector3(0, 0.02, 0), p + flop, 0.022, 0.004, 0.012)
	for k in 7:
		var a := lerpf(-0.5, 0.5, k / 6.0)
		rod(hair, o + Vector3(0, 0.55, -0.25), o + Vector3(sin(a) * 0.04, 0.3, -0.33 - 0.02 * cos(a)), 0.011, 5)
	# the saddle and its cloth, stirrups and reins
	var saddle := func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.2, 1.2, u)
		var s := 2.0 * v - 1.0
		var rr := 0.113
		return o + Vector3(sin(a) * rr, 0.5 + cos(a) * rr * 1.04 + 0.012 * (1.0 - s * s) + 0.03 * s * s, 0.1 * s)
	add(velvet, surf(saddle, 10, 8, o + Vector3(0, 0.5, 0), false), Transform3D.IDENTITY)
	for side in [-1.0, 1.0]:
		rod(leather, o + Vector3(0.1 * side, 0.52, 0.0), o + Vector3(0.11 * side, 0.3, 0.0), 0.006, 4)
		ring(brass, o + Vector3(0.11 * side, 0.28, 0.0), 0.022, 0.004, Basis(Vector3.FORWARD, PI / 2.0), 12)
		rod(leather, o + Vector3(0.03 * side, 0.72, 0.37), o + Vector3(0.05 * side, 0.62, 0.08), 0.004, 4)
	horse = Node3D.new()
	horse.name = "rocking_horse"
	horse.position = o
	root.add_child(horse)
	flush_into(horse)

# ---------------------------------------------------------------- the dress form and the gown

## the torso's half-widths across (x) and front to back (z) at a height: hips, waist, bust, shoulders, neck
const FORM := [[0.9, 0.0, 0.0], [0.92, 0.15, 0.12], [1.0, 0.16, 0.125], [1.1, 0.12, 0.095], [1.2, 0.145, 0.11],
	[1.28, 0.158, 0.12], [1.36, 0.165, 0.1], [1.42, 0.16, 0.075], [1.46, 0.07, 0.055], [1.52, 0.045, 0.045], [1.54, 0.0, 0.0]]

func _form_r(y: float) -> Vector2:
	for k in FORM.size() - 1:
		var a: Array = FORM[k]
		var b: Array = FORM[k + 1]
		if y <= b[0]:
			var w := smoothstep(a[0], b[0], y)
			return Vector2(lerpf(a[1], b[1], w), lerpf(a[2], b[2], w))
	return Vector2.ZERO

func _dress_form(at: Vector3) -> void:
	# the stand: three splayed legs, a turned hub, the pole
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		beam(oak_dark, at + Vector3(0, 0.16, 0), at + Vector3(cos(a) * 0.26, 0.012, sin(a) * 0.26), 0.03, 0.006)
		turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.014, 0.02), Vector2(0.0, 0.024)]), at + Vector3(cos(a) * 0.27, 0.0, sin(a) * 0.27), 10)
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.1), Vector2(0.045, 0.1), Vector2(0.05, 0.14), Vector2(0.04, 0.2), Vector2(0.018, 0.22), Vector2(0.0, 0.22)]), at, 16)
	rod(brass, at + Vector3(0, 0.22, 0), at + Vector3(0, 0.92, 0), 0.011, 10)
	var torso := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var y := lerpf(0.9, 1.54, v)
		var r := _form_r(y)
		return at + Vector3(cos(a) * r.x, y, sin(a) * r.y)
	add(form_linen, surf(torso, 28, 26, at + Vector3(0, 1.2, 0)), Transform3D.IDENTITY)
	turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.05, 0.012), Vector2(0.03, 0.03), Vector2(0.012, 0.05), Vector2(0.02, 0.07), Vector2(0.0, 0.08)]), at + Vector3(0, 1.535, 0), 14)
	# the gown: a bodice a hair proud of the form from the waist to under the arms, and a gathered skirt to the floor,
	# its hem still open (half-made)
	var bodice := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var y := lerpf(1.06, 1.34, v)
		var r := _form_r(y) * 1.06 + Vector2(0.004, 0.004)
		return at + Vector3(cos(a) * r.x, y, sin(a) * r.y)
	add(silk, surf(bodice, 28, 10, at + Vector3(0, 1.2, 0)), Transform3D.IDENTITY)
	var skirt := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var y := lerpf(1.08, 0.12, v)
		var r := _form_r(1.08) * 1.08
		var hips := _form_r(1.0) * 1.08 + Vector2(0.012, 0.012)      # the skirt falls over the hips, never through them
		r = r.lerp(hips, smoothstep(0.0, 0.1, v))
		var flare := lerpf(0.0, 0.2, pow(v, 1.3))
		var fold := 1.0 + 0.035 * pow(v, 0.7) * sin(a * 18.0) / maxf(0.1, r.x + flare)      # gathered from the waist (no folds at the seam)
		return at + Vector3(cos(a) * (r.x + flare) * fold, y, sin(a) * (r.y + flare * 0.9) * fold)
	add(silk, surf(skirt, 180, 22, at + Vector3(0, 0.6, 0)), Transform3D.IDENTITY)
	# brass pins along the bodice's top edge and the waist seam
	for k in 22:
		var a := TAU * k / 22.0
		for y in [1.33, 1.08]:
			var r := _form_r(y) * 1.07
			var p := at + Vector3(cos(a) * r.x, y, sin(a) * r.y)
			var out := Vector3(cos(a), 0, sin(a))
			rod(brass, p - out * 0.004, p + out * 0.02 + Vector3(0, 0.006, 0), 0.0012, 4)
			var head := _bead(0.0035)
			add(brass, head, Transform3D(Basis.IDENTITY, p + out * 0.021 + Vector3(0, 0.006, 0)))

# ---------------------------------------------------------------- trunks, stool, the quilt nest

## a trunk standing on the floor at `at` (its footprint's centre), size x/y/z, its long side along z: boarded or
## leather-covered body, a flat or domed lid, iron straps, brass corners, a hasp and lock, end handles
func _trunk(at: Vector3, size: Vector3, skin: Material, domed: bool) -> void:
	var body_h := size.y * (0.72 if domed else 0.78)
	box(skin, Vector3(size.x, body_h, size.z), at + Vector3(0, body_h / 2.0, 0), 0.008)
	if skin == oak:      # the boards: a shadow line between each course
		var y := 0.08
		while y < body_h - 0.04:
			box(oak_dark, Vector3(size.x + 0.004, 0.006, size.z + 0.004), at + Vector3(0, y, 0), 0.0)
			y += 0.11
	var lid_h := size.y - body_h
	if domed:
		var lid := func(u: float, v: float) -> Vector3:
			var a := lerpf(-PI / 2.0, PI / 2.0, u)
			return at + Vector3(sin(a) * size.x / 2.0, body_h + cos(a) * lid_h, lerpf(-size.z / 2.0, size.z / 2.0, v))
		add(skin, surf(lid, 14, 2, at + Vector3(0, body_h, 0), false), Transform3D.IDENTITY)
		for e in [-1.0, 1.0]:      # the lid's ends
			var cap := PackedVector2Array()
			for k in 15:
				var a := lerpf(-PI / 2.0, PI / 2.0, k / 14.0)
				cap.append(Vector2(sin(a) * size.x / 2.0, cos(a) * lid_h))
			add(skin, _plate(cap, 0.01), Transform3D(Basis.IDENTITY, at + Vector3(0, body_h, e * size.z / 2.0 - (0.01 if e > 0.0 else 0.0))))
	else:
		box(skin, Vector3(size.x + 0.02, lid_h, size.z + 0.02), at + Vector3(0, body_h + lid_h / 2.0, 0), 0.01)
	# iron straps over the lid and down the sides, across the long way
	for zz in [-size.z * 0.3, size.z * 0.3]:
		box(iron, Vector3(size.x + 0.016, 0.004 if domed else 0.006, 0.04), at + Vector3(0, size.y + 0.002, zz), 0.001)
		for side in [-1.0, 1.0]:
			box(iron, Vector3(0.005, size.y - 0.02, 0.04), at + Vector3(side * (size.x / 2.0 + 0.004), size.y / 2.0, zz), 0.001)
	for cx in [-1.0, 1.0]:      # brass corner caps
		for cz in [-1.0, 1.0]:
			for cy in [0.03, body_h - 0.03]:
				box(brass, Vector3(0.05, 0.05, 0.05), at + Vector3(cx * (size.x / 2.0 - 0.02), cy, cz * (size.z / 2.0 - 0.02)), 0.006)
	# the hasp and lock on the side facing the room, the handles at the ends
	var front := -1.0 if at.x > L / 2.0 else 1.0
	box(brass, Vector3(0.012, 0.08, 0.06), at + Vector3(front * (size.x / 2.0 + 0.006), body_h - 0.02, 0), 0.003)
	box(brass, Vector3(0.016, 0.04, 0.035), at + Vector3(front * (size.x / 2.0 + 0.01), body_h - 0.07, 0), 0.004)
	for e in [-1.0, 1.0]:
		var hc := at + Vector3(0, body_h * 0.7, e * (size.z / 2.0 + 0.02))
		ring(iron, hc, 0.035, 0.005, Basis(Vector3.RIGHT, PI / 2.0), 14)
		box(iron, Vector3(0.08, 0.025, 0.008), hc + Vector3(0, 0.03, -e * 0.014), 0.002)

func _stool(at: Vector3) -> void:
	turned(oak, PackedVector2Array([Vector2(0.0, 0.44), Vector2(0.17, 0.44), Vector2(0.18, 0.455), Vector2(0.175, 0.47), Vector2(0.15, 0.48), Vector2(0.0, 0.482)]), at, 28)
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		var foot := at + Vector3(cos(a) * 0.17, 0.0, sin(a) * 0.17)
		var top := at + Vector3(cos(a) * 0.1, 0.44, sin(a) * 0.1)
		turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.02, 0.1), Vector2(0.014, 0.2), Vector2(0.019, 0.3), Vector2(0.015, 0.42), Vector2(0.0, foot.distance_to(top))]), foot, 10, Basis(Vector3.UP.cross(top - foot).normalized(), Vector3.UP.angle_to(top - foot)))
		var b := TAU * (k + 1) / 3.0 + 0.3
		rod(oak_dark, foot.lerp(top, 0.35), (at + Vector3(cos(b) * 0.17, 0.0, sin(b) * 0.17)).lerp(at + Vector3(cos(b) * 0.1, 0.44, sin(b) * 0.1), 0.35), 0.009, 8)

func _nest() -> void:
	var x0 := 0.3
	var x1 := 2.7
	var z0 := 7.45
	var z1 := 8.35
	# the mattress: a quilted ticking pad, tufted
	add(form_linen, block_mesh(Vector3(x1 - x0, 0.12, z1 - z0), 0.05), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, 0.06, (z0 + z1) / 2.0)))
	for i in 7:
		for j in 3:
			var p := Vector3(x0 + 0.17 + i * (x1 - x0 - 0.34) / 6.0, 0.121, z0 + 0.18 + j * (z1 - z0 - 0.36) / 2.0)
			turned(oak_dark, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.01, 0.006), Vector2(0.0, 0.008)]), p, 8)
	# the quilt thrown over it, rumpled, hanging over the front edge
	var nz := FastNoiseLite.new()
	nz.seed = 9
	nz.frequency = 2.4
	var q := func(u: float, v: float) -> Vector3:
		var x := lerpf(x0 + 0.25, x1 - 0.1, u)
		var z := lerpf(z0 - 0.12, z1 - 0.2, v)
		var y := 0.135 + 0.05 * (nz.get_noise_2d(x * 1.3, z * 1.3) * 0.5 + 0.5)
		if z < z0 + 0.04:      # over the front edge, falling to the floor
			y = lerpf(0.01, 0.13, clampf((z - (z0 - 0.12)) / 0.16, 0.0, 1.0))
		return Vector3(x, y, z)
	add(quilt, surf(q, 36, 18, Vector3((x0 + x1) / 2.0, 2.0, (z0 + z1) / 2.0), false), Transform3D.IDENTITY)

func _props() -> void:
	prop("pillow", Vector3(0.95, 0.15, 8.1), 0.12, 0.9)
	prop("pillow", Vector3(1.7, 0.16, 8.15), -0.18, 0.9)
	prop("pillow", Vector3(1.5, 0.7, 3.62), PI / 2.0, 0.62).rotation.x = -0.35      # at the hammock's head
	prop("book_stack", Vector3(0.45, 0.0, 5.85), 0.4, 1.4)
	prop("book_stack", Vector3(0.45, 0.24, 5.85), -0.3, 1.1)
	prop("journal_ink_stained", Vector3(0.98, 0.483, 5.62), 0.7, 1.0)
	prop("round_spectacles", Vector3(1.05, 0.49, 5.75), 2.1, 1.0)
	prop("wicker_basket_01", Vector3(2.3, 0.0, 7.95), 0.5, 1.0)

## a small sphere (a pin's head, an eye) with few faces: SphereMesh's own 64 x 32 made each pin 4000 triangles
func _bead(r: float) -> SphereMesh:
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2.0
	b.radial_segments = 8
	b.rings = 4
	return b

## a photographed cloth with its weave's relief and roughness, dyed one colour, seen from both sides
func _undyed(m: StandardMaterial3D, c: Color) -> StandardMaterial3D:
	var d: StandardMaterial3D = m.duplicate()
	d.albedo_texture = null
	d.albedo_color = c
	d.cull_mode = BaseMaterial3D.CULL_DISABLED
	return d

func prop(file: String, at: Vector3, yaw: float, scale_ := 1.0) -> Node3D:
	var ps: PackedScene = load("res://model/polish/props/%s.glb" % file)
	if ps == null:
		return Node3D.new()
	var n: Node3D = ps.instantiate()
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale_
	root.add_child(n)
	return n
