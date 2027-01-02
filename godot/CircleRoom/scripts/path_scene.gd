extends Node
## What the path tracer (scripts/path_light.gd) knows of a room: every mesh as an acceleration structure the graphics
## card's ray hardware can walk, where each piece stands, what it is made of and every lamp. Read a little each frame so
## a room never stops for it; kept up as things move, are picked up, hidden or changed. Also gives each material the few
## lines that let the traced light fall on it (path_paint.gd).
## People are skinned here on the graphics card (shaders/path/skin.glsl), so they throw shadows and show in mirrors.

const Paint := preload("res://scripts/path_paint.gd")
const Look := preload("res://scripts/light_look.gd")
const WindowLight := preload("res://scripts/window_light.gd")
const RainyDay := preload("res://scripts/rainy_day.gd")

const SHEETS := 320             # pictures the rays can look at, each SHEET wide on one stack (1.4 MB of the card's memory apiece)
const SHEET := 512              # as in shaders/path/trace.glsl
const MOST := 32768             # pieces at once
const LAMPS := 64
const BUDGET := 5000            # microseconds a frame while the room is being read
const LOOK := 260               # pieces looked at again each frame
const SMALL := 0.035            # metres: many-at-once bits smaller than this are left out (dust, petals in the air)
const MANY := 150               # more of one thing than this (leaves, pebbles, rain) and only those over MANY_SMALL are read
const MANY_SMALL := 0.16
const SPARE := 8.0              # putting the room together may take one part in this many of the processor's time
const UNMAPPED := 1 << 19       # the render layer that lamps without a shadow map keep for what the tracer does not light
const SKY := 5.0                # how much brighter the sky is than the picture of it on the glass: what lights a room by day
const WINDOWS := 14             # panes that light the room as lamps do, the biggest first
const PANES := ["wing_window.gdshader", "window.gdshader", "hall_outside.gdshader", "sky_panel.gdshader", "panorama.gdshader", "roof_sky.gdshader", "rooftop_sky.gdshader", "orchard_view.gdshader", "cave_view.gdshader"]

var rd: RenderingDevice
var room: Node
var ready_to_trace := false
var looked := false             # has a ray been sent since the room was last put together (path_light.gd)
var hurry := false              # nobody sees the room yet: read it in big bites (loading.gd)
var tlas: RID
var lamp_count := 0
var people := []                # somebody's meshes, posed here: see _person
var groups: Array[PackedInt32Array] = [PackedInt32Array([0]), PackedInt32Array([1])]
var lands := 0                  # which stage runs where a ray lands (path_light.gd sets this)
var lace := false               # are there leaves, lace or grilles in the room
var stamp := 0                  # goes up when a buffer or the picture list is a new one

var insts_buf: RID
var mats_buf: RID
var index_buf: RID
var norm_buf: RID
var uv_buf: RID
var lamp_buf: RID
var stack: RID                  # the room's pictures, one to a sheet (shaders/path/stack.glsl)

var _caps := {}                 # buffer name -> bytes it can hold
var _used := {"index": 0, "norm": 0, "uv": 0}
var _verts := 0
var _indices := 0
var _surfaces := {}             # [mesh, surface, cut-out] -> {blas, first_index, first_vertex, density}
var _mats := {}                 # Material (or null) -> its place
var _mat_bytes := PackedByteArray()
var _mats_dirty := false
var _pane_mats := []            # [place, how bright]
var _pics := {}                 # Texture2D -> its place, or -1
var _pieces: Array[Piece] = []
var _inst_bytes := PackedByteArray()
var _insts_dirty := Vector2i(1 << 30, 0)
var _queue := []                # nodes still to read
var _known := {}
var _dirty := true
var _at := 0
var _hot := {}                  # pieces that moved lately -> frames left to watch them closely
var _lights := []
var _took := {}                 # lamps the tracer lights -> the layers they had
var _owned: Array[RID] = []     # every buffer and structure made here, newest last
var _pane_wait := 0.0
var _began := 0
var _spent := 0                 # microseconds of reading, all told

class Piece:
	var node: GeometryInstance3D
	var i := 0                  # which surface
	var at := -1                # its place in insts; -1 for one only kept in the lamps' light
	var mm := -1                # which one of many, or -1
	var xf: Transform3D
	var seen := false
	var mat: Material
	var rt: RDAccelerationStructureInstance
	var cut := false
	var gone := false

