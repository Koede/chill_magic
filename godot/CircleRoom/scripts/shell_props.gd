extends "res://scripts/room_shell.gd"
## Real furniture for the shell rooms (12 Dec 2026). The room-polish layer had furnished the Laundry, the Infirmary and the
## Bindery with axis-aligned boxes: a mattress was a white box, a mangle three black slabs, a shelf bracket a black cube,
## a book a coloured box. These builders make each piece the way it is made, in the castle's photographed PBR materials:
##   soft_mesh   a rounded, puffed box (mattresses, pillows, folded linen, cushions), smooth normals
##   drape       a blanket over a mattress: flat on top, rolled over the edges, falling in folds down the sides and foot
##   stool, bench, table, chair, dresser (low cupboard with panelled doors, open shelves above), bookcase
##   iron_bed    tube frame with spindles, brass finials, angle-iron rails, a woven-wire base, mattress, blanket, pillow
##   wall_shelf  a moulded board on two forged scroll brackets
##   books       covers, spine and page block, banded spines, leaning ends; bottles: turned glass with corks and labels
##   screen      a three-leaf folding screen, oak frames, gathered linen panels
## Every builder takes a local frame `xf` (origin on the floor at the piece's back centre, +x across it, +z out to its
## front), so a piece is made once and put anywhere, at any turn.

var copper_m: StandardMaterial3D
var zinc_m: StandardMaterial3D
var enamel_m: StandardMaterial3D
var bed_iron: StandardMaterial3D
var sheet_m: StandardMaterial3D
var ticking_m: StandardMaterial3D
var paper_m: StandardMaterial3D
var pine_m: StandardMaterial3D
var brick_m: StandardMaterial3D
var water_m: StandardMaterial3D
var ember_m: StandardMaterial3D
var cork_m: StandardMaterial3D
var glass_tints := {}
var cloths := {}
var covers := {}
var glows: Array = []      # fire lights that breathe

func prop_materials() -> void:
	copper_m = Kit.pbr("copper_hammered", Color("f4c0a0"), 0.35, 0.8, 0.3, 0.42)      # low metal: no sky indoors to reflect
	zinc_m = Kit.flat(Color("a4aaa8"), 0.42, 0.35)      # galvanised: the cast_iron photograph is too dark to tint pale
	enamel_m = Kit.flat(Color("efece4"), 0.22)
	bed_iron = Kit.pbr("cast_iron", Color("ece8de"), 0.4, 0.3, 0.1, 0.38)      # iron painted cream, as hospital beds were
	sheet_m = Kit.pbr("linen", Color("fbf8f0"), 0.5, 0.5, 0.0, 0.95).duplicate()      # (a copy: Kit caches its materials for every room)
	sheet_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	ticking_m = Kit.pbr("linen", Color("e8e2d2"), 0.4, 0.6, 0.0, 1.0)
	paper_m = Kit.pbr("paper002", Color("f3ead6"), 0.4, 0.3, 0.0, 0.9).duplicate()
	paper_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	pine_m = Kit.pbr("oak", Color("c9b08e"), 0.8, 0.8, 0.0, 0.72)      # scrubbed deal
	upright[pine_m] = Kit.pbr("oak_upright", Color("c9b08e"), 0.8, 0.8, 0.0, 0.72)
	brick_m = Kit.pbr("red_brick", Color.WHITE, 0.92, 0.9, 0.0, 0.9)
	water_m = Kit.flat(Color("9aa8a4"), 0.06, 0.0).duplicate()      # soapy, grey-green
	water_m.metallic_specular = 0.9
	ember_m = StandardMaterial3D.new()
	ember_m.albedo_color = Color(0.05, 0.02, 0.0)
	ember_m.emission_enabled = true
	ember_m.emission = Color(1.0, 0.42, 0.12)
	ember_m.emission_energy_multiplier = 4.0
	no_shadow[ember_m] = true
	cork_m = Kit.pbr("oak", Color("b8946a"), 0.2, 0.5, 0.0, 0.95)

func glass_of(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not glass_tints.has(k):
		var g := StandardMaterial3D.new()
		g.albedo_color = c
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.roughness = 0.04
		g.metallic_specular = 0.8
		g.cull_mode = BaseMaterial3D.CULL_BACK
		no_shadow[g] = true
		glass_tints[k] = g
	return glass_tints[k]

func cloth_of(key: String, c: Color, metres := 0.5) -> StandardMaterial3D:
	var k := key + c.to_html()
	if not cloths.has(k):
		var m := Kit.pbr(key, c, metres, 0.6, 0.0, 1.0).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloths[k] = m
	return cloths[k]

func cover_of(c: Color, leather: bool) -> StandardMaterial3D:
	var k := c.to_html() + ("L" if leather else "C")
	if not covers.has(k):
		covers[k] = Kit.pbr("book_leather" if leather else "book_cloth", c, 0.25, 0.7, 0.0, 0.55 if leather else 0.85)
	return covers[k]

# ---------------------------------------------------------------- placing in a local frame

func at(xf: Transform3D, p: Vector3) -> Vector3:
	return xf * p

## a box in the frame `xf`, centred at `c` (frame coordinates), turned `yaw` about its own up
func obox(mat: Material, xf: Transform3D, c: Vector3, size: Vector3, bevel := 0.006, yaw := 0.0) -> void:
	if upright.has(mat):
		var up := xf.basis * Basis(Vector3.UP, yaw) * Vector3(0, size.y, 0)
		if absf(up.y) > maxf(size.x, size.z):
			mat = upright[mat]
	add(mat, block_mesh(size, bevel), xf * Transform3D(Basis(Vector3.UP, yaw), c))

## a box from corner a to corner b in the frame
func ospan(mat: Material, xf: Transform3D, a: Vector3, b: Vector3, bevel := 0.006) -> void:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	obox(mat, xf, (lo + hi) / 2.0, hi - lo, bevel)

func obeam(mat: Material, xf: Transform3D, a: Vector3, b: Vector3, th: float, th2 := -1.0, bevel := 0.004) -> void:
	beam(mat, xf * a, xf * b, th, bevel, th2)

func orod(mat: Material, xf: Transform3D, a: Vector3, b: Vector3, r: float, sides := 8) -> void:
	rod(mat, xf * a, xf * b, r, sides)

func oturn(mat: Material, xf: Transform3D, profile: PackedVector2Array, c: Vector3, sides := 16, basis := Basis.IDENTITY) -> void:
	turned(mat, profile, xf * c, sides, xf.basis * basis)

func osoft(mat: Material, xf: Transform3D, c: Vector3, size: Vector3, r: float, puff := 0.0, yaw := 0.0) -> void:
	add(mat, soft_mesh(size, r, puff), xf * Transform3D(Basis(Vector3.UP, yaw), c))

## a local frame on the floor at (x, z), its front turned to face `face` (radians about y; 0 faces +z)
func spot(x: float, z: float, face := 0.0, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, face), Vector3(x, y, z))

## a wall's frame turned into a piece's frame: back against the wall at u, front out into the room
func on_wall(wall: String, u: float, off := 0.0) -> Transform3D:
	var f := frame(wall)
	return Transform3D(f.basis, f * Vector3(u, 0.0, off))

# ---------------------------------------------------------------- soft things

## a box with rounded edges (radius r) whose top and bottom faces bulge by `puff`: a cube's faces subdivided, every point
## pulled onto the rounded box; smooth normals
func soft_mesh(size: Vector3, r: float, puff := 0.0, seg := 10) -> ArrayMesh:
	var key := "soft|%s|%.3f|%.3f|%d" % [size, r, puff, seg]
	if _blocks.has(key):
		return _blocks[key]
	var half := size / 2.0
	var rr := minf(r, minf(half.x, minf(half.y, half.z)) * 0.98)
	var inner := half - Vector3(rr, rr, rr)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(q: Vector3) -> Vector3:
		var p := q * half
		var c := Vector3(clampf(p.x, -inner.x, inner.x), clampf(p.y, -inner.y, inner.y), clampf(p.z, -inner.z, inner.z))
		var d := p - c
		var out := c + (d.normalized() * rr if d.length() > 1e-6 else Vector3.ZERO)
		if puff > 0.0:
			var fx := clampf(out.x / half.x, -1.0, 1.0)
			var fz := clampf(out.z / half.z, -1.0, 1.0)
			var bulge := (1.0 - fx * fx) * (1.0 - fz * fz)
			out.y += signf(out.y) * puff * bulge
			out.x *= 1.0 - 0.04 * (1.0 - absf(out.y / (half.y + puff)))      # the sides draw in a little at the seam
			out.z *= 1.0 - 0.04 * (1.0 - absf(out.y / (half.y + puff)))
		return out
	for ax in 3:
		for s in [-1.0, 1.0]:
			var a1 := (ax + 1) % 3
			var a2 := (ax + 2) % 3
			for i in seg:
				for j in seg:
					var quad := []
					for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
						var v := Vector3.ZERO
						v[ax] = s
						v[a1] = -1.0 + 2.0 * q[0] / seg
						v[a2] = -1.0 + 2.0 * q[1] / seg
						quad.append(pt.call(v))
					var n: Vector3 = (quad[1] - quad[0]).cross(quad[2] - quad[0])
					var mid: Vector3 = (quad[0] + quad[2]) / 2.0
					var tris := [[quad[0], quad[1], quad[2]], [quad[0], quad[2], quad[3]]]
					if n.dot(mid) > 0.0:      # Godot's front faces wind clockwise seen from outside
						tris = [[quad[0], quad[2], quad[1]], [quad[0], quad[3], quad[2]]]
					for tri in tris:
						for p in tri:
							st.set_uv(Vector2(p.x + p.z, p.y) * 2.0)      # from the position alone, so the faces weld smooth
							st.add_vertex(p)
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var m := st.commit()
	_blocks[key] = m
	return m

