extends Node3D
## Step 0 trial of the Terrain3D add-on: rolling hills with a camera flying over.
## Step 1 replaces this with the real map.

const SIZE := 1024
const HILL_HEIGHT := 90.0

var _terrain: Terrain3D
var _distance := 0.0

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	_terrain = Terrain3D.new()
	# The textures below only exist in memory, so they must not be freed.
	_terrain.free_editor_textures = false
	add_child(_terrain)
	_terrain.set_camera(_camera)
	_terrain.material.world_background = Terrain3DMaterial.NONE
	_terrain.material.auto_shader_enabled = true
	_terrain.material.set_shader_param("auto_slope", 4.0)
	_terrain.assets.set_texture_asset(0, _ground("Rock", Color("3a3731")))
	_terrain.assets.set_texture_asset(1, _ground("Grass", Color("2f4218")))

	var noise := FastNoiseLite.new()
	noise.frequency = 0.0025
	noise.seed = 5
	var heights := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RF)
	for y in SIZE:
		for x in SIZE:
			heights.set_pixel(x, y, Color(noise.get_noise_2d(x, y), 0.0, 0.0))
	var corner := -SIZE / 2.0
	_terrain.data.import_images([heights, null, null], Vector3(corner, 0.0, corner), 0.0, HILL_HEIGHT)


func _process(delta: float) -> void:
	_distance = fmod(_distance + 20.0 * delta, 600.0)
	var place := Vector3(0.0, 0.0, 300.0 - _distance)
	place.y = _terrain.data.get_height(place) + 25.0
	_camera.position = _camera.position.lerp(place, minf(delta * 2.0, 1.0)) if _camera.position.y > 0.0 else place


## A plain painted ground texture: colour with height, and a flat rough surface.
func _ground(title: String, colour: Color) -> Terrain3DTextureAsset:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var speckle := noise.get_seamless_image(256, 256)
	var albedo := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var light := speckle.get_pixel(x, y).r
			var painted := colour.darkened(0.25 * (1.0 - light))
			painted.a = light
			albedo.set_pixel(x, y, painted)
	albedo.generate_mipmaps()
	var normal := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	normal.fill(Color(0.5, 0.5, 1.0, 0.9))
	normal.generate_mipmaps()

	var asset := Terrain3DTextureAsset.new()
	asset.name = title
	asset.albedo_texture = ImageTexture.create_from_image(albedo)
	asset.normal_texture = ImageTexture.create_from_image(normal)
	return asset
