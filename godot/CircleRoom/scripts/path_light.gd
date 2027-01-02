extends CompositorEffect
## Path tracing in the ordinary engine: for every pixel a ray is followed from what you see, off whatever it meets, to
## the lamps, the windows and back, on the graphics card's ray hardware. It gives the room its bounced light, the soft
## shadow of every lamp that has no shadow map, and true reflections in anything smooth. Godot goes on drawing the
## picture and the sharp shadow-mapped light; what the rays find is laid on through the materials (path_paint.gd).
## The room itself is read by path_scene.gd. Made and turned on by render_look.gd, where the card can do it.
## Each frame: trace (shaders/path/trace.glsl), lay over the last frames (settle), smooth along surfaces (smooth),
## bring up to full size (fit).

const SHADERS := {"trace": "res://shaders/path/trace.glsl", "settle": "res://shaders/path/settle.glsl", "smooth": "res://shaders/path/smooth.glsl", "fit": "res://shaders/path/fit.glsl", "measure": "res://shaders/path/measure.glsl"}
const Scene := preload("res://scripts/path_scene.gd")

var rd: RenderingDevice
var scene: Scene
var half := 2                   # one traced pixel for how many across
var bounces := 2
var memory := 48                # frames a still pixel remembers
var passes := 5
var fill := Color(0, 0, 0)      # the room's own fill light
var sky := [Color(0, 0, 0), Color(0, 0, 0), Color(0, 0, 0)]      # up, side, down
var tail := 1.0
var least := 0.22               # of the room's own fill light, let in wherever there is space for it: no corner is ever pitch black
var brightest := 12.0
var frames := 0                 # traced so far in this room
var out: Array[Texture2DRD] = []

var _sh := {}
var _pipe := {}
var _sbt: RID
var _ranges := []
var _size := Vector2i.ZERO
var _tex := {}
var _ubo: RID
var _seen_ubo: RID
var _near: RID
var _smooth: RID
var _white: RID
var _found: RID
var _asking := false
var brightness := -1.0         # how bright the traced light is over the picture, a few frames ago
var _was_cam := Transform3D()
var _was_lens := Vector4(1, 1, 0, 0)
var _set0: RID
var _set0_stamp := -1
var _turn := 0

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_PRE_OPAQUE
	needs_normal_roughness = true
	access_resolved_depth = true
	rd = RenderingServer.get_rendering_device()
	for k in SHADERS:
		var f: RDShaderFile = load(SHADERS[k])
		if f == null or f.base_error != "":
			push_error("path light: %s: %s" % [k, f.base_error if f != null else "not imported"])
			return
		var sp := f.get_spirv()
		for stage in [sp.compile_error_compute, sp.compile_error_raygen, sp.compile_error_miss, sp.compile_error_closest_hit, sp.compile_error_any_hit]:
			if stage != "":
				push_error("path light: %s: %s" % [k, stage])
				return
		_sh[k] = rd.shader_create_from_spirv(sp)
	for k in ["settle", "smooth", "fit", "measure"]:
		_pipe[k] = rd.compute_pipeline_create(_sh[k])
	var s := RDPipelineShader.new()
	s.shader = _sh.trace
	var solid := RDHitGroup.new()
	solid.closest_hit_shader = s
	var cut := RDHitGroup.new()
	cut.closest_hit_shader = s
	cut.any_hit_shader = s
	_pipe.trace = rd.raytracing_pipeline_create([s], [s], [solid, cut], 1)
	_sbt = rd.hit_sbt_create(_pipe.trace, 8)
	for i in 2:
		_ranges.append(rd.hit_sbt_range_alloc(_sbt, 1))
		rd.hit_sbt_range_update(_sbt, _ranges[i], 0, PackedInt32Array([i]))
	_ubo = rd.uniform_buffer_create(240)
	_seen_ubo = rd.uniform_buffer_create(208)
	_found = rd.storage_buffer_create(16)
	var st := RDSamplerState.new()
	_near = rd.sampler_create(st)
	st = RDSamplerState.new()
	st.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	st.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	st.mip_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	st.repeat_u = RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
	st.repeat_v = RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT
	_smooth = rd.sampler_create(st)
	_white = _texture(Vector2i(1, 1), RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM)
	rd.texture_clear(_white, Color.WHITE, 0, 1, 0, 1)
	for g in 3:
		out.append(Texture2DRD.new())