## a blanket or counterpane over a mattress, in frame xf: the mattress top from x -w/2..w/2 and z 0..len at height `top`;
## the cloth lies flat, rolls over the edges (radius 0.05) and falls `hang` down the sides and the foot in soft folds
func drape(mat: Material, xf: Transform3D, w: float, len_: float, top: float, hang: float, foot_hang: float, folds := 5.0, amp := 0.022, z0 := 0.0) -> void:
	var rr := 0.05
	var cols := 40
	var rows := 46
	var arc := rr * PI / 2.0
	var span_x := w - 2.0 * rr
	var total_x := span_x + 2.0 * (arc + hang)
	var span_z := len_ - z0 - rr
	var total_z := span_z + arc + foot_hang
	var map := func(s: float, flat: float, edge0: float) -> Vector2:      # distance s along the cloth -> (out, down)
		if s <= flat:
			return Vector2(s, 0.0)
		var e := s - flat
		if e <= arc:
			var th := e / rr
			return Vector2(flat + rr * sin(th), rr * (1.0 - cos(th)))
		return Vector2(flat + rr + (e - arc) * 0.06, rr + (e - arc))
	var grid := []
	for j in rows + 1:
		var row := []
		var sz := total_z * j / rows
		var mz: Vector2 = map.call(sz, span_z, 0.0)
		for i in cols + 1:
			var sx := total_x * i / cols - total_x / 2.0
			var mx: Vector2 = map.call(absf(sx), span_x / 2.0, 0.0)
			var x := signf(sx) * mx.x
			var down := mx.y + mz.y
			var hang_k := clampf((mx.y - rr) / maxf(hang, 0.01), 0.0, 1.0) + clampf((mz.y - rr) / maxf(foot_hang, 0.01), 0.0, 1.0)
			var wob := sin(sz / len_ * folds * TAU + sx * 3.0) * amp * hang_k
			var x2 := x + signf(sx) * wob
			var z2 := z0 + mz.x + sin(sx / w * folds * TAU) * amp * clampf((mz.y - rr) / maxf(foot_hang, 0.01), 0.0, 1.0)
			var lift := 0.012 * (1.0 - absf(x) / (w / 2.0)) * (1.0 if down < 0.001 else 0.0)      # it humps a little over the middle
			row.append(xf * Vector3(x2, top - down + lift, z2))
		grid.append(row)
	_grid_mesh(mat, grid, cols, rows)

func _grid_mesh(mat: Material, grid: Array, cols: int, rows: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows:
		for i in cols:
			var p00: Vector3 = grid[j][i]
			var p10: Vector3 = grid[j][i + 1]
			var p01: Vector3 = grid[j + 1][i]
			var p11: Vector3 = grid[j + 1][i + 1]
			for tri in [[p00, p10, p11, Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1)], [p00, p11, p01, Vector2(i, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]]:
				for k in 3:
					st.set_uv(tri[3 + k] / 20.0)
					st.add_vertex(tri[k])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	add(mat, st.commit(), Transform3D.IDENTITY)

# ---------------------------------------------------------------- seats and tables

## a three-legged stool: a turned seat with a rounded edge, splayed legs, rungs; cushion (a Color) optional
func stool(xf: Transform3D, h := 0.46, r := 0.17, wood: Material = null, cushion = null) -> void:
	var m: Material = wood if wood != null else oak
	oturn(m, xf, PackedVector2Array([Vector2(0.0, h - 0.035), Vector2(r - 0.015, h - 0.035), Vector2(r, h - 0.025), Vector2(r + 0.002, h - 0.012),
		Vector2(r - 0.01, h), Vector2(0.0, h + 0.004)]), Vector3.ZERO, 24)
	var feet := []
	for k in 3:
		var a := TAU * k / 3.0 + 0.3
		var top := Vector3(cos(a) * r * 0.55, h - 0.035, sin(a) * r * 0.55)
		var foot := Vector3(cos(a) * r * 1.05, 0.0, sin(a) * r * 1.05)
		_leg(m, xf, top, foot, 0.018)
		feet.append([top, foot])
	for k in 3:
		var a: Array = feet[k]
		var b: Array = feet[(k + 1) % 3]
		var pa: Vector3 = a[1].lerp(a[0], 0.3)
		var pb: Vector3 = b[1].lerp(b[0], 0.3)
		orod(m, xf, pa, pb, 0.009, 6)
	if cushion != null:
		osoft(cloth_of("poly_wool_herringbone", cushion, 0.3), xf, Vector3(0, h + 0.022, 0), Vector3(r * 1.7, 0.04, r * 1.7), 0.018, 0.008)

## a turned leg from `top` to `foot` (a slender baluster: thicker in the middle, a bead under the seat)
func _leg(m: Material, xf: Transform3D, top: Vector3, foot: Vector3, r: float) -> void:
	var d := top - foot
	var len_ := d.length()
	var y := d / len_
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.8, 0.0), Vector2(r * 0.85, len_ * 0.1), Vector2(r * 1.1, len_ * 0.45),
		Vector2(r * 0.9, len_ * 0.8), Vector2(r * 1.15, len_ * 0.86), Vector2(r * 0.9, len_ * 0.9), Vector2(r * 0.95, len_), Vector2(0.0, len_)])
	turned(m, prof, xf * foot, 10, xf.basis * Basis(x, y, z))

## a plank bench along x, `length` long, seat at `h`, `depth` deep: two boards, splayed legs, a stretcher
func bench(xf: Transform3D, length: float, h := 0.44, depth := 0.34, wood: Material = null) -> void:
	var m: Material = wood if wood != null else oak
	var hw := length / 2.0
	for s in [-1.0, 1.0]:
		ospan(m, xf, Vector3(-hw, h - 0.045, 0.0 if s < 0 else depth / 2.0 + 0.003), Vector3(hw, h, depth / 2.0 - 0.003 if s < 0 else depth), 0.008)
	for sx in [-1.0, 1.0]:
		for sz in [0.0, 1.0]:
			var top := Vector3(sx * (hw - 0.14), h - 0.045, 0.06 + sz * (depth - 0.12))
			var foot := Vector3(sx * (hw - 0.07), 0.0, -0.01 + sz * (depth + 0.02))
			obeam(m, xf, foot, top, 0.045, 0.045, 0.006)
		ospan(m, xf, Vector3(sx * (hw - 0.13) - 0.02, h - 0.12, 0.05), Vector3(sx * (hw - 0.13) + 0.02, h - 0.045, depth - 0.05), 0.004)
	obeam(m, xf, Vector3(-hw + 0.11, 0.16, depth / 2.0), Vector3(hw - 0.11, 0.16, depth / 2.0), 0.04, 0.05, 0.005)

## a table: top with a moulded edge, aprons, turned legs on square blocks; `drawers` along the front (with brass knobs)
func table(xf: Transform3D, w: float, d: float, h := 0.76, wood: Material = null, drawers := 0) -> void:
	var m: Material = wood if wood != null else oak
	var hw := w / 2.0
	ospan(m, xf, Vector3(-hw, h - 0.032, 0.0), Vector3(hw, h, d), 0.008)
	ospan(m, xf, Vector3(-hw + 0.01, h - 0.045, 0.01), Vector3(hw - 0.01, h - 0.03, d - 0.01), 0.004)
	var ax := hw - 0.06
	var z0 := 0.06
	var z1 := d - 0.06
	for c in [Vector3(-ax, 0, z0), Vector3(ax, 0, z0), Vector3(-ax, 0, z1), Vector3(ax, 0, z1)]:
		obox(m, xf, Vector3(c.x, h - 0.12, c.z), Vector3(0.06, 0.13, 0.06), 0.006)
		oturn(m, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.024, 0.03), Vector2(0.018, 0.06), Vector2(0.024, 0.2),
			Vector2(0.03, (h - 0.19) * 0.55), Vector2(0.021, h - 0.24), Vector2(0.03, h - 0.205), Vector2(0.027, h - 0.185), Vector2(0.0, h - 0.185)]), Vector3(c.x, 0, c.z), 12)
	var ah := 0.11
	ospan(m, xf, Vector3(-ax, h - 0.045 - ah, z1 - 0.012), Vector3(ax, h - 0.045, z1 + 0.012), 0.004)      # the front apron
	ospan(m, xf, Vector3(-ax, h - 0.045 - ah, z0 - 0.012), Vector3(ax, h - 0.045, z0 + 0.012), 0.004)
	for sx in [-1.0, 1.0]:
		ospan(m, xf, Vector3(sx * ax - 0.012, h - 0.045 - ah, z0), Vector3(sx * ax + 0.012, h - 0.045, z1), 0.004)
	if drawers > 0:
		var dw := (2.0 * ax - 0.08) / drawers
		for i in drawers:
			var cx := -ax + 0.04 + dw * (i + 0.5)
			obox(m, xf, Vector3(cx, h - 0.045 - ah / 2.0, z1 + 0.014), Vector3(dw - 0.03, ah - 0.025, 0.012), 0.004)
			oturn(brass, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.008, 0.0), Vector2(0.006, 0.01), Vector2(0.012, 0.018), Vector2(0.0, 0.024)]),
				Vector3(cx, h - 0.045 - ah / 2.0, z1 + 0.02), 10, Basis(Vector3(1, 0, 0), PI / 2.0))

## a chair: seat, turned front legs, back legs rising into the back with three slats and a top rail
func chair(xf: Transform3D, wood: Material = null, seat_c = null) -> void:
	var m: Material = wood if wood != null else oak
	var h := 0.45
	var w := 0.42
	var d := 0.4
	ospan(m, xf, Vector3(-w / 2.0, h - 0.03, 0.0), Vector3(w / 2.0, h, d), 0.008)
	for sx in [-1.0, 1.0]:
		_leg(m, xf, Vector3(sx * (w / 2.0 - 0.03), h - 0.03, d - 0.03), Vector3(sx * (w / 2.0 - 0.02), 0.0, d - 0.02), 0.019)
		obeam(m, xf, Vector3(sx * (w / 2.0 - 0.03), 0.0, -0.02), Vector3(sx * (w / 2.0 - 0.03), h, 0.03), 0.034, 0.034, 0.005)
		obeam(m, xf, Vector3(sx * (w / 2.0 - 0.03), h, 0.03), Vector3(sx * (w / 2.0 - 0.035), 0.95, -0.03), 0.032, 0.034, 0.005)
		orod(m, xf, Vector3(sx * (w / 2.0 - 0.03), 0.16, 0.02), Vector3(sx * (w / 2.0 - 0.025), 0.16, d - 0.03), 0.01, 6)
	for k in 3:
		var y := 0.6 + k * 0.11
		var zb := 0.03 - (y - h) / (0.95 - h) * 0.06
		obox(m, xf, Vector3(0, y, zb), Vector3(w - 0.07, 0.05 if k < 2 else 0.075, 0.018), 0.004)
	if seat_c != null:
		osoft(cloth_of("poly_wool_herringbone", seat_c, 0.3), xf, Vector3(0, h + 0.02, d / 2.0), Vector3(w - 0.04, 0.035, d - 0.04), 0.015, 0.006)

