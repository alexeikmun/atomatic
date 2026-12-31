class_name MachinePreview
extends Panel
## A live picture of a real machine in the ship, taken by a second camera from
## the side its indicators point to. It only renders while it is visible.

## Anything closer than this to the machine's middle is in the picture. What
## stands between it and the camera is not.
const _MACHINE_RADIUS: float = 1.3

@export var camera_offset: Vector3 = Vector3(0.9, 2.3, 5.4)
## The point the camera looks at, from the machine's base.
@export var look_offset: Vector3 = Vector3(0.0, 1.1, 0.0)
@export var view_angle: float = 31.0

@onready var _viewport: SubViewport = %Viewport
@onready var _camera: Camera3D = %Camera
@onready var _picture: TextureRect = %Picture


func _ready() -> void:
	_picture.texture = _viewport.get_texture()
	visibility_changed.connect(_update_rendering)
	resized.connect(_update_resolution)
	get_window().size_changed.connect(_update_resolution)
	_update_rendering()
	_update_resolution()


func show_machine(view: MachineView) -> void:
	var base: Vector3 = view.global_position
	_camera.fov = view_angle
	var direction: float = view.indicator_direction()
	_camera.look_at_from_position(base + camera_offset.rotated(Vector3.UP, direction),
			base + look_offset.rotated(Vector3.UP, direction))
	_camera.near = maxf(0.05, camera_offset.length() - _MACHINE_RADIUS)


func _update_rendering() -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS \
			if is_visible_in_tree() else SubViewport.UPDATE_DISABLED


## Matches the screen's real pixels, so the picture is sharp at 4K.
func _update_resolution() -> void:
	var ui_scale: Vector2 = get_window().get_final_transform().get_scale()
	_viewport.size = Vector2i((size * ui_scale).ceil()).maxi(2)