func setup(r: Node) -> void:
	room = r
	name = "PathScene"
	rd = RenderingServer.get_rendering_device()
	process_priority = 1000      # after everything in the room has moved
	_began = Time.get_ticks_msec()
	for b in ["insts", "mats", "index", "norm", "uv", "lamps"]:
		_buffer(b, {"insts": MOST * 32, "mats": 2048 * 80, "index": 1 << 22, "norm": 1 << 22, "uv": 1 << 22, "lamps": LAMPS * 64}[b])
	_inst_bytes.resize(MOST * 32)
	tlas = rd.tlas_create(MOST, RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT)
	_owned.append(tlas)
	_widen(32)
	_material(null)
	_list(room)
	get_tree().node_added.connect(_added)

func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_added):
		get_tree().node_added.disconnect(_added)
	restore()
	_owned.reverse()      # the newest first: a structure goes before the buffers it was built from
	for r in _owned:
		if r.is_valid():
			rd.free_rid(r)
	_owned.clear()

## everything back on Godot's own light
func restore() -> void:
	Paint.restore()
	for l in _took:
		if is_instance_valid(l):
			Look.reach(l, _took[l])
	_took.clear()
	for p in _pieces:
		if p.at < 0 and is_instance_valid(p.node):
			Look.wear(p.node, p.node.layers)

# ---------------------------------------------------------------- what there is
func _list(n: Node) -> void:
	for g in n.find_children("*", "VisualInstance3D", true, false):
		_note(g)
	_note(n)

func _added(n: Node) -> void:
	if n is VisualInstance3D and room.is_ancestor_of(n):
		_note(n)

func _note(n: Node) -> void:
	if _known.has(n):
		return
	if n is Light3D:
		_known[n] = true
		_lights.append(n)
	elif n is MeshInstance3D or n is MultiMeshInstance3D:
		_known[n] = true
		_queue.append(n)

func _process(dt: float) -> void:
	var from := Time.get_ticks_usec()
	var end := from + maxi(120000 if hurry else BUDGET * (1 if ready_to_trace else 3), int(dt * 400000.0))      # (a card that is slow anyway reads in bigger bites)
	while not _queue.is_empty() and Time.get_ticks_usec() < end:
		var n = _queue.pop_back()
		if is_instance_valid(n) and n.is_inside_tree():
			var made := Paint.fresh
			_read(n)
			if Paint.fresh != made:      # a new shader is a long breath for the card: one a frame, or the picture stands still for ten seconds
				break
	_spent += Time.get_ticks_usec() - from
	Paint.settle()
	_watch()
	_pause -= dt
	var may := not ready_to_trace or _pause <= 0.0 and (looked or Engine.get_process_frames() - _built > 4)
	if may and ready_to_trace:
		_people()      # (never without putting the room together again in the same frame: the card will not trace half of it)
	_panes(dt)
	_lamps()
	_send()
	if _dirty and may and (ready_to_trace or _queue.is_empty()):
		from = Time.get_ticks_usec()
		_build()
		_pause = (Time.get_ticks_usec() - from) * 1e-6 * SPARE      # a room of twenty thousand pieces takes a while to hand over: then somebody's step reaches the rays a frame or two late
		if not ready_to_trace:
			print("path light: %d pieces, %d shapes, %d surfaces, %d pictures, %d lamps, %d people, read in %d ms of work over %d" % [_pieces.size(), _surfaces.size(), _mats.size(), _pics.size(), lamp_count, people.size(), _spent / 1000, Time.get_ticks_msec() - _began])
		ready_to_trace = true

# ---------------------------------------------------------------- reading one thing
func _read(n: GeometryInstance3D) -> void:
	var mesh: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n.multimesh != null else null)
	if mesh == null:
		_known.erase(n)
		return
	if n is MeshInstance3D and n.skin != null and n.get_node_or_null(n.skeleton) is Skeleton3D:
		_person(n)
		return
	for i in mesh.get_surface_count():
		if mesh is ArrayMesh and mesh.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var m := _paint_on(n, i)
		var lit := Paint.take(m)
		if not lit:
			_keep_lamps(n)
		if not Paint.solid(m):
			if n is MeshInstance3D and _clear_pane(m):
				_pane(n, m)
			continue
		var s := _surface(mesh, i, Paint.cut(m))
		if s.is_empty():
			continue
		var tint := Color.WHITE
		if s.tint != null and m is BaseMaterial3D and m.vertex_color_use_as_albedo:
			tint = s.tint
		if n is MeshInstance3D:
			_piece(n, i, m, s, n.global_transform, tint, -1)
		else:
			var mm: MultiMesh = n.multimesh
			var big: float = mesh.get_aabb().get_longest_axis_size()
			var count := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			if mm.transform_format != MultiMesh.TRANSFORM_3D:
				continue
			var least := MANY_SMALL if count > MANY else SMALL
			for k in count:
				var x := n.global_transform * mm.get_instance_transform(k)
				if big * x.basis.x.length() >= least and _stands_up(x):
					_piece(n, i, m, s, x, tint * mm.get_instance_color(k) if mm.use_colors and m is BaseMaterial3D and m.vertex_color_use_as_albedo else tint, k)