# ---------------------------------------------------------------- casework

## a panelled door or drawer front: a frame of stiles and rails, a raised panel, at c in the frame (facing +z)
func panel_door(m: Material, xf: Transform3D, c: Vector3, w: float, h: float, knob := true) -> void:
	var s := 0.05
	ospan(m, xf, c + Vector3(-w / 2.0, -h / 2.0, 0.0), c + Vector3(-w / 2.0 + s, h / 2.0, 0.022), 0.004)
	ospan(m, xf, c + Vector3(w / 2.0 - s, -h / 2.0, 0.0), c + Vector3(w / 2.0, h / 2.0, 0.022), 0.004)
	ospan(m, xf, c + Vector3(-w / 2.0 + s, h / 2.0 - s, 0.0), c + Vector3(w / 2.0 - s, h / 2.0, 0.022), 0.004)
	ospan(m, xf, c + Vector3(-w / 2.0 + s, -h / 2.0, 0.0), c + Vector3(w / 2.0 - s, -h / 2.0 + s * 1.3, 0.022), 0.004)
	obox(m, xf, c + Vector3(0, 0.003 * 1.3, 0.012), Vector3(w - 2.0 * s - 0.004, h - 2.3 * s - 0.004, 0.012), 0.012)
	if knob:
		oturn(brass, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.009, 0.0), Vector2(0.006, 0.012), Vector2(0.013, 0.022), Vector2(0.0, 0.03)]),
			c + Vector3(w / 2.0 - s * 1.6, 0.0, 0.022), 10, Basis(Vector3(1, 0, 0), PI / 2.0))

## a dresser against a wall: a cupboard to `low` (two panelled doors), a top, and open shelves to `high` with a back and a
## cornice; returns the shelf heights (the top of each shelf board) so a room can stand things on them
func dresser(xf: Transform3D, w: float, d: float, low := 0.86, high := 1.9, shelves := 2, m: Material = null, upper_d := 0.26) -> Array:
	var mm: Material = m if m != null else oak
	var hw := w / 2.0
	ospan(mm, xf, Vector3(-hw + 0.02, 0.0, 0.03), Vector3(hw - 0.02, 0.08, d - 0.02), 0.004)      # the plinth
	for sx in [-1.0, 1.0]:
		ospan(mm, xf, Vector3(sx * hw, 0.0, 0.0), Vector3(sx * (hw - 0.022), low, d), 0.004)
	ospan(mm, xf, Vector3(-hw, 0.0, 0.0), Vector3(hw, low, 0.02), 0.0)      # back
	ospan(mm, xf, Vector3(-hw + 0.02, 0.08, 0.02), Vector3(hw - 0.02, 0.1, d - 0.03), 0.0)
	var dw := (w - 0.06) / 2.0
	for sx in [-1.0, 1.0]:
		panel_door(mm, xf, Vector3(sx * (dw / 2.0 + 0.005), 0.08 + (low - 0.1) / 2.0, d - 0.025), dw - 0.008, low - 0.11)
	ospan(mm, xf, Vector3(-hw - 0.025, low, 0.0), Vector3(hw + 0.025, low + 0.035, d + 0.025), 0.01)      # the top, over-sailing
	var tops := [low + 0.035]
	# the open shelves above
	var ud := upper_d
	ospan(mm, xf, Vector3(-hw + 0.03, low + 0.035, 0.0), Vector3(hw - 0.03, high, 0.015), 0.0)
	for sx in [-1.0, 1.0]:
		ospan(mm, xf, Vector3(sx * (hw - 0.03) - 0.011, low + 0.035, 0.0), Vector3(sx * (hw - 0.03) + 0.011, high, ud), 0.004)
	var gap := (high - low - 0.1) / (shelves + 1)
	for i in shelves:
		var y := low + 0.035 + gap * (i + 1)
		ospan(mm, xf, Vector3(-hw + 0.04, y - 0.02, 0.015), Vector3(hw - 0.04, y, ud - 0.005), 0.004)
		ospan(mm, xf, Vector3(-hw + 0.04, y - 0.045, ud - 0.02), Vector3(hw - 0.04, y - 0.02, ud - 0.005), 0.003)      # a plate rail lip
		tops.append(y)
	ospan(mm, xf, Vector3(-hw - 0.01, high - 0.02, 0.0), Vector3(hw + 0.01, high + 0.03, ud + 0.04), 0.01)
	ospan(mm, xf, Vector3(-hw - 0.035, high + 0.03, 0.0), Vector3(hw + 0.035, high + 0.07, ud + 0.06), 0.014)      # the cornice
	tops.append(high + 0.07)
	return tops

## an open bookcase against a wall: carcass, plinth, cornice and `n` shelves; returns the shelf tops
func bookcase(xf: Transform3D, w: float, d: float, h: float, n: int, m: Material = null) -> Array:
	var mm: Material = m if m != null else oak_dark
	var hw := w / 2.0
	ospan(mm, xf, Vector3(-hw, 0.0, 0.0), Vector3(hw, h, 0.015), 0.0)
	for sx in [-1.0, 1.0]:
		ospan(mm, xf, Vector3(sx * hw - 0.012, 0.0, 0.0), Vector3(sx * hw + 0.012, h, d), 0.004)
	ospan(mm, xf, Vector3(-hw, 0.0, 0.01), Vector3(hw, 0.09, d + 0.005), 0.006)
	ospan(mm, xf, Vector3(-hw - 0.03, h, 0.0), Vector3(hw + 0.03, h + 0.05, d + 0.035), 0.012)
	var tops := []
	var gap := (h - 0.09) / n
	for i in n:
		var y := 0.09 + gap * i + (0.0 if i == 0 else 0.0)
		if i > 0:
			ospan(mm, xf, Vector3(-hw + 0.012, y - 0.022, 0.015), Vector3(hw - 0.012, y, d - 0.005), 0.004)
		tops.append(y)
	return tops

# ---------------------------------------------------------------- shelves, brackets, books, bottles

## a wall shelf from u0 to u1 at height v (its top), `depth` deep, on forged scroll brackets
func wall_shelf(wall: String, u0: float, u1: float, v: float, depth := 0.22, m: Material = null) -> void:
	var f := frame(wall)
	var mm: Material = m if m != null else oak
	wspan(mm, f, Vector3(u0, v - 0.028, 0.0), Vector3(u1, v, depth), 0.008)
	wspan(mm, f, Vector3(u0 + 0.01, v - 0.04, depth - 0.022), Vector3(u1 - 0.01, v - 0.028, depth), 0.004)      # the nosing under the edge
	for u in [u0 + 0.14, u1 - 0.14]:
		bracket(wall, u, v - 0.028, depth - 0.04)

## a forged shelf bracket in a wall's frame at u: a strap down the wall, an arm under the shelf and a scrolled brace
func bracket(wall: String, u: float, v: float, depth: float) -> void:
	var f := frame(wall)
	var R := minf(depth * 0.78, 0.16)
	var strap := v - R - 0.05
	var w := func(a: float, b: float) -> Vector3:
		return f * Vector3(u, b, a)
	rib(iron, [w.call(0.006, strap - 0.03), w.call(0.006, v - 0.006)], 0.012, 0.022, 0.003)
	rib(iron, [w.call(0.0, v - 0.008), w.call(depth, v - 0.008)], 0.012, 0.018, 0.003)
	var arc := []
	for i in 13:
		var th := PI - (PI / 2.0) * i / 12.0
		arc.append(w.call(R + R * cos(th) + 0.008, v - 0.01 - R + R * sin(th)))
	rib(iron, arc, 0.011, 0.016, 0.003)
	var curl := []      # a small scroll where the brace meets the arm, and a curl at the strap's foot
	for i in 15:
		var th := TAU * i / 14.0
		var r := 0.028 * (1.0 - 0.55 * float(i) / 14.0)
		curl.append(w.call(R * 0.72 + r * cos(th), v - 0.05 + r * sin(th)))
	rib(iron, curl, 0.009, 0.012, 0.002)
	for p in [w.call(0.0, strap + 0.02), w.call(0.0, v - 0.05)]:
		turned(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.008, 0.0), Vector2(0.007, 0.006), Vector2(0.0, 0.009)]), p, 8, f.basis * Basis(Vector3(1, 0, 0), PI / 2.0))

## a row of books standing on a shelf in frame xf, along x from x0 to x1, the shelf top at y, spines at the front z; a few
## lean at the end. Each book: two boards, a spine with raised bands, a page block set back from the edges
func books(xf: Transform3D, x0: float, x1: float, y: float, z_front: float, seed_: int, tall := 0.26, deep := 0.18, palette: Array = []) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var cols: Array = palette if not palette.is_empty() else [Color("6a2a24"), Color("2e4a3a"), Color("3a3a5a"), Color("7a5a2a"), Color("4a2a3a"), Color("5a3020"), Color("2a3a4a"), Color("8a6a3a")]
	var x := x0
	while x < x1 - 0.02:
		var bw := r.randf_range(0.022, 0.05)
		if x + bw > x1:
			break
		var bh := tall * r.randf_range(0.72, 1.0)
		var bd := deep * r.randf_range(0.8, 1.0)
		var c: Color = cols[r.randi() % cols.size()]
		var lean := 0.0
		if x + bw > x1 - 0.12 and r.randf() < 0.5:
			lean = r.randf_range(0.08, 0.22)
		var bx := Transform3D(Basis(Vector3(0, 0, 1), -lean), Vector3(x + bw / 2.0 + sin(lean) * bh * 0.5, y, z_front - bd / 2.0))
		book(xf * bx, bw, bh, bd, c, r.randf() < 0.45, r.randi_range(2, 4))
		x += bw + (sin(lean) * bh * 1.5 + 0.004 if lean > 0.0 else r.randf_range(0.0, 0.004))      # a leaning book's top clears the next

