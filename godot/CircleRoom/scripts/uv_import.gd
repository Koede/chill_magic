@tool
extends EditorScenePostImport
## Runs when Godot imports a room's model (import_script/path in model/wings/*.glb.import), so the .glb itself is never
## touched and grows by nothing, and a model made again keeps its UVs. Two things:
##   1. a piece with no UVs (everything make_simple_rooms.py and make_maze_rooms.py build) gets them, one unit to the metre
##   2. in the rooms exported from the web game, a repeating picture that was stretched, or spread so wide that it blurs,
##      is laid again by the metre. Only the pictures listed here: one that is drawn to fit its piece (a window's view, a
##      map, a carpet with a border) is left as it is.
## How a room's surfaces measure: scenes/uv_audit.tscn. The laying itself: uv_lay.gd.

const Lay := preload("res://scripts/uv_lay.gd")
const STRETCHED := 1.6      # longer one way than the other by this much shows
const BLURRED := 100.0      # texels to the metre

## picture (the start of its file name): [metres it spans, for grained wood, which way its lines are drawn]
const PICTURES := {
	"a55c3b314c61febb": [1.0, ""], "4aa58dcbfffa5d46": [0.6, ""],      # brass
	"502cf2858abd41e7": [1.2, "u"], "20f1d9a7b8fb6fc4": [1.2, "u"],        # oak and pale wood
	"18a4038f88f275c9": [1.2, "u"], "a3ed6b3d2c8198a8": [1.2, "u"], "07de6052f9c6": [1.2, "u"],
	"8fa5766f0c60a336": [2.0, ""], "b349a899014e77a8": [2.0, ""],      # the towers' stone, the garden's
	"72ad9feec622967b": [1.6, ""], "faf860ba1e3b5a65": [1.4, ""],      # the kitchen's rubble walls
	"paint_timber": [1.2, "v"], "paint_boards": [1.6, "v"], "paint_plaster": [1.6, ""], "paint_weave": [0.5, ""],      # the halls
	"6656a028391c54b0": [2.4, ""], "f5d20d1a80ed65c5": [2.5, ""],      # plaster
	"b02f6321a356807e": [0.6, ""],                                        # tweed
	"c973f5f56cc5": [1.0, ""], "f6e6d7064f6260a5": [0.6, ""],          # iron
	"f5a66e4e52e18dd6": [5.0, ""], "b88f430f35a5": [3.0, ""],          # grass
	"25c8869741918add": [1.6, ""], "021e83cd99d93ddf": [1.2, ""],      # gravel, leaves
}

var laid := 0
var again := 0

func _post_import(scene: Node) -> Object:
	var done := {}
	_walk(scene, Transform3D.IDENTITY, done)
	print("uv import %s: %d pieces given UVs, %d laid again" % [get_source_file().get_file(), laid, again])
	return scene

func _walk(n: Node, x: Transform3D, done: Dictionary) -> void:
	if n is Node3D:
		x = x * n.transform
	if n is MeshInstance3D and n.mesh is ArrayMesh and n.skin == null:
		var size := x.basis.get_scale().snappedf(0.01)      # (one mesh may stand in the room at several sizes)
		var key := [n.mesh, size]
		if not done.has(key):
			done[key] = _mesh(n.mesh, x)
		n.mesh = done[key]
	for c in n.get_children():
		_walk(c, x, done)

func _mesh(mesh: ArrayMesh, x: Transform3D) -> ArrayMesh:
	var surfaces := []
	var changed := false
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var m := mesh.surface_get_material(s)
		if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES or mesh.get_blend_shape_count() > 0:
			return mesh
		if a[Mesh.ARRAY_TEX_UV] == null or a[Mesh.ARRAY_TEX_UV].is_empty():
			a = Lay.metres(a, x)
			laid += 1
			changed = true
		else:
			var how := _again(a, x, m as BaseMaterial3D)
			if not how.is_empty():
				a = _spanning(Lay.metres(a, x, how[1]), m as BaseMaterial3D, how[0])
				again += 1
				changed = true
		surfaces.append([a, m, mesh.surface_get_name(s), mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES])
	if not changed:
		return mesh
	var build := ImporterMesh.new()
	var many := false
	for e in surfaces:
		build.add_surface(Mesh.PRIMITIVE_TRIANGLES, e[0], [], {}, e[1], e[2], e[3])
		many = many or e[0][Mesh.ARRAY_INDEX].size() > 600
	if many:
		build.generate_lods(25.0, 60.0, [])
	var out := build.get_mesh()
	out.resource_name = mesh.resource_name
	out.shadow_mesh = mesh.shadow_mesh      # shadows need only the shape, which is the same
	return out

func _again(a: Array, x: Transform3D, m: BaseMaterial3D) -> Array:
	if m == null or m.albedo_texture == null or m.uv1_triplanar:
		return []
	var file := m.albedo_texture.resource_path.get_file()
	for k in PICTURES:
		if file.begins_with(k):
			var size := Vector2(m.albedo_texture.get_width() * m.uv1_scale.x, m.albedo_texture.get_height() * m.uv1_scale.y)
			var r := Lay.measure(a, x, size)
			if r.get("collapsed", 0.0) > 0.2 or r.get("stretch", 1.0) > STRETCHED or r.get("density", 999.0) < BLURRED:
				return PICTURES[k]
	return []

# The material is left alone (the rooms' scripts find, share and change them), so the UVs take up its own scale.
func _spanning(a: Array, m: BaseMaterial3D, span: float) -> Array:
	var tall: float = float(m.albedo_texture.get_height()) / m.albedo_texture.get_width()
	var by := Vector2(1.0 / (span * m.uv1_scale.x), 1.0 / (span * tall * m.uv1_scale.y))
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in uv.size():
		uv[i] *= by
	a[Mesh.ARRAY_TEX_UV] = uv
	return a