func _paint_on(n: GeometryInstance3D, i: int) -> Material:
	if n.material_override != null:
		return n.material_override
	return n.get_active_material(i) if n is MeshInstance3D else n.multimesh.mesh.surface_get_material(i)

## what the tracer does not light itself (glass, water, smoke) goes on being lit by every lamp as before
func _keep_lamps(n: GeometryInstance3D) -> void:
	Look.wear(n, n.layers | UNMAPPED)
	var p := Piece.new()
	p.node = n
	_pieces.append(p)

func _piece(n: GeometryInstance3D, i: int, m: Material, s: Dictionary, x: Transform3D, tint: Color, k: int) -> void:
	if _free.is_empty() and _top >= MOST:
		return
	var at: int = _free.pop_back() if not _free.is_empty() else _top
	_top = maxi(_top, at + 1)
	var rt := RDAccelerationStructureInstance.new()
	rt.blas = s.blas
	rt.transform = x
	rt.id = at
	rt.mask = _mask(n, s.cut)
	rt.flags = RenderingDevice.ACCELERATION_STRUCTURE_INSTANCE_TRIANGLE_FACING_CULL_DISABLE_BIT
	rt.hit_sbt_range = lands
	var p := Piece.new()
	p.node = n
	p.i = i
	p.at = at
	p.mm = k
	p.xf = n.global_transform
	p.seen = _shown(n)
	p.mat = m
	p.rt = rt
	p.cut = s.cut
	_pieces.append(p)
	_write(at, s, _material(m), tint)
	if k < 0 and m is ShaderMaterial and m.shader != null and PANES.has(m.shader.resource_path.get_file()):
		_pane(n, m)
	elif k < 0 and m is BaseMaterial3D and m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and not s.cut and (x * n.mesh.get_aabb()).size.length() > 6.0:
		_mat_bytes.encode_float(_mats[m] * 80 + 28, 1.0 + SKY)      # the view beyond a window: daylight comes from it
		_mats_dirty = true
	_dirty = true
	_listed = false

## 1: what you see and what light bounces off. 2: what throws a shadow
## what of it a ray may meet: 1 it stops light, 2 it throws a shadow; the same two times four for leaves and lace, which are looked at closer
func _mask(n: GeometryInstance3D, cut: bool) -> int:
	var k := (1 if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else 0) | (2 if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0)
	return k * 4 if cut else k

var _free := []
var _top := 0
func _write(at: int, s: Dictionary, mat: int, tint: Color) -> void:
	var o := at * 32
	_inst_bytes.encode_u32(o, s.first_index)
	_inst_bytes.encode_u32(o + 4, s.first_vertex)
	_inst_bytes.encode_u32(o + 8, mat)
	_inst_bytes.encode_float(o + 12, s.density)
	var c := tint.srgb_to_linear()
	_inst_bytes.encode_float(o + 16, c.r)
	_inst_bytes.encode_float(o + 20, c.g)
	_inst_bytes.encode_float(o + 24, c.b)
	_inst_bytes.encode_float(o + 28, 1.0)
	_insts_dirty = Vector2i(mini(_insts_dirty.x, o), maxi(_insts_dirty.y, o + 32))

func _shown(n: Node3D) -> bool:
	return n.is_visible_in_tree() and _stands_up(n.global_transform) and not n.has_meta("joined_up") and (not n is GeometryInstance3D or n.transparency < 0.6)

## the ray hardware cannot take a piece squashed flat (things are put away at no size at all), or one that is nowhere
static func _stands_up(x: Transform3D) -> bool:
	return x.is_finite() and absf(x.basis.determinant()) > 1e-12

## one surface of a mesh, as the ray hardware wants it
func _surface(mesh: Mesh, i: int, cut: bool) -> Dictionary:
	var key := [mesh, i, cut]
	if _surfaces.has(key):
		return _surfaces[key]
	_surfaces[key] = {}
	var a := mesh.surface_get_arrays(i)
	if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null or a[Mesh.ARRAY_NORMAL] == null:
		return {}
	var s := _shape(a, cut, false)
	_surfaces[key] = s
	return s