## one book standing on its tail, spine to +z, in frame xf (origin at the middle of its foot)
func book(xf: Transform3D, w: float, h: float, d: float, c: Color, leather: bool, bands := 3) -> void:
	var cm := cover_of(c, leather)
	var b := 0.003
	obox(cm, xf, Vector3(-w / 2.0 + b / 2.0, h / 2.0, 0.0), Vector3(b, h, d), 0.001)
	obox(cm, xf, Vector3(w / 2.0 - b / 2.0, h / 2.0, 0.0), Vector3(b, h, d), 0.001)
	obox(cm, xf, Vector3(0.0, h / 2.0, d / 2.0 - b / 2.0), Vector3(w + 0.002, h, b + 0.002), 0.0015)
	obox(paper_m, xf, Vector3(0.0, h / 2.0, -0.002), Vector3(w - 2.0 * b, h - 0.008, d - 0.008), 0.001)
	if leather:
		for k in bands:
			var y := h * (0.22 + 0.56 * (k + 0.5) / bands)
			obox(cm, xf, Vector3(0.0, y, d / 2.0 + 0.0015), Vector3(w + 0.003, 0.006, 0.004), 0.0015)
		obox(brass, xf, Vector3(0.0, h * 0.82, d / 2.0 + 0.0014), Vector3(w * 0.6, 0.012, 0.0012), 0.0)      # a gilt label

## a turned glass bottle at c in frame xf: kinds "round" (apothecary), "square-shoulder", "flask", "jar"; cork or
## glass stopper; a paper label on the front
func bottle(xf: Transform3D, c: Vector3, kind: String, tint: Color, s := 1.0, label := true) -> void:
	var g := glass_of(tint)
	var p: PackedVector2Array
	match kind:
		"jar":
			p = PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.034, 0.0), Vector2(0.038, 0.006), Vector2(0.038, 0.085), Vector2(0.03, 0.095), Vector2(0.03, 0.105), Vector2(0.0, 0.106)])
		"flask":
			p = PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.042, 0.03), Vector2(0.036, 0.07), Vector2(0.014, 0.1), Vector2(0.011, 0.15), Vector2(0.014, 0.155), Vector2(0.0, 0.156)])
		"square-shoulder":
			p = PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.028, 0.0), Vector2(0.03, 0.006), Vector2(0.03, 0.12), Vector2(0.012, 0.135), Vector2(0.01, 0.16), Vector2(0.013, 0.165), Vector2(0.0, 0.166)])
		_:
			p = PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.033, 0.008), Vector2(0.033, 0.09), Vector2(0.026, 0.11), Vector2(0.013, 0.124), Vector2(0.011, 0.145), Vector2(0.014, 0.15), Vector2(0.0, 0.151)])
	var sc := Basis.from_scale(Vector3(s, s, s))
	oturn(g, xf, p, c, 16, sc)
	var top: float = p[p.size() - 1].y * s
	var neck: float = p[p.size() - 2].x * s
	if kind == "jar":
		oturn(cork_m if tint.v < 0.5 else wood_lid(), xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.036, 0.014), Vector2(0.0, 0.016)]).duplicate(), c + Vector3(0, top - 0.003, 0), 14, sc)
	else:
		oturn(cork_m, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(neck * 0.85, 0.0), Vector2(neck, 0.02), Vector2(0.0, 0.022)]), c + Vector3(0, top - 0.012 * s, 0), 10)
	if label:
		var lw: float = p[2].x * s * 1.1
		obox(paper_m, xf, c + Vector3(0, top * 0.42, p[2].x * s + 0.0015), Vector3(lw, top * 0.28, 0.001), 0.0)

var _lid: StandardMaterial3D
func wood_lid() -> StandardMaterial3D:
	if _lid == null:
		_lid = Kit.pbr("oak", Color("8a6a48"), 0.2, 0.6, 0.0, 0.7)
	return _lid

# ---------------------------------------------------------------- beds

## an iron bedstead painted cream, head at the frame's origin, foot at +z len: tube posts and rails, spindles, brass
## finials, angle-iron sides, a woven-wire base, a ticking mattress, sheet turned down over a wool blanket, a pillow
func iron_bed(xf: Transform3D, w := 0.92, len_ := 1.9, blanket := Color("9fb4c8"), top := 0.52) -> void:
	var hw := w / 2.0
	var heads := [[0.0, 1.08, 0.46], [len_, 0.8, 0.44]]      # z, post height, lower rail
	for hd in heads:
		var z: float = hd[0]
		var ph: float = hd[1]
		var lo: float = hd[2]
		for sx in [-1.0, 1.0]:
			orod(bed_iron, xf, Vector3(sx * hw, 0.0, z), Vector3(sx * hw, ph, z), 0.019, 12)
			oturn(brass, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.018, 0.012), Vector2(0.026, 0.03), Vector2(0.03, 0.045),
				Vector2(0.022, 0.065), Vector2(0.008, 0.075), Vector2(0.0, 0.078)]), Vector3(sx * hw, ph, z), 16)
			oturn(bed_iron, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.024, 0.02), Vector2(0.0, 0.022)]), Vector3(sx * hw, 0.0, z), 12)      # castor cups
		var hi := ph - 0.07
		orod(bed_iron, xf, Vector3(-hw, hi, z), Vector3(hw, hi, z), 0.016, 10)
		orod(bed_iron, xf, Vector3(-hw, lo, z), Vector3(hw, lo, z), 0.014, 10)
		var n := 9
		for i in range(1, n):
			var x := -hw + w * i / n
			orod(bed_iron, xf, Vector3(x, lo, z), Vector3(x, hi, z), 0.0075, 8)
		# a brass medallion in the middle of the head
		if z == 0.0:
			ring(brass, xf * Vector3(0.0, (lo + hi) / 2.0, z), 0.07, 0.007, xf.basis * Basis(Vector3(1, 0, 0), PI / 2.0), 24)
	for sx in [-1.0, 1.0]:      # angle-iron side rails
		ospan(bed_iron, xf, Vector3(sx * hw - 0.018 * sx - 0.012, top - 0.2, 0.0), Vector3(sx * hw - 0.018 * sx + 0.012, top - 0.165, len_), 0.002)
	for i in 14:      # the woven-wire base, seen between mattress and rail
		var z := 0.08 + (len_ - 0.16) * i / 13.0
		orod(iron, xf, Vector3(-hw + 0.02, top - 0.175, z), Vector3(hw - 0.02, top - 0.175, z), 0.003, 4)
	# mattress, blanket, turned-down sheet, pillow
	var mt := top - 0.02
	osoft(ticking_m, xf, Vector3(0.0, mt - 0.075, len_ / 2.0), Vector3(w - 0.05, 0.15, len_ - 0.05), 0.05, 0.006)
	var bm := cloth_of("poly_wool_herringbone", blanket, 0.35)
	drape(bm, xf, w + 0.02, len_ - 0.02, mt + 0.008, 0.2, 0.2, 4.0, 0.02, 0.36)      # wide enough to hang outside the rails
	drape(sheet_m, xf, w + 0.04, 0.62, mt + 0.018, 0.22, 0.0, 3.0, 0.012, 0.3)      # the sheet folded back over the blanket's top
	osoft(cloth_of("linen", Color("fbf8f2"), 0.4), xf, Vector3(0.0, mt + 0.07, 0.24), Vector3(w * 0.62, 0.11, 0.36), 0.05, 0.03)

# ---------------------------------------------------------------- a folding screen

## three leaves of `leaf_w` standing zig-zag from the frame's origin along +x: oak frames with feet, gathered linen
func screen(xf: Transform3D, leaves := 3, leaf_w := 0.52, h := 1.62, c := Color("f0e6cc"), ang: Array = [0.35, -0.35, 0.35, -0.35]) -> void:
	var cm := cloth_of("linen", c, 0.4)
	var p := Vector3.ZERO
	for i in leaves:
		var a: float = ang[i % ang.size()]
		var d := Vector3(cos(a), 0.0, sin(a)) * leaf_w
		var q := p + d
		for e in [p, q]:
			obeam(oak, xf, e + Vector3(0, 0.0, 0), e + Vector3(0, h, 0), 0.032, 0.032, 0.005)
			oturn(oak, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.024, 0.02), Vector2(0.012, 0.04), Vector2(0.0, 0.045)]), e + Vector3(0, h, 0), 10)
		var inset := d.normalized() * 0.02
		obeam(oak, xf, p + inset + Vector3(0, h - 0.05, 0), q - inset + Vector3(0, h - 0.05, 0), 0.03, 0.05, 0.004)
		obeam(oak, xf, p + inset + Vector3(0, 0.12, 0), q - inset + Vector3(0, 0.12, 0), 0.03, 0.05, 0.004)
		for e in [p, q]:      # feet
			var side := Vector3(-d.z, 0, d.x).normalized() * 0.1
			obeam(oak, xf, e - side + Vector3(0, 0.015, 0), e + side + Vector3(0, 0.015, 0), 0.03, 0.03, 0.004)
		var a3 := xf * (p + inset + Vector3(0, h - 0.08, 0))
		var b3 := xf * (q - inset + Vector3(0, h - 0.08, 0))
		cloth(cm, a3, b3, h - 0.24, 6.0, 0.012, 24, 10)
		p = q

