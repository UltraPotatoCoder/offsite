extends Node3D
## Step 0 trial of the motion blur add-on: posts rushing past the camera.
## Press Space to switch the blur off and on.

const SPEED := 28.0
const SPACING := 6.0
const POSTS := 14

var _blur := GuertinSphynxMotionBlur.new()

@onready var _posts: Node3D = $Posts
@onready var _label: Label = $Label


func _ready() -> void:
	$WorldEnvironment.compositor = Compositor.new()
	$WorldEnvironment.compositor.compositor_effects = [_blur] as Array[CompositorEffect]
	for index in POSTS:
		for side in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			post.mesh = BoxMesh.new()
			post.mesh.size = Vector3(0.4, 3.0, 0.4)
			post.position = Vector3(side * 3.0, 1.5, -index * SPACING)
			post.material_override = StandardMaterial3D.new()
			post.material_override.albedo_color = Color("b5392b") if index % 2 == 0 else Color("e8e2d0")
			_posts.add_child(post)
	_show_state()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_blur.enabled = not _blur.enabled
		_show_state()


func _process(delta: float) -> void:
	for post: MeshInstance3D in _posts.get_children():
		post.position.z += SPEED * delta
		if post.position.z > SPACING:
			post.position.z -= POSTS * SPACING


func _show_state() -> void:
	_label.text = "Motion blur: %s (Space to switch)" % ("on" if _blur.enabled else "off")