func _shape(a: Array, cut: bool, moves: bool) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix = a[Mesh.ARRAY_INDEX]
	if ix == null or ix.is_empty():
		ix = PackedInt32Array(range(v.size() - v.size() % 3))
	if v.size() < 3 or ix.size() < 3 or n.size() != v.size():
		return {}
	var uv = a[Mesh.ARRAY_TEX_UV]
	if uv == null or uv.size() != v.size():
		uv = PackedVector2Array()
		uv.resize(v.size())
	var vb := v.to_byte_array()
	var ib: PackedByteArray = ix.to_byte_array()
	var vbuf := rd.vertex_buffer_create(vb.size(), vb, RenderingDevice.BUFFER_CREATION_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT | RenderingDevice.BUFFER_CREATION_DEVICE_ADDRESS_BIT | (RenderingDevice.BUFFER_CREATION_AS_STORAGE_BIT if moves else 0))
	var ibuf := rd.index_buffer_create(ix.size(), RenderingDevice.INDEX_BUFFER_FORMAT_UINT32, ib, false, RenderingDevice.BUFFER_CREATION_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT | RenderingDevice.BUFFER_CREATION_DEVICE_ADDRESS_BIT)
	var g := RDAccelerationStructureGeometry.new()
	g.vertex_buffer = vbuf
	g.vertex_count = v.size()
	g.vertex_stride = 12
	g.vertex_format = RenderingDevice.DATA_FORMAT_R32G32B32_SFLOAT
	g.index_buffer = ibuf
	g.index_count = ix.size()
	g.flags = RenderingDevice.ACCELERATION_STRUCTURE_GEOMETRY_OPAQUE_BIT
	lace = lace or cut
	var blas := rd.blas_create([g], RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_BUILD_BIT if moves else RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT)
	_owned.append_array([vbuf, ibuf, blas])
	if not moves:      # (somebody is built once they are posed: _pose)
		rd.blas_build(blas)
	var s := {"blas": blas, "vbuf": vbuf, "first_index": _indices, "first_vertex": _verts, "density": _density(v, uv, ix), "cut": cut, "tint": null, "verts": v.size()}
	_put("index", ib)
	_put("norm", n.to_byte_array())
	_put("uv", uv.to_byte_array())
	_indices += ix.size()
	_verts += v.size()
	var col = a[Mesh.ARRAY_COLOR]
	if col != null and col.size() == v.size():
		var c := Color(0, 0, 0)
		var step := maxi(1, v.size() / 64)
		var k := 0.0
		for j in range(0, col.size(), step):
			c += col[j]
			k += 1.0
		s.tint = Color(c.r / k, c.g / k, c.b / k)
	return s

## how many times a picture laid on this surface repeats in a metre: from a handful of its triangles
func _density(v: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array) -> float:
	var world := 0.0
	var pic := 0.0
	var tris := ix.size() / 3
	for t in range(0, tris, maxi(1, tris / 12)):
		var a := ix[t * 3]
		var b := ix[t * 3 + 1]
		var c := ix[t * 3 + 2]
		world += (v[b] - v[a]).cross(v[c] - v[a]).length()
		pic += absf((uv[b] - uv[a]).cross(uv[c] - uv[a]))
	return sqrt(pic / world) if world > 1e-9 else 1.0

# ---------------------------------------------------------------- what it is made of
func _material(m: Material) -> int:
	if _mats.has(m):
		return _mats[m]
	var at := _mats.size()
	_mats[m] = at
	_mat_bytes.resize((at + 1) * 80)
	_describe(at, m)
	return at

func _describe(at: int, m: Material) -> void:
	var d := Paint.describe(m)
	if PANES.has(d.get("view", "")):
		_pane_mats.append([at, d.get("bright", 1.0), m])
		d.glow = _sky_now() * d.get("bright", 1.0)
	_floats(at * 80, [d.albedo.r, d.albedo.g, d.albedo.b, d.cut, d.glow.r, d.glow.g, d.glow.b, 1.0 + SKY if PANES.has(d.get("view", "")) else 0.0,
		d.scale.x, d.scale.y, d.scale.z, 1.0 if d.around else 0.0, d.offset.x, d.offset.y, d.offset.z, 0.0])
	_mat_bytes.encode_s32(at * 80 + 64, _picture(d.pic))
	_mat_bytes.encode_s32(at * 80 + 68, _picture(d.glow_pic))
	_mats_dirty = true

func _floats(o: int, list: Array) -> void:
	for i in list.size():
		_mat_bytes.encode_float(o + i * 4, list[i])