func _process(delta: float) -> void:
	super._process(delta)
	for i in glows.size():
		var g: Light3D = glows[i]
		if not g.has_meta("base"):
			g.set_meta("base", g.light_energy)
		g.light_energy = float(g.get_meta("base")) * (0.85 + 0.12 * sin(t * 7.3 + i * 2.1) + 0.06 * sin(t * 17.0 + i))

## a chest of drawers against a wall: carcass, plinth, top, `rows` x `cols` drawers with brass cup handles
func drawers(xf: Transform3D, w: float, d: float, h: float, rows := 3, cols := 2, m: Material = null) -> void:
	var mm: Material = m if m != null else oak
	var hw := w / 2.0
	ospan(mm, xf, Vector3(-hw, 0.0, 0.0), Vector3(hw, h - 0.03, d - 0.02), 0.004)
	ospan(mm, xf, Vector3(-hw - 0.02, h - 0.03, 0.0), Vector3(hw + 0.02, h, d + 0.02), 0.008)
	ospan(oak_dark, xf, Vector3(-hw + 0.02, 0.0, 0.02), Vector3(hw - 0.02, 0.07, d - 0.01), 0.004)
	var dw := (w - 0.06) / cols
	var dh := (h - 0.14) / rows
	for rr in rows:
		for cc in cols:
			var c := Vector3(-hw + 0.03 + dw * (cc + 0.5), 0.08 + dh * (rr + 0.5), d - 0.012)
			obox(mm, xf, c, Vector3(dw - 0.012, dh - 0.012, 0.022), 0.006)
			oturn(brass, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.032, 0.01), Vector2(0.0, 0.012)]), c + Vector3(0, 0.0, 0.011), 14, Basis(Vector3(1, 0, 0), PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.55)))
			orod(brass, xf, c + Vector3(-0.035, -0.012, 0.025), c + Vector3(0.035, -0.012, 0.025), 0.004, 6)

## a reel of thread standing on its end
func reel(xf: Transform3D, c: Vector3, col: Color) -> void:
	oturn(wood_lid(), xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.024, 0.008), Vector2(0.0, 0.008)]), c, 14)
	oturn(cloth_of("linen", col, 0.05), xf, PackedVector2Array([Vector2(0.0, 0.008), Vector2(0.019, 0.008), Vector2(0.021, 0.035), Vector2(0.019, 0.062), Vector2(0.0, 0.062)]), c, 14)
	oturn(wood_lid(), xf, PackedVector2Array([Vector2(0.0, 0.062), Vector2(0.024, 0.062), Vector2(0.024, 0.07), Vector2(0.0, 0.07)]), c, 14)

# ---------------------------------------------------------------- upholstery, a desk, small tables, a lamp, a perch

## an upholstered sofa (or with seats = 1 an armchair): back against local z = 0, front at +z, `w` wide and `d` deep,
## its seat cushions' tops at seat_h; turned bun feet, a sprung base, rolled arms, a raked back, each soft piece its own
## rounded, bulging mesh in the cloth
func sofa(xf: Transform3D, w: float, d: float, seat_h := 0.46, c := Color("6a2a2a"), seats := 3, back_h := 0.92, cloth := "velour_velvet") -> void:
	var m := cloth_of(cloth, c, 0.35)
	var hw := w / 2.0
	var arm := 0.16 if seats > 1 else 0.14
	for sx in [-1.0, 1.0]:
		for z in [0.07, d - 0.07]:
			oturn(oak_dark, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.042, 0.035), Vector2(0.03, 0.075), Vector2(0.0, 0.08)]), Vector3(sx * (hw - 0.07), 0.0, z), 12)
	var base_top := seat_h - 0.13
	osoft(m, xf, Vector3(0.0, (0.08 + base_top) / 2.0, d / 2.0 + 0.01), Vector3(w - 0.04, base_top - 0.08, d - 0.02), 0.04, 0.0)
	var sw := (w - 2.0 * arm) / seats
	for i in seats:
		osoft(m, xf, Vector3(-hw + arm + sw * (i + 0.5), seat_h - 0.065, 0.2 + (d - 0.2) / 2.0), Vector3(sw - 0.01, 0.13, d - 0.22), 0.045, 0.018)
	add(m, soft_mesh(Vector3(w - 0.06, back_h - base_top, 0.2), 0.07, 0.01), xf * Transform3D(Basis(Vector3(1, 0, 0), -0.12), Vector3(0.0, (base_top + back_h) / 2.0, 0.11)))
	for sx in [-1.0, 1.0]:
		osoft(m, xf, Vector3(sx * (hw - arm / 2.0), (0.08 + seat_h + 0.17) / 2.0, d / 2.0), Vector3(arm, seat_h + 0.17 - 0.08, d), 0.065, 0.0)
		osoft(m, xf, Vector3(sx * (hw - arm / 2.0), seat_h + 0.15, d / 2.0 + 0.01), Vector3(arm + 0.03, 0.09, d), 0.045, 0.0)      # the roll

## a pedestal desk: two pedestals of drawers with a kneehole between, a top with a tooled leather writing surface. Front
## (the drawers, where you sit) at +z; the top at h
func pedestal_desk(xf: Transform3D, w: float, d: float, h := 0.8, m: Material = null, leather := Color("2f4a34")) -> void:
	var mm: Material = m if m != null else oak_dark
	var hw := w / 2.0
	var pw := 0.52
	for sx in [-1.0, 1.0]:
		var px: float = sx * (hw - pw / 2.0 - 0.02)
		ospan(mm, xf, Vector3(px - pw / 2.0, 0.0, 0.03), Vector3(px + pw / 2.0, h - 0.05, d - 0.03), 0.006)
		ospan(oak_dark, xf, Vector3(px - pw / 2.0 + 0.01, 0.0, 0.04), Vector3(px + pw / 2.0 - 0.01, 0.07, d - 0.02), 0.004)      # the plinth
		var dh := (h - 0.05 - 0.09) / 4.0
		for k in 4:
			var c := Vector3(px, 0.08 + dh * (k + 0.5), d - 0.02)
			panel_door(mm, xf, c - Vector3(0, 0, 0.012), pw - 0.05, dh - 0.015, false)
			oturn(brass, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.032, 0.01), Vector2(0.0, 0.012)]), c + Vector3(0, 0.0, 0.012), 14, Basis(Vector3(1, 0, 0), PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.55)))
			orod(brass, xf, c + Vector3(-0.04, -0.014, 0.026), c + Vector3(0.04, -0.014, 0.026), 0.004, 6)
	ospan(mm, xf, Vector3(-hw + pw + 0.02, h - 0.17, 0.05), Vector3(hw - pw - 0.02, h - 0.05, 0.08), 0.004)      # the modesty panel
	ospan(mm, xf, Vector3(-hw + pw + 0.02, h - 0.17, d - 0.05), Vector3(hw - pw - 0.02, h - 0.05, d - 0.02), 0.004)      # the frieze drawer
	oturn(brass, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.01, 0.0), Vector2(0.007, 0.012), Vector2(0.013, 0.02), Vector2(0.0, 0.026)]), Vector3(0, h - 0.11, d - 0.02), 10, Basis(Vector3(1, 0, 0), PI / 2.0))
	for sx in [-1.0, 1.0]:      # panelled ends and back, so the room side is a piece of furniture too
		var px2: float = sx * (hw - pw / 2.0 - 0.02)
		panel_door(mm, xf, Vector3(px2, (h - 0.05) / 2.0 + 0.02, 0.018), pw - 0.06, h - 0.2, false)
	ospan(mm, xf, Vector3(-hw - 0.02, h - 0.05, -0.02), Vector3(hw + 0.02, h - 0.01, d + 0.02), 0.012)      # the top, moulded
	ospan(cloth_of("book_leather", leather, 0.3), xf, Vector3(-hw + 0.1, h - 0.01, 0.12), Vector3(hw - 0.1, h - 0.004, d - 0.1), 0.0)      # the leather
	for z in [0.115, d - 0.095]:      # the gilt tooling round it
		ospan(brass, xf, Vector3(-hw + 0.1, h - 0.0045, z - 0.004), Vector3(hw - 0.1, h - 0.003, z), 0.0)

## a round table on a turned pillar and three splayed feet, its top at h
func round_table(xf: Transform3D, r: float, h: float, m: Material = null) -> void:
	var mm: Material = m if m != null else oak
	oturn(mm, xf, PackedVector2Array([Vector2(0.0, h - 0.03), Vector2(r - 0.02, h - 0.03), Vector2(r, h - 0.022), Vector2(r + 0.004, h - 0.01), Vector2(r - 0.008, h), Vector2(0.0, h + 0.002)]), Vector3.ZERO, 32)
	oturn(mm, xf, PackedVector2Array([Vector2(0.0, 0.1), Vector2(0.05, 0.1), Vector2(0.034, 0.16), Vector2(0.046, 0.26), Vector2(0.03, (h + 0.2) * 0.5),
		Vector2(0.026, h - 0.14), Vector2(0.044, h - 0.1), Vector2(0.06, h - 0.05), Vector2(0.0, h - 0.03)]), Vector3.ZERO, 16)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var dv := Vector3(cos(a), 0.0, sin(a))
		var reach := clampf(r * 0.85, 0.2, 0.34)
		rib(mm, [xf * (Vector3(0.0, 0.17, 0.0) + dv * 0.03), xf * (Vector3(0.0, 0.08, 0.0) + dv * reach * 0.55), xf * (Vector3(0.0, 0.02, 0.0) + dv * reach)], 0.034, 0.04, 0.006)