func works() -> bool:
	return _sbt.is_valid()

func ranges() -> Array:
	return _ranges

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and rd != null:
		for t in out:
			t.texture_rd_rid = RID()
		for k in _tex:
			rd.free_rid(_tex[k])
		for r in [_sbt, _pipe.get("trace", RID()), _pipe.get("settle", RID()), _pipe.get("smooth", RID()), _pipe.get("fit", RID()), _pipe.get("measure", RID()), _sh.get("trace", RID()), _sh.get("settle", RID()), _sh.get("smooth", RID()), _sh.get("fit", RID()), _sh.get("measure", RID()), _found, _ubo, _seen_ubo, _near, _smooth, _white]:
			if r.is_valid():
				rd.free_rid(r)

func _texture(s: Vector2i, format: int) -> RID:
	var f := RDTextureFormat.new()
	f.width = s.x
	f.height = s.y
	f.format = format
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	return rd.texture_create(f, RDTextureView.new())

## textures for a window this big; called before the frame is drawn (render_look.gd), since the materials hold on to them
func fit_to(size: Vector2i) -> void:
	if size == _size or size.x < 8 or size.y < 8:
		return
	_size = size
	for t in out:
		t.texture_rd_rid = RID()
	for k in _tex:
		rd.free_rid(_tex[k])
	_tex.clear()
	var s := _traced()
	for k in ["ra", "rb", "rs", "ta", "tb", "ts", "ua", "ub", "us", "ha0", "hb0", "hs0", "hm0", "ha1", "hb1", "hs1", "hm1"]:
		_tex[k] = _texture(s, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
	for k in ["g0", "g1"]:
		_tex[k] = _texture(s, RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT)
	for i in 3:
		var k := "f%d" % i
		_tex[k] = _texture(size, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
		rd.texture_clear(_tex[k], Color(0, 0, 0, 0), 0, 1, 0, 1)
		out[i].texture_rd_rid = _tex[k]
	frames = 0

func _traced() -> Vector2i:
	return Vector2i(ceili(_size.x / float(half)), ceili(_size.y / float(half)))

func _u(kind: int, at: int, ids: Array) -> RDUniform:
	var u := RDUniform.new()
	u.uniform_type = kind
	u.binding = at
	for i in ids:
		u.add_id(i)
	return u

func _tex_u(at: int, t: RID) -> RDUniform:
	return _u(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, at, [_near, t])

func _img_u(at: int, t: RID) -> RDUniform:
	return _u(RenderingDevice.UNIFORM_TYPE_IMAGE, at, [t])

func _mat4(x: Transform3D) -> Array:
	return [x.basis.x.x, x.basis.x.y, x.basis.x.z, 0.0, x.basis.y.x, x.basis.y.y, x.basis.y.z, 0.0, x.basis.z.x, x.basis.z.y, x.basis.z.z, 0.0, x.origin.x, x.origin.y, x.origin.z, 1.0]

func _room_set() -> RID:
	if _set0_stamp == scene.stamp and rd.uniform_set_is_valid(_set0):
		return _set0
	if rd.uniform_set_is_valid(_set0):
		rd.free_rid(_set0)
	var pics := []
	for i in Scene.TEX:
		pics.append(_smooth)
		pics.append(scene.pictures[i] if i < scene.pictures.size() and rd.texture_is_valid(scene.pictures[i]) else _white)
	var b := RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	_set0 = rd.uniform_set_create([_u(RenderingDevice.UNIFORM_TYPE_ACCELERATION_STRUCTURE, 0, [scene.tlas]), _u(b, 1, [scene.insts_buf]), _u(b, 2, [scene.mats_buf]), _u(b, 3, [scene.index_buf]),
		_u(b, 4, [scene.norm_buf]), _u(b, 5, [scene.uv_buf]), _u(b, 6, [scene.lamp_buf]), _u(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 7, pics), _u(RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER, 8, [_ubo])], _sh.trace, 0)
	_set0_stamp = scene.stamp
	return _set0

func _render_callback(_kind: int, data: RenderData) -> void:
	if scene == null or not is_instance_valid(scene) or not scene.ready_to_trace or _tex.is_empty():
		return
	var bufs := data.get_render_scene_buffers() as RenderSceneBuffersRD
	var sd := data.get_render_scene_data()
	if bufs == null or sd == null or bufs.get_internal_size() != _size:
		return      # a mirror's or a picture's own small view
	var depth := bufs.get_depth_texture()
	if not bufs.has_texture("forward_clustered", "normal_roughness"):
		return
	var normals := bufs.get_texture("forward_clustered", "normal_roughness")
	var cam := sd.get_cam_transform()
	var p := sd.get_cam_projection()
	var lens := Vector4(p.x.x, p.y.y, p.z.x, p.z.y)
	var s := _traced()
	var far := frames == 0 or cam.origin.distance_to(_was_cam.origin) > 1.5      # put somewhere else: nothing to remember
	var f := PackedFloat32Array(_mat4(cam) + [lens.x, lens.y, lens.z, lens.w, p.z.z, p.w.z, 0.0, 2.0 * half / (absf(p.y.y) * _size.y),
		sky[0].r, sky[0].g, sky[0].b, tail, sky[1].r, sky[1].g, sky[1].b, least, sky[2].r, sky[2].g, sky[2].b, 0.0, fill.r, fill.g, fill.b, brightest]).to_byte_array()
	f.append_array(PackedInt32Array([s.x, s.y, _size.x, _size.y, _turn, scene.lamp_count, bounces, 1]).to_byte_array())
	f.resize(240)
	rd.buffer_update(_ubo, 0, f.size(), f)
	var g := PackedFloat32Array(_mat4(cam) + _mat4(_was_cam.affine_inverse()) + [lens.x, lens.y, lens.z, lens.w, _was_lens.x, _was_lens.y, _was_lens.z, _was_lens.w, p.z.z, p.w.z, 0.0, 0.0]).to_byte_array()
	g.append_array(PackedInt32Array([s.x, s.y, _size.x, _size.y, memory, 1 if far else 0, 0, 0]).to_byte_array())
	rd.buffer_update(_seen_ubo, 0, g.size(), g)
	_was_cam = cam
	_was_lens = lens
	var me := _turn % 2
	var it := 1 - me
	var gn := "g%d" % me
	_turn += 1
	frames += 1

	var room := _room_set()
	if not room.is_valid():
		return
	rd.draw_command_begin_label("Path light", Color(1, 0.8, 0.4))
	var view := UniformSetCacheRD.get_cache(_sh.trace, 1, [_tex_u(0, depth), _tex_u(1, normals), _img_u(2, _tex.ra), _img_u(3, _tex.rb), _img_u(4, _tex.rs), _img_u(5, _tex[gn])])
	var l := rd.raytracing_list_begin()
	rd.raytracing_list_bind_raytracing_pipeline(l, _pipe.trace)
	rd.raytracing_list_bind_uniform_set(l, room, 0)
	rd.raytracing_list_bind_uniform_set(l, view, 1)
	rd.raytracing_list_trace_rays(l, 0, _sbt, s.x, s.y, 1)
	rd.raytracing_list_end()

	var c := rd.compute_list_begin()
	_run(c, "settle", [_tex_u(0, _tex.ra), _tex_u(1, _tex.rb), _tex_u(2, _tex.rs), _tex_u(3, _tex[gn]), _tex_u(4, _tex["ha%d" % it]), _tex_u(5, _tex["hb%d" % it]), _u(RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, 6, [_smooth, _tex["hs%d" % it]]),
		_tex_u(7, _tex["g%d" % it]), _tex_u(8, _tex["hm%d" % it]), _img_u(9, _tex.ta), _img_u(10, _tex.tb), _img_u(11, _tex.ts), _img_u(12, _tex["hm%d" % me])], s, [])
	var from := ["ta", "tb", "ts"]
	for i in passes:
		var to := ["ha%d" % me, "hb%d" % me, "hs%d" % me] if i == 0 else (["ua", "ub", "us"] if i % 2 == 1 else ["ta", "tb", "ts"])
		_run(c, "smooth", [_tex_u(0, _tex[from[0]]), _tex_u(1, _tex[from[1]]), _tex_u(2, _tex[from[2]]), _tex_u(3, _tex[gn]), _tex_u(4, _tex["hm%d" % me]), _img_u(5, _tex[to[0]]), _img_u(6, _tex[to[1]]), _img_u(7, _tex[to[2]])], s, [1 << i, i, 0, 0])
		from = to
	_run(c, "fit", [_tex_u(0, _tex[from[0]]), _tex_u(1, _tex[from[1]]), _tex_u(2, _tex[from[2]]), _tex_u(3, _tex[gn]), _tex_u(4, depth), _tex_u(5, normals), _img_u(6, _tex.f0), _img_u(7, _tex.f1), _img_u(8, _tex.f2)], _size, [])
	rd.compute_list_end()
	if not _asking and _turn % 4 == 0:
		_asking = true
		c = rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(c, _pipe.measure)
		rd.compute_list_bind_uniform_set(c, UniformSetCacheRD.get_cache(_sh.measure, 0, [_tex_u(0, _tex[from[0]]), _u(RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, 1, [_found])]), 0)
		rd.compute_list_dispatch(c, 1, 1, 1)
		rd.compute_list_end()
		rd.buffer_get_data_async(_found, _told)
	rd.draw_command_end_label()
	if OS.get_environment("PATHDBG") != "" and frames == 6:
		for k in ["ra", "rb", "rs", "ta", "hs0", "f0", "f2", "g0"]:
			var im := Image.create_from_data(_size.x if k[0] == "f" else s.x, _size.y if k[0] == "f" else s.y, false, Image.FORMAT_RGBAF if k[0] == "g" else Image.FORMAT_RGBAH, rd.texture_get_data(_tex[k], 0))
			var lo := Color(1e9, 1e9, 1e9, 1e9)
			var hi := Color(-1e9, -1e9, -1e9, -1e9)
			var av := Color(0, 0, 0, 0)
			for y in range(0, im.get_height(), 5):
				for x in range(0, im.get_width(), 5):
					var q := im.get_pixel(x, y)
					av += q
					for h in 4:
						lo[h] = minf(lo[h], q[h])
						hi[h] = maxf(hi[h], q[h])
			print("DBG ", k, " lo ", lo, " hi ", hi, " mean ", av / (im.get_height() / 5.0) / (im.get_width() / 5.0))

func _told(d: PackedByteArray) -> void:
	_asking = false
	brightness = d.decode_float(0)

func _run(c: int, what: String, set0: Array, s: Vector2i, push: Array) -> void:
	rd.compute_list_bind_compute_pipeline(c, _pipe[what])
	rd.compute_list_bind_uniform_set(c, UniformSetCacheRD.get_cache(_sh[what], 0, set0), 0)
	rd.compute_list_bind_uniform_set(c, UniformSetCacheRD.get_cache(_sh[what], 1, [_u(RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER, 0, [_seen_ubo])]), 1)
	if not push.is_empty():
		rd.compute_list_set_push_constant(c, PackedInt32Array(push).to_byte_array(), push.size() * 4)
	rd.compute_list_dispatch(c, ceili(s.x / 8.0), ceili(s.y / 8.0), 1)
	if what != "fit":      # (the last one: a barrier after it would hand the smoothing's numbers to a shader that takes none)
		rd.compute_list_add_barrier(c)