func _picture(t: Texture2D) -> int:
	if t == null:
		return -1
	if _pics.has(t):
		return _pics[t]
	_pics[t] = -1
	var r := RenderingServer.texture_get_rd_texture(t.get_rid(), true)
	if r.is_valid() and _sheets < SHEETS:
		_lay(r, _sheets)
		_pics[t] = _sheets
		_sheets += 1
	return _pics[t]

var _sheets := 0
var _room_for := 0
var _stack_shader: RID
var _stack_pipe: RID
var _soft: RID
var _sizes: Array[RID] = []      # the stack at each of its sizes, to write to

## one picture onto its sheet, at every size from SHEET down to one dot
func _lay(r: RID, sheet: int) -> void:
	if not _stack_shader.is_valid():
		_stack_shader = rd.shader_create_from_spirv((load("res://shaders/path/stack.glsl") as RDShaderFile).get_spirv())
		_stack_pipe = rd.compute_pipeline_create(_stack_shader)
		var st := RDSamplerState.new()
		st.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
		st.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
		st.mip_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
		st.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
		st.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
		_soft = rd.sampler_create(st)
		_owned.push_front(_stack_shader)
		_owned.append_array([_stack_pipe, _soft])
	if sheet >= _room_for:
		_widen(mini(_room_for * 2, SHEETS))
	var from := rd.uniform_set_create([_uniform(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_soft, r])], _stack_shader, 0)
	if not from.is_valid():
		return
	var c := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(c, _stack_pipe)
	rd.compute_list_bind_uniform_set(c, from, 0)
	for i in _sizes.size():
		var w := SHEET >> i
		rd.compute_list_bind_uniform_set(c, UniformSetCacheRD.get_cache(_stack_shader, 1, [_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, [_sizes[i]])]), 1)
		rd.compute_list_set_push_constant(c, PackedInt32Array([sheet, w, 0, 0]).to_byte_array(), 16)
		rd.compute_list_dispatch(c, ceili(w / 8.0), ceili(w / 8.0), 1)
	rd.compute_list_end()
	rd.free_rid(from)

func _uniform(kind: int, ids: Array) -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = kind
	for i in ids:
		u.add_id(i)
	return u

func _widen(n: int) -> void:
	var f := RDTextureFormat.new()
	f.texture_type = RenderingDevice.TEXTURE_TYPE_2D_ARRAY
	f.width = SHEET
	f.height = SHEET
	f.array_layers = n
	f.mipmaps = 10
	f.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var was := stack
	stack = rd.texture_create(f, RDTextureView.new())
	for k in _sheets:
		for i in 10:
			rd.texture_copy(was, stack, Vector3.ZERO, Vector3.ZERO, Vector3(SHEET >> i, SHEET >> i, 1), i, i, k, k)
	for v in _sizes:
		_owned.erase(v)
		rd.free_rid(v)
	_sizes.clear()
	if was.is_valid():
		_owned.erase(was)
		rd.free_rid(was)
	_owned.push_front(stack)
	for i in 10:
		_sizes.append(rd.texture_create_shared_from_slice(RDTextureView.new(), stack, 0, i, 1, 3 as RenderingDevice.TextureSliceType))      # (3: every sheet at once, a kind the engine has but gives no name to)
	_owned.append_array(_sizes)
	_room_for = n
	stamp += 1

## the sky beyond the glass, as light: the same hour and weather as the windows show
func _sky_now() -> Color:
	var w: Dictionary = WindowLight.asks(float(CastleTime.at(room).get("hour", 12.0)), RainyDay.raining())
	return (w.colour as Color).srgb_to_linear() * (float(w.energy) * 0.55 + 0.02)

func _panes(dt: float) -> void:
	_pane_wait -= dt
	if _pane_wait > 0.0 or _pane_mats.is_empty():
		return
	_pane_wait = 2.0
	var c := _sky_now()
	for p in _pane_mats:
		_floats(p[0] * 80 + 16, [c.r * p[1], c.g * p[1], c.b * p[1]])
	_mats_dirty = true

# ---------------------------------------------------------------- windows
## a flat pane is a lamp too: [its node, its half sides, its area, its middle, what it is made of]
var _windows := []
## rain or glass painted on a pane, standing upright, with the view outside behind it
func _clear_pane(m: Material) -> bool:
	return m is BaseMaterial3D and m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and m.blend_mode == BaseMaterial3D.BLEND_MODE_MIX and m.albedo_texture != null and m.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED

func _pane(n: MeshInstance3D, m: Material) -> void:
	var b := n.mesh.get_aabb()
	var x := n.global_transform
	var sides := [x.basis.x * b.size.x * 0.5, x.basis.y * b.size.y * 0.5, x.basis.z * b.size.z * 0.5]
	sides.sort_custom(func(s, t): return s.length_squared() > t.length_squared())
	var area: float = sides[0].length() * sides[1].length() * 4.0
	if area > 40.0 or area < 0.05 or sides[2].length() > 0.25 * sides[1].length():
		return      # a whole sky, or something round: rays find those by themselves
	if m is BaseMaterial3D and (sides[1].length() < 0.4 or absf(sides[0].cross(sides[1]).normalized().y) > 0.3):
		return      # (a mark on a floor, a label)
	_windows.append([n, sides[0], sides[1], area, x * b.get_center(), m])
	_windows.sort_custom(func(s, t): return s[3] > t[3])
	for i in _windows.size():
		if _mats.has(_windows[i][5]):
			_mat_bytes.encode_float(_mats[_windows[i][5]] * 80 + 28, 1.0 if i < WINDOWS else 1.0 + SKY)
	_mats_dirty = true

func _window_lamps(b: PackedFloat32Array) -> int:
	var n := 0
	var c := _sky_now() * SKY
	for w in _windows.slice(0, WINDOWS):
		if not is_instance_valid(w[0]) or not w[0].is_visible_in_tree():
			continue
		var k := 1.0
		for m in _pane_mats:
			if m[2] == w[5]:
				k = m[1]
		if _own_light(w[4]):
			continue
		b.append_array([w[4].x, w[4].y, w[4].z, w[3], c.r * k, c.g * k, c.b * k, 3.0, w[1].x, w[1].y, w[1].z, 0.0, w[2].x, w[2].y, w[2].z, 0.06])
		n += 1
	return n

## window_light.gd has hung a lamp the size of the glass in this window already
func _own_light(at: Vector3) -> bool:
	for l in _lights:
		if is_instance_valid(l) and l.is_class("AreaLight3D") and l.global_position.distance_to(at) < 0.6:
			return true
	return false

# ---------------------------------------------------------------- lamps
func _lamps() -> void:
	var b := PackedFloat32Array()
	var n := _window_lamps(b)
	var cam := room.get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else Vector3.ZERO
	for l in _lights:
		if n >= LAMPS:
			break
		if not is_instance_valid(l) or not l.is_inside_tree():
			continue
		var mapped: bool = l.shadow_enabled
		if l.light_cull_mask == 0:
			continue      # put out for good (the painted suns window_light.gd took the place of)
		if l is DirectionalLight3D and not mapped:
			continue      # a fill with no shadow: it has no place in a real room, and Godot goes on adding it
		if mapped == _took.has(l):      # one with no shadow map is the tracer's: Godot keeps it only for glass, smoke and water
			if mapped:
				Look.reach(l, _took[l])
				_took.erase(l)
			else:
				_took[l] = l.light_cull_mask
				Look.reach(l, UNMAPPED)
		if not l.is_visible_in_tree() or l.light_energy <= 0.001 or l.is_in_group("fake_bounce"):
			continue
		var c: Color = l.light_color.srgb_to_linear() * l.light_energy
		var at: Vector3 = l.global_position
		var dir: Vector3 = -l.global_basis.z.normalized()
		if l is DirectionalLight3D:
			b.append_array([at.x, at.y, at.z, 1e6, c.r, c.g, c.b, 2.0, dir.x, dir.y, dir.z, 0.0, 0.0, 0.0, 0.0, -0.01])
		elif l.is_class("AreaLight3D"):      # (not named: the web build's engine may lack it)
			var size: Vector2 = l.area_size
			var half: Vector3 = l.global_basis.x.normalized() * size.x * 0.5
			var tall: Vector3 = l.global_basis.y.normalized() * size.y * 0.5
			var k := PI / (size.x * size.y if l.area_normalize_energy else 1.0)
			b.append_array([at.x, at.y, at.z, size.x * size.y, c.r * k, c.g * k, c.b * k, 3.0, half.x, half.y, half.z, 0.0, tall.x, tall.y, tall.z, -0.06 if mapped else 0.06])
		else:
			var far: float = l.omni_range if l is OmniLight3D else l.spot_range
			if at.distance_to(eye) > far + 40.0:
				continue
			b.append_array([at.x, at.y, at.z, far, c.r, c.g, c.b, 0.0 if l is OmniLight3D else 1.0, dir.x, dir.y, dir.z, -1.0 if l is OmniLight3D else cos(deg_to_rad(l.spot_angle)),
				l.omni_attenuation if l is OmniLight3D else l.spot_attenuation, 1.0 if l is OmniLight3D else l.spot_angle_attenuation, maxf(l.light_size, 0.035), -0.08 if mapped else 0.3])
		n += 1
	lamp_count = n
	if n > 0:
		rd.buffer_update(lamp_buf, 0, b.size() * 4, b.to_byte_array())