## a brass oil lamp with a glass chimney and an etched globe, lit: a real light in the room, its flame breathing
func table_lamp(p: Vector3, energy := 0.6, range_ := 3.5) -> void:
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.072, 0.012), Vector2(0.03, 0.03), Vector2(0.02, 0.09), Vector2(0.05, 0.12),
		Vector2(0.065, 0.16), Vector2(0.05, 0.2), Vector2(0.026, 0.215), Vector2(0.0, 0.22)]), p, 20)
	var globe := StandardMaterial3D.new()
	globe.albedo_color = Color(1.0, 0.95, 0.85, 0.55)
	globe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	globe.roughness = 0.35
	globe.emission_enabled = true
	globe.emission = Color(1.0, 0.78, 0.5)
	globe.emission_energy_multiplier = 1.2
	no_shadow[globe] = true
	turned(globe, PackedVector2Array([Vector2(0.03, 0.22), Vector2(0.07, 0.25), Vector2(0.085, 0.3), Vector2(0.07, 0.35), Vector2(0.03, 0.37)]), p, 20)
	turned(glass_of(Color(1.0, 1.0, 1.0, 0.18)), PackedVector2Array([Vector2(0.022, 0.36), Vector2(0.024, 0.44), Vector2(0.018, 0.5)]), p, 14)
	var l := OmniLight3D.new()
	l.name = "lamp_light"
	root.add_child(l)
	l.position = p + Vector3(0.0, 0.3, 0.0)
	l.light_color = Color(1.0, 0.8, 0.56)
	l.light_energy = energy
	l.omni_range = range_
	l.shadow_enabled = true
	glows.append(l)

## a bird's perch on a stand: a cross foot, a turned pole, a T-bar wrapped in leather at its top (h), a seed tray
func perch(xf: Transform3D, h := 1.36, m: Material = null) -> void:
	var mm: Material = m if m != null else oak
	for yaw in [0.0, PI / 2.0]:
		obox(mm, xf, Vector3(0.0, 0.025, 0.0), Vector3(0.46, 0.05, 0.06), 0.008, yaw)
	oturn(mm, xf, PackedVector2Array([Vector2(0.0, 0.05), Vector2(0.045, 0.05), Vector2(0.03, 0.09), Vector2(0.024, 0.3), Vector2(0.02, h - 0.2), Vector2(0.03, h - 0.14), Vector2(0.018, h - 0.1), Vector2(0.0, h - 0.06)]), Vector3.ZERO, 12)
	oturn(mm, xf, PackedVector2Array([Vector2(0.0, 0.5), Vector2(0.15, 0.5), Vector2(0.155, 0.52), Vector2(0.14, 0.53), Vector2(0.03, 0.525), Vector2(0.0, 0.53)]), Vector3.ZERO, 24)      # the seed tray
	orod(mm, xf, Vector3(-0.26, h, 0.0), Vector3(0.26, h, 0.0), 0.022, 10)
	orod(cloth_of("book_leather", Color("6a4a30"), 0.2), xf, Vector3(-0.17, h, 0.0), Vector3(0.17, h, 0.0), 0.025, 10)
	for sx in [-1.0, 1.0]:
		oturn(mm, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.032, 0.02), Vector2(0.0, 0.03)]), Vector3(sx * 0.26, h, 0.0), 12, Basis(Vector3(0, 0, 1), -sx * PI / 2.0))
	obeam(mm, xf, Vector3(0.0, h - 0.06, 0.0), Vector3(0.0, h - 0.0, 0.0), 0.045, 0.045, 0.006)

## a glass jar of sea-glass marbles: a blown jar with a cork, the marbles piled inside it
func marble_jar(p: Vector3, r := 0.07, h := 0.16, n := 40) -> void:
	turned(glass_of(Color(0.92, 0.97, 0.98, 0.22)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.9, 0.0), Vector2(r, 0.02), Vector2(r, h * 0.8), Vector2(r * 0.7, h * 0.92), Vector2(r * 0.62, h)]), p, 24)
	turned(cork_m, PackedVector2Array([Vector2(0.0, h - 0.012), Vector2(r * 0.6, h - 0.012), Vector2(r * 0.64, h + 0.02), Vector2(0.0, h + 0.022)]), p, 16)
	var rr := RandomNumberGenerator.new()
	rr.seed = 811
	var tints := [Color(0.5, 0.8, 0.72, 0.75), Color(0.35, 0.62, 0.78, 0.75), Color(0.7, 0.86, 0.66, 0.7), Color(0.9, 0.92, 0.88, 0.6), Color(0.38, 0.55, 0.5, 0.8)]
	var mr := 0.011
	var y := mr + 0.003
	var placed := 0
	while placed < n and y < h * 0.62:
		var ring_r := r - mr - 0.006
		for k in 7:
			var a := TAU * k / 7.0 + y * 31.0
			var rad := rr.randf_range(0.0, ring_r)
			var q := p + Vector3(cos(a) * rad, y, sin(a) * rad)
			var s := SphereMesh.new()
			s.radius = mr * rr.randf_range(0.85, 1.15)
			s.height = s.radius * 2.0
			s.radial_segments = 10
			s.rings = 6
			add(glass_of(tints[rr.randi() % tints.size()]), s, Transform3D(Basis.IDENTITY, q))
			placed += 1
		y += mr * 1.5

## a polish-layer model (room_polish.gd: one child of Polish per prop, at its spot) moved to `to`, turned to yaw (degrees),
## for a prop the layer had put in a doorway, over a window or through a piece of furniture; returns it (null if none there)
func move_prop(near: Vector3, to: Vector3, yaw_deg = null) -> Node3D:
	var p := room.get_node_or_null("Polish")
	if p == null:
		return null
	for c in p.get_children():
		if c is Node3D and not c is MeshInstance3D and (c as Node3D).position.distance_to(near) < 0.06:
			c.position = to
			if yaw_deg != null:
				c.rotation.y = deg_to_rad(float(yaw_deg))
			return c
	push_warning("shell_props: no polish prop at %s" % str(near))
	return null

## a parcel: a box wrapped in brown paper, its folded ends showing, tied both ways with string, a red wax seal and a label
func parcel(xf: Transform3D, c: Vector3, size: Vector3, yaw := 0.0, seed_ := 0) -> void:
	var kraft := Kit.pbr("paper002", Color("b8946a"), 0.35, 0.5, 0.0, 0.85)
	var string_m := cloth_of("linen", Color("d8ccb0"), 0.05)
	var b := Basis(Vector3.UP, yaw)
	var t := xf * Transform3D(b, c)
	add(kraft, block_mesh(size, 0.012), t)
	var h := size / 2.0
	var fold := minf(size.y, size.z) * 0.5
	for s in [-1.0, 1.0]:      # the folded paper on each end: its flaps' diamond laid on the face, inside the face's edges
		add(kraft, block_mesh(Vector3(0.002, fold, fold), 0.0), t * Transform3D(Basis(Vector3(1, 0, 0), PI / 4.0), Vector3(s * (h.x + 0.001), 0.0, 0.0)))
	for k in [0, 1]:      # string round it both ways, crossing on top
		if k == 0:
			add(string_m, block_mesh(Vector3(size.x + 0.006, size.y + 0.006, 0.004), 0.0), t)
		else:
			add(string_m, block_mesh(Vector3(0.004, size.y + 0.006, size.z + 0.006), 0.0), t)
	var rr := RandomNumberGenerator.new()
	rr.seed = 300 + seed_
	add(Kit.flat(Color("8a1a14"), 0.35), block_mesh(Vector3(0.03, 0.006, 0.03), 0.008), t * Transform3D(Basis(Vector3.UP, rr.randf() * TAU), Vector3(0.0, h.y + 0.004, 0.0)))
	add(paper_m, block_mesh(Vector3(minf(0.12, size.x * 0.5), 0.002, minf(0.08, size.z * 0.4)), 0.0), t * Transform3D(Basis(Vector3.UP, rr.randf_range(-0.2, 0.2)), Vector3(size.x * rr.randf_range(-0.2, 0.2), h.y + 0.002, size.z * 0.22)))

## a brass wall sconce in a wall's frame at u: a backplate, a curved arm and a drip pan under a candle standing at y
func wall_sconce(wall: String, u: float, y: float, out := 0.13) -> void:
	var f := frame(wall)
	turned(brass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.05, 0.012), Vector2(0.0, 0.016)]), f * Vector3(u, y - 0.12, 0.0), 18, f.basis * Basis(Vector3(1, 0, 0), PI / 2.0))
	var pts := []
	for k in 7:
		var a := float(k) / 6.0
		pts.append(f * Vector3(u, y - 0.12 - 0.05 * sin(a * PI) + a * 0.08, 0.012 + a * (out - 0.012)))
	rib(brass, pts, 0.012, 0.012, 0.003)
	turned(brass, PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.012, -0.02), Vector2(0.05, -0.008), Vector2(0.055, 0.0), Vector2(0.02, 0.0), Vector2(0.018, 0.03), Vector2(0.0, 0.03)]), f * Vector3(u, y - 0.03, out), 18)

## a cork noticeboard in an oak frame on a wall, u0..u1 by v0..v1, with notices pinned to it
func noticeboard(wall: String, u0: float, u1: float, v0: float, v1: float, seed_ := 0) -> void:
	var f := frame(wall)
	wspan(cork_m, f, Vector3(u0, v0, 0.0), Vector3(u1, v1, 0.02), 0.0)
	for e in [[u0 - 0.04, v0 - 0.04, u0, v1 + 0.04], [u1, v0 - 0.04, u1 + 0.04, v1 + 0.04], [u0, v0 - 0.04, u1, v0], [u0, v1, u1, v1 + 0.04]]:
		wspan(oak, f, Vector3(e[0], e[1], 0.0), Vector3(e[2], e[3], 0.035), 0.006)
	var rr := RandomNumberGenerator.new()
	rr.seed = 900 + seed_
	var tints := [Color("f3ead6"), Color("e8dcc0"), Color("f0e4d0"), Color("dcd8c8"), Color("e8d0b8")]
	var pins := [Color("a82020"), Color("2a4a8a"), Color("c8a030"), Color("2a6a3a")]
	for k in 9:
		var w := rr.randf_range(0.12, 0.24)
		var h := rr.randf_range(0.14, 0.26)
		var cu := rr.randf_range(u0 + w / 2.0 + 0.02, u1 - w / 2.0 - 0.02)
		var cv := rr.randf_range(v0 + h / 2.0 + 0.02, v1 - h / 2.0 - 0.02)
		var tilt := rr.randf_range(-0.08, 0.08)
		var pm := Kit.pbr("paper002", tints[k % tints.size()], 0.3, 0.3, 0.0, 0.9)
		add(pm, block_mesh(Vector3(w, h, 0.002), 0.0), Transform3D(f.basis * Basis(Vector3(0, 0, 1), tilt), f * Vector3(cu, cv, 0.022 + k * 0.0015)))
		for line in range(2, int(h / 0.025) - 1):      # pencilled lines of writing
			var lw := w * rr.randf_range(0.5, 0.85)
			add(Kit.flat(Color("4a4a50"), 0.9), block_mesh(Vector3(lw, 0.003, 0.0005), 0.0), Transform3D(f.basis * Basis(Vector3(0, 0, 1), tilt), f * Vector3(cu + (lw - w * 0.8) / 2.0 * cos(tilt), cv + h / 2.0 - line * 0.025, 0.0235 + k * 0.0015)))
		oturn(Kit.flat(pins[k % pins.size()], 0.3, 0.2), f, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.007, 0.0), Vector2(0.006, 0.008), Vector2(0.0, 0.01)]), Vector3(cu, cv + h / 2.0 - 0.02, 0.025 + k * 0.0015), 10, Basis(Vector3(1, 0, 0), PI / 2.0))

