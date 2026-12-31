extends SceneTree
## Paints the ground textures and the leaf atlas from textures.comp, and sets how much the
## ground stands out. Needs a graphics card.
##
##   godot --path . --script res://modules/art/build/build_textures.gd

const GROUND := "res://modules/art/ground/"
const LEAVES := "res://modules/art/foliage/leaves.png"
const GROUND_SIZE := 2048
const LEAVES_SIZE := 2048
const BRUSH_SIZE := 1024
## The order is the number each texture has in the terrain. See terrain.comp.
const NAMES: Array[String] = [
	"grass", "needles", "dirt", "rock", "sand", "red_rock", "mud", "snow", "asphalt", "gravel",
	"dry_grass", "rubble",
]
## For each of them: metres between the lowest and the highest part of its height picture,
## and which height, from 0 to 1, lies level with the solid ground. The rest is above or
## below it, and nothing can stand on that, so keep it small.
const DEPTHS: Array[Vector2] = [
	Vector2(0.10, 0.45), Vector2(0.12, 0.30), Vector2(0.16, 0.36), Vector2(0.55, 0.52),
	Vector2(0.16, 0.50), Vector2(0.60, 0.52), Vector2(0.16, 0.36), Vector2(0.30, 0.40),
	Vector2(0.26, 0.82), Vector2(0.09, 0.60), Vector2(0.10, 0.45), Vector2(0.17, 0.75),
]
## Rows painted at a time, because Windows stops a graphics card that is busy too long.
const ROWS := 128

var _device: RenderingDevice
var _shader: RID
var _pipeline: RID


func _initialize() -> void:
	_device = RenderingServer.create_local_rendering_device()
	var source := RDShaderSource.new()
	source.source_compute = FileAccess.get_file_as_string("res://modules/art/build/textures.comp")
	var spirv := _device.shader_compile_spirv_from_source(source)
	if not spirv.compile_error_compute.is_empty():
		printerr(spirv.compile_error_compute)
		quit(1)
		return
	_shader = _device.shader_create_from_spirv(spirv)
	_pipeline = _device.compute_pipeline_create(_shader)
	var terrain: Terrain3DAssets = load(GROUND + "ground.tres")
	for i in NAMES.size():
		var texture := terrain.get_texture_asset(i)
		# Terrain3D raises the ground by 0.08 m for every metre the texture is wide.
		texture.displacement_scale = DEPTHS[i].x * texture.uv_scale / 0.08
		texture.displacement_offset = 0.5 - DEPTHS[i].y
		var images := _paint(GROUND_SIZE, i, false, DEPTHS[i].x * texture.uv_scale * GROUND_SIZE)
		images[0].save_png(GROUND + NAMES[i] + "_albedo.png")
		images[1].save_png(GROUND + NAMES[i] + "_normal.png")
	ResourceSaver.save(terrain)
	_paint(BRUSH_SIZE, NAMES.size(), false)[0].save_png("res://modules/art/brush.png")
	var leaves := _paint(LEAVES_SIZE, 0, true)[0]
	leaves.fix_alpha_edges()
	leaves.save_png(LEAVES)
	_device.free_rid(_pipeline)
	_device.free_rid(_shader)
	_device.free()
	quit()


func _paint(size: int, id: int, foliage: bool, steep := 26.0) -> Array[Image]:
	var buffers: Array[RID] = []
	var uniforms: Array[RDUniform] = []
	for i in 2:
		buffers.append(_device.storage_buffer_create(size * size * 4))
		var uniform := RDUniform.new()
		uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		uniform.binding = i
		uniform.add_id(buffers[i])
		uniforms.append(uniform)
	var uniform_set := _device.uniform_set_create(uniforms, _shader, 0)
	for row in range(0, size, ROWS):
		var push := PackedInt32Array([size, id, int(foliage), row, 0]).to_byte_array()
		push.encode_float(16, steep)
		var list := _device.compute_list_begin()
		_device.compute_list_bind_compute_pipeline(list, _pipeline)
		_device.compute_list_bind_uniform_set(list, uniform_set, 0)
		_device.compute_list_set_push_constant(list, push, push.size())
		_device.compute_list_dispatch(list, size / 8, ROWS / 8, 1)
		_device.compute_list_end()
		_device.submit()
		_device.sync()
	var images: Array[Image] = []
	for buffer in buffers:
		images.append(Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, _device.buffer_get_data(buffer)))
	_device.free_rid(uniform_set)
	for buffer in buffers:
		_device.free_rid(buffer)
	return images