# ---------------------------------------------------------------- keeping up
func _watch() -> void:
	for p in _hot.keys():
		_hot[p] -= 1
		if _hot[p] <= 0 or not _check(p):
			_hot.erase(p)
	for k in mini(LOOK, _pieces.size()):
		_at = (_at + 1) % _pieces.size()
		if not _check(_pieces[_at]):
			_at -= 1
			if _pieces.is_empty():
				break

func _check(p: Piece) -> bool:
	var n := p.node
	if p.gone:
		return false
	if not is_instance_valid(n) or not n.is_inside_tree():
		_drop(p)
		return false
	if p.at < 0:
		return true
	var s := _shown(n)
	if s != p.seen:
		p.seen = s
		_dirty = true
		_listed = false
	if not s:
		return true
	if p.rt.mask != _mask(n, p.cut):
		p.rt.mask = _mask(n, p.cut)
		_dirty = true
	if n.global_transform != p.xf:
		if p.mm >= 0:
			p.rt.transform = n.global_transform * n.multimesh.get_instance_transform(p.mm)
		else:
			p.rt.transform = n.global_transform
			_hot[p] = 30
		p.xf = n.global_transform
		_dirty = true
	if p.mm <= 0:
		var m := _paint_on(n, p.i)
		if m != p.mat or Paint.slipped(m):
			Paint.take(m)
			p.mat = m
			_inst_bytes.encode_u32(p.at * 32 + 8, _material(m))
			_insts_dirty = Vector2i(mini(_insts_dirty.x, p.at * 32), maxi(_insts_dirty.y, p.at * 32 + 32))
	return true

func _drop(p: Piece) -> void:
	p.gone = true
	_pieces.erase(p)
	_known.erase(p.node)
	if p.at >= 0:
		_free.append(p.at)
		_dirty = true
		_listed = false

# Godot makes the card wait for one building of a structure before it starts on the next only where something has read
# that structure in between. Nothing reads one that is built again before the room is put together with it, or a room put
# together twice without a ray sent into it: the second building runs over the first and the driver is lost (seen on an
# RTX 3060 in every room with people in it, while they were posed anew each frame of the reading). So: nobody is posed
# again until they stand in the room, and the room is not put together again until a ray has looked at it, or a few frames
# have gone by, which the card cannot be behind.
var _built := 0
var _pause := 0.0
var _standing: Array[RDAccelerationStructureInstance] = []      # what is in the room now, and whether that list is right
var _listed := false
func _build() -> void:
	if not _listed:
		_standing.clear()
		for p in _pieces:
			if p.at >= 0 and p.seen:
				_standing.append(p.rt)
		_listed = true
	rd.tlas_build(tlas, _standing)
	_dirty = false
	looked = false
	_built = Engine.get_process_frames()
	for who in people:
		who.stands = who.stands or who.pieces.all(func(p): return p.seen)

# ---------------------------------------------------------------- the graphics card's copies
func _buffer(n: String, bytes: int) -> void:
	_caps[n] = bytes
	var r := rd.storage_buffer_create(bytes)
	_owned.push_front(r)
	set({"insts": "insts_buf", "mats": "mats_buf", "index": "index_buf", "norm": "norm_buf", "uv": "uv_buf", "lamps": "lamp_buf"}[n], r)
	stamp += 1

func _put(n: String, bytes: PackedByteArray) -> void:
	var need: int = _used[n] + bytes.size()
	if need > _caps[n]:
		var old: RID = get(n + "_buf")
		_buffer(n, maxi(need, _caps[n] * 2))
		rd.buffer_copy(old, get(n + "_buf"), 0, 0, _used[n])
		_owned.erase(old)
		rd.free_rid(old)
	rd.buffer_update(get(n + "_buf"), _used[n], bytes.size(), bytes)
	_used[n] = need

func _send() -> void:
	if _insts_dirty.y > _insts_dirty.x:
		rd.buffer_update(insts_buf, _insts_dirty.x, _insts_dirty.y - _insts_dirty.x, _inst_bytes.slice(_insts_dirty.x, _insts_dirty.y))
		_insts_dirty = Vector2i(1 << 30, 0)
	if _mats_dirty:
		if _mat_bytes.size() > _caps.mats:
			var old := mats_buf
			_buffer("mats", _mat_bytes.size() * 2)
			_owned.erase(old)
			rd.free_rid(old)
		rd.buffer_update(mats_buf, 0, _mat_bytes.size(), _mat_bytes)
		_mats_dirty = false