## a small cast-iron cookstove at c (its foot), top plate at top_h: cabriole legs, a firebox door with the fire showing
## through its grille, an ash drawer, two hob lids with lifting slots, a brass rail round the front, a flue up to flue_top.
## Its fire lights the floor (a real light, breathing)
func cookstove(c: Vector3, w := 0.6, d := 0.5, top_h := 0.9, flue_top := 2.6, face := 0.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, face), c)
	var hw := w / 2.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			obeam(iron, xf, Vector3(sx * (hw - 0.03), 0.0, sz * (d / 2.0 - 0.03)), Vector3(sx * (hw - 0.05), 0.16, sz * (d / 2.0 - 0.05)), 0.04, 0.04, 0.008)
	ospan(iron, xf, Vector3(-hw, 0.16, -d / 2.0), Vector3(hw, top_h - 0.04, d / 2.0), 0.012)
	ospan(iron, xf, Vector3(-hw - 0.02, top_h - 0.04, -d / 2.0 - 0.02), Vector3(hw + 0.02, top_h, d / 2.0 + 0.02), 0.01)      # the top plate
	for k in 2:      # the hob lids, each with its lifting slot
		var lx := -hw + w * (0.3 + 0.4 * k)
		oturn(iron, xf, PackedVector2Array([Vector2(0.0, top_h), Vector2(0.1, top_h), Vector2(0.1, top_h + 0.006), Vector2(0.0, top_h + 0.008)]), Vector3(lx, 0.0, 0.0), 24)
		ring(iron, xf * Vector3(lx, top_h + 0.004, 0.0), 0.1, 0.004, xf.basis, 24)
		obox(iron_dark(), xf, Vector3(lx, top_h + 0.009, 0.0), Vector3(0.05, 0.004, 0.012), 0.0)
	var fz := d / 2.0 + 0.005
	ospan(iron, xf, Vector3(-hw + 0.06, 0.3, fz - 0.01), Vector3(0.05, top_h - 0.12, fz + 0.015), 0.006)      # the firebox door
	for k in 5:      # its grille, the fire behind
		var gx := -hw + 0.1 + k * ((hw - 0.1) / 5.0)      # all five inside the door
		ospan(ember_m, xf, Vector3(gx, 0.42, fz + 0.012), Vector3(gx + 0.025, 0.5, fz + 0.017), 0.0)
	oturn(brass, xf, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.008, 0.03), Vector2(0.0, 0.034)]), Vector3(0.02, 0.55, fz + 0.015), 8, Basis(Vector3(1, 0, 0), PI / 2.0))
	ospan(iron, xf, Vector3(0.09, 0.3, fz - 0.01), Vector3(hw - 0.06, top_h - 0.12, fz + 0.012), 0.006)      # the oven door
	ospan(iron, xf, Vector3(-hw + 0.06, 0.18, fz - 0.01), Vector3(hw - 0.06, 0.27, fz + 0.012), 0.006)      # the ash drawer
	for x in [-hw * 0.5, hw * 0.5]:
		orod(brass, xf, Vector3(x - 0.04, 0.225, fz + 0.03), Vector3(x + 0.04, 0.225, fz + 0.03), 0.005, 6)
	orod(brass, xf, Vector3(-hw - 0.02, top_h - 0.1, fz + 0.06), Vector3(hw + 0.02, top_h - 0.1, fz + 0.06), 0.009, 10)      # the rail
	for sx in [-1.0, 1.0]:
		orod(brass, xf, Vector3(sx * (hw + 0.02), top_h - 0.1, fz + 0.06), Vector3(sx * (hw + 0.02), top_h - 0.1, fz - 0.01), 0.008, 8)
	orod(iron, xf, Vector3(0.0, top_h, -d / 2.0 + 0.1), Vector3(0.0, flue_top, -d / 2.0 + 0.1), 0.06, 14)
	ring(iron, xf * Vector3(0.0, top_h + 0.25, -d / 2.0 + 0.1), 0.064, 0.006, xf.basis, 18)
	var l := OmniLight3D.new()      # the fire through the grille on the floor in front
	l.name = "stove_fire"
	root.add_child(l)
	l.position = xf * Vector3(0.0, 0.45, d / 2.0 + 0.2)
	l.light_color = Color(1.0, 0.5, 0.2)
	l.light_energy = 0.5
	l.omni_range = 2.2
	glows.append(l)

var _iron_dark: StandardMaterial3D
func iron_dark() -> StandardMaterial3D:
	if _iron_dark == null:
		_iron_dark = Kit.flat(Color("141210"), 0.6)
	return _iron_dark

## a plank bunk against two walls: a boarded box frame, a thin mattress, a wool blanket with its edge turned, the top at `top`.
## Local frame: the head at z = 0, the foot at len_, across x
func bunk(xf: Transform3D, w := 1.1, len_ := 1.4, top := 0.62, blanket := Color("b0604c"), m: Material = null) -> void:
	var mm: Material = m if m != null else pine_m
	var hw := w / 2.0
	var frame_top := top - 0.22
	for sx in [-1.0, 1.0]:
		ospan(mm, xf, Vector3(sx * hw - 0.025, 0.0, 0.0), Vector3(sx * hw + 0.025, frame_top, len_), 0.006)      # the side boards
	for z in [0.0, len_]:
		ospan(mm, xf, Vector3(-hw, 0.0, z - 0.025), Vector3(hw, frame_top + (0.3 if z == 0.0 else 0.0), z + 0.025), 0.006)
	for k in 6:      # slats
		var z := 0.1 + k * (len_ - 0.2) / 5.0
		ospan(mm, xf, Vector3(-hw + 0.02, frame_top - 0.06, z - 0.04), Vector3(hw - 0.02, frame_top - 0.03, z + 0.04), 0.004)
	osoft(ticking_m, xf, Vector3(0.0, frame_top - 0.03 + 0.09, len_ / 2.0), Vector3(w - 0.06, 0.18, len_ - 0.06), 0.05, 0.012)
	drape(cloth_of("poly_wool_herringbone", blanket, 0.4), xf, w - 0.02, len_ - 0.3, frame_top + 0.168, 0.15, 0.08, 4.0, 0.016, 0.3)      # on the mattress (its top at frame_top + 0.162)

## a square creel (a crab pot): a frame of tarred laths, netting on its sides and top, a funnel neck in one end; its flat
## top at h. c is its foot, yaw its turn
func creel(c: Vector3, s := 0.55, h := 0.45, yaw := 0.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), c)
	var lath := Kit.pbr("oak", Color("4a3a2c"), 0.3, 1.0, 0.0, 0.8)
	var cord := cloth_of("linen", Color("8a7a5a"), 0.05)
	var hs := s / 2.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			obox(lath, xf, Vector3(sx * (hs - 0.015), h / 2.0, sz * (hs - 0.015)), Vector3(0.03, h, 0.03), 0.003)      # the corner posts
	for y in [0.015, h - 0.015]:      # rails round the foot and the top
		for sz in [-1.0, 1.0]:
			obox(lath, xf, Vector3(0.0, y, sz * (hs - 0.015)), Vector3(s, 0.03, 0.03), 0.003)
		for sx in [-1.0, 1.0]:
			obox(lath, xf, Vector3(sx * (hs - 0.015), y, 0.0), Vector3(0.03, 0.03, s), 0.003)
	ospan(lath, xf, Vector3(-hs, 0.0, -hs), Vector3(hs, 0.02, hs), 0.003)      # the floor board, a stone on it for weight
	var n := 6
	for i in range(1, n):      # the netting: cords across each side and the top
		var t := float(i) / n
		var a := -hs + s * t
		var y := h * t
		for sz in [-1.0, 1.0]:
			orod(cord, xf, Vector3(a, 0.02, sz * hs), Vector3(a, h, sz * hs), 0.0025, 4)
			orod(cord, xf, Vector3(-hs, y, sz * hs), Vector3(hs, y, sz * hs), 0.0025, 4)
		orod(cord, xf, Vector3(hs, 0.02, a), Vector3(hs, h, a), 0.0025, 4)
		orod(cord, xf, Vector3(hs, y, -hs), Vector3(hs, y, hs), 0.0025, 4)
		orod(cord, xf, Vector3(a, h, -hs), Vector3(a, h, hs), 0.0025, 4)
		orod(cord, xf, Vector3(-hs, h, a), Vector3(hs, h, a), 0.0025, 4)
	var neck := xf * Vector3(-hs, h * 0.5, 0.0)      # the funnel neck on the open end
	ring(cord, neck + xf.basis * Vector3(0.18, 0.0, 0.0), 0.06, 0.004, xf.basis * Basis(Vector3(0, 0, 1), PI / 2.0), 16)
	for k in 8:
		var a2 := TAU * k / 8.0
		rod(cord, xf * Vector3(-hs, h * 0.5 + sin(a2) * 0.16, cos(a2) * 0.16), xf * Vector3(-hs + 0.18, h * 0.5 + sin(a2) * 0.06, cos(a2) * 0.06), 0.0025, 4)