# ---------------------------------------------------------------- people
## somebody, one mesh of theirs: {node, bones: Skeleton3D, which: [bone], rest: [Transform3D], pose: RID, parts: [{s: _shape, sets: RID}], rts}
const POSES := 3                # meshes posed anew each frame, in turn
var _skin_shader: RID
var _skin_pipe: RID
var _next := 0

func _person(n: MeshInstance3D) -> void:
	var sk := n.get_node(n.skeleton) as Skeleton3D
	if not _skin_shader.is_valid():
		var f: RDShaderFile = load("res://shaders/path/skin.glsl")
		_skin_shader = rd.shader_create_from_spirv(f.get_spirv())
		_skin_pipe = rd.compute_pipeline_create(_skin_shader)
		_owned.push_front(_skin_shader)
		_owned.append(_skin_pipe)
	var who := {"node": n, "bones": sk, "which": PackedInt32Array(), "rest": [], "parts": [], "pieces": [], "stands": false}
	for i in n.skin.get_bind_count():
		var b := n.skin.get_bind_bone(i)
		if b < 0:
			b = sk.find_bone(n.skin.get_bind_name(i))
		who.which.append(maxi(b, 0))
		who.rest.append(n.skin.get_bind_pose(i))
	who.pose = rd.storage_buffer_create(maxi(1, who.which.size()) * 48)
	_owned.append(who.pose)
	for i in n.mesh.get_surface_count():
		var m := _paint_on(n, i)
		if not Paint.take(m):
			_keep_lamps(n)
		if not Paint.solid(m) or _top >= MOST:
			continue
		var a := n.mesh.surface_get_arrays(i)
		if a[Mesh.ARRAY_BONES] == null or a[Mesh.ARRAY_WEIGHTS] == null or a[Mesh.ARRAY_NORMAL] == null:
			continue
		var s := _shape(a, Paint.cut(m), true)
		if s.is_empty():
			continue
		var still: PackedByteArray = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array()
		still.append_array((a[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array())
		var bb: PackedByteArray = a[Mesh.ARRAY_BONES].to_byte_array()
		var wb: PackedByteArray = PackedFloat32Array(a[Mesh.ARRAY_WEIGHTS]).to_byte_array()
		s.rest = rd.storage_buffer_create(still.size(), still)
		s.bones = rd.storage_buffer_create(bb.size(), bb)
		s.weights = rd.storage_buffer_create(wb.size(), wb)
		s.each = a[Mesh.ARRAY_BONES].size() / int(s.verts)
		_owned.append_array([s.rest, s.bones, s.weights])
		_piece(n, i, m, s, n.global_transform, Color.WHITE, -1)
		who.parts.append(s)
		who.pieces.append(_pieces.back())
	if not who.parts.is_empty():
		people.append(who)
		_pose(who)

func _people() -> void:
	for k in mini(POSES, people.size()):
		_next = (_next + 1) % people.size()
		var who: Dictionary = people[_next]
		if not is_instance_valid(who.node) or not is_instance_valid(who.bones) or not who.pieces.all(_check):
			people.remove_at(_next)
			if people.is_empty():
				break
			continue
		if who.stands and who.pieces[0].seen:
			_pose(who)

func _pose(who: Dictionary) -> void:
	var f := PackedFloat32Array()
	var sk: Skeleton3D = who.bones
	for i in who.which.size():
		var x: Transform3D = sk.get_bone_global_pose(who.which[i]) * who.rest[i]
		f.append_array([x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y, x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z])
	rd.buffer_update(who.pose, 0, f.size() * 4, f.to_byte_array())
	var c := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(c, _skin_pipe)
	for s in who.parts:
		var us := []
		var list := [s.rest, s.bones, s.weights, who.pose, s.vbuf, norm_buf]
		for i in list.size():
			var u := RDUniform.new()
			u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
			u.binding = i
			u.add_id(list[i])
			us.append(u)
		rd.compute_list_bind_uniform_set(c, UniformSetCacheRD.get_cache(_skin_shader, 0, us), 0)
		rd.compute_list_set_push_constant(c, PackedInt32Array([s.verts, s.each, s.first_vertex, int(s.verts) * 3]).to_byte_array(), 16)
		rd.compute_list_dispatch(c, ceili(int(s.verts) / 64.0), 1, 1)
	rd.compute_list_end()
	for s in who.parts:
		rd.blas_build(s.blas)
	_dirty = true