## put a node of ours into the polish layer's motion (room_polish.gd _movers) as the thing named `like` moves: a bell on
## its yoke, a net in the draught. Its rest is where it stands now
func join_mover(n: Node3D, like: String) -> void:
	var p := room.get_node_or_null("Polish")
	if p == null or not ("_movers" in p):
		return
	for m in p._movers:
		if str(m.node.name).begins_with(like):
			var e: Dictionary = m.duplicate()
			e.node = n
			e.rest = n.transform
			p._movers.append(e)
			return

## a mesh of our own for something that moves (not batched with the room): the materials' pieces are built by `build`
## into a fresh batch and flushed into a node of its own under root, which is returned
func own_node(nm: String, build: Callable) -> Node3D:
	flush()
	var pivot := Node3D.new()
	pivot.name = nm
	root.add_child(pivot)
	build.call()
	flush_into(pivot)
	return pivot

## a fisherman's net hung from a pole along a wall at height `top` between u0 and u1, its mesh of cords sagging in swags,
## cork floats strung along it
func hung_net(wall: String, u0: float, u1: float, top: float, drop := 1.0, off := 0.08) -> void:
	var f := frame(wall)
	var cord := cloth_of("linen", Color("a89068"), 0.05)
	rod(oak_dark, f * Vector3(u0 - 0.1, top, off), f * Vector3(u1 + 0.1, top, off), 0.02, 8)
	for u in [u0 - 0.06, u1 + 0.06]:
		rod(iron, f * Vector3(u, top, 0.0), f * Vector3(u, top, off + 0.02), 0.006, 6)
	var cols := int((u1 - u0) / 0.09)
	var rows := int(drop / 0.09)
	var pt := func(i: int, j: int) -> Vector3:
		var t := float(i) / cols
		var sag := 0.25 * drop * sin(t * PI * 3.0) * sin(t * PI) * (float(j) / rows)      # it hangs in swags
		var v := top - drop * float(j) / rows * (1.0 - 0.2 * sin(t * PI * 3.0) ** 2) - sag * 0.2
		return f * Vector3(u0 + (u1 - u0) * t, v, off + 0.02 + 0.03 * sin(t * 9.0 + j))
	for j in rows + 1:
		for i in cols:
			if (i + j) % 2 == 0 and j < rows:      # diamonds: each knot to the next row's neighbours
				rod(cord, pt.call(i, j), pt.call(i + 1, j + 1), 0.003, 4)
				rod(cord, pt.call(i + 1, j), pt.call(i, j + 1), 0.003, 4)
	var floats := int((u1 - u0) / 0.4)
	for k in floats:
		var q: Vector3 = pt.call(int((k + 0.5) * cols / floats), 0) + Vector3(0, -0.06, 0)
		turned(cork_m, PackedVector2Array([Vector2(0.0, -0.04), Vector2(0.04, -0.035), Vector2(0.05, 0.0), Vector2(0.04, 0.035), Vector2(0.0, 0.04)]), q, 12, f.basis * Basis(Vector3(0, 0, 1), PI / 2.0))

## polish pieces a kill box took that should stay (a pillow on a sofa that was replaced, a mirror over a hearth): every
## mesh under the polish layer whose own name or its parent's begins with one of `names` is shown again
func keep_polish(names: Array) -> void:
	var p := room.get_node_or_null("Polish")
	if p == null:
		return
	var all := []
	walk_all(p, all)
	for m in all:
		for k in names:
			if str(m.name).begins_with(k) or str(m.get_parent().name).begins_with(k):
				show_again(m)

## a node and the meshes under it shown again after a kill box hid them
func show_again(n: Node) -> void:
	if n is Node3D:
		n.visible = true
		if n.has_meta("aim_hidden"):
			n.remove_meta("aim_hidden")
	for c in n.get_children():
		show_again(c)

## the room's own exported pieces that a made piece replaces, hidden (their collision stays, the same footprint)
func hide_nodes(names: Array) -> void:
	for k in names:
		if room.nodes.has(k):
			room.nodes[k].visible = false
			room.nodes[k].set_meta("aim_hidden", true)

## a quad a-b-c-d with a flat normal, wound so its front faces `want` (Godot's front faces wind clockwise seen from the
## front), uv from the two given axes of its points
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, want: Vector3, uvs: Array) -> void:
	var n := (b - a).cross(c - a)
	var tris := [[0, 1, 2], [0, 2, 3]]
	if n.dot(want) > 0.0:
		tris = [[0, 2, 1], [0, 3, 2]]
	var p := [a, b, c, d]
	for t in tris:
		for k in t:
			st.set_normal(want.normalized())
			st.set_uv(uvs[k])
			st.add_vertex(p[k])

## a toothed wheel in its own frame (axis z, centred on the origin, `thick` deep): `teeth` teeth between r_root and r_tip,
## each tooth shaped by `prof` ([fraction of the tooth's pitch, 0 at the root .. 1 at the tip], the default an even tooth
## with flanks; a saw tooth for an escape wheel); a ring from r_in out (r_in 0.0: none, a solid pinion with an arbor
## hole of 1 cm). `phase` turns the first tooth's start round from +x
func gear_mesh(r_root: float, r_tip: float, teeth: int, thick: float, r_in: float, prof: Array = [], phase := 0.0) -> ArrayMesh:
	var key := "gear|%.4f|%.4f|%d|%.4f|%.4f|%s|%.4f" % [r_root, r_tip, teeth, thick, r_in, str(prof), phase]
	if _blocks.has(key):
		return _blocks[key]
	if prof.is_empty():
		prof = [[0.0, 0.0], [0.22, 0.0], [0.36, 1.0], [0.64, 1.0], [0.78, 0.0]]
	var rin := maxf(r_in, 0.01)
	var out := []
	for t in teeth:
		for q in prof:
			var a: float = phase + TAU * (t + float(q[0])) / teeth
			out.append(Vector2(cos(a), sin(a)) * (r_root + (r_tip - r_root) * float(q[1])))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := thick / 2.0
	var n := out.size()
	var V := func(p: Vector2, z: float) -> Vector3:
		return Vector3(p.x, p.y, z)
	var run := 0.0
	for i in n:
		var o0: Vector2 = out[i]
		var o1: Vector2 = out[(i + 1) % n]
		var i0 := o0.normalized() * rin
		var i1 := o1.normalized() * rin
		for s in [1.0, -1.0]:
			_quad(st, V.call(i0, s * hz), V.call(o0, s * hz), V.call(o1, s * hz), V.call(i1, s * hz), Vector3(0, 0, s), [i0 * 4.0, o0 * 4.0, o1 * 4.0, i1 * 4.0])
		var e := o1 - o0
		var nrm := Vector3(e.y, -e.x, 0.0)
		if nrm.dot(V.call(o0 + o1, 0.0)) < 0.0:
			nrm = -nrm
		var l := e.length() * 4.0
		_quad(st, V.call(o0, hz), V.call(o0, -hz), V.call(o1, -hz), V.call(o1, hz), nrm, [Vector2(run, 0.0), Vector2(run, thick * 4.0), Vector2(run + l, thick * 4.0), Vector2(run + l, 0.0)])
		var ie := i1 - i0
		_quad(st, V.call(i0, hz), V.call(i0, -hz), V.call(i1, -hz), V.call(i1, hz), -V.call(i0 + i1, 0.0), [Vector2(run, 0.0), Vector2(run, thick * 4.0), Vector2(run + ie.length() * 4.0, thick * 4.0), Vector2(run + ie.length() * 4.0, 0.0)])
		run += l
	st.generate_tangents()
	var m := st.commit()
	_blocks[key] = m
	return m

## a spoked wheel at c facing +z in frame xf: its toothed rim, `spokes` spokes, a boss on the arbor; pitch radius R,
## `teeth` teeth (module 2R/teeth); phase as gear_mesh
func spoked_wheel(mat: Material, xf: Transform3D, c: Vector3, R: float, teeth: int, thick := 0.012, spokes := 4, phase := 0.0, prof: Array = []) -> void:
	var m := 2.0 * R / teeth
	var rim := maxf(0.022, R * 0.11)
	add(mat, gear_mesh(R - 1.25 * m, R + m, teeth, thick, R - 1.25 * m - rim, prof, phase), xf * Transform3D(Basis.IDENTITY, c))
	var boss := maxf(0.022, R * 0.14)
	for k in spokes:
		var a := phase + TAU * (k + 0.5) / spokes
		var d := Vector3(cos(a), sin(a), 0.0)
		var r0 := boss * 0.8
		var r1 := R - 1.25 * m - rim * 0.5
		obox(mat, xf * Transform3D(Basis(Vector3(0, 0, 1), a), c + d * (r0 + r1) / 2.0), Vector3.ZERO, Vector3(r1 - r0, maxf(0.012, R * 0.06), thick * 0.8), 0.002)
	oturn(mat, xf, PackedVector2Array([Vector2(0.0, -thick * 0.9), Vector2(boss, -thick * 0.9), Vector2(boss, thick * 0.9), Vector2(0.0, thick * 0.9)]), c, 16, Basis(Vector3(1, 0, 0), PI / 2.0))

## a pinion: a solid toothed wheel of `teeth` leaves, pitch radius r, `len_` long along the arbor (z) at c
func pinion(mat: Material, xf: Transform3D, c: Vector3, r: float, teeth: int, len_ := 0.03, phase := 0.0) -> void:
	var m := 2.0 * r / teeth
	add(mat, gear_mesh(r - 1.25 * m, r + m, teeth, len_, 0.0, [], phase), xf * Transform3D(Basis.IDENTITY, c))

## a rope or cord along a polyline of points
func cord(mat: Material, pts: Array, r: float, sides := 8) -> void:
	for i in pts.size() - 1:
		rod(mat, pts[i], pts[i + 1], r, sides)
