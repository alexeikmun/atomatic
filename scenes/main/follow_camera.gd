class_name FollowCamera
extends Camera3D
## Smoothly follows a target from a fixed angle, staying inside the room.

@export var target: Node3D
@export var offset: Vector3 = Vector3(0.0, 8.5, 8.0)
@export var look_height: float = 0.8
@export var follow_speed: float = 6.0
## Area on the floor (x, z) the camera may center on, so it never shows
## mostly empty space or hides the target behind a side wall.
@export var focus_area: Rect2 = Rect2(-3.0, -1.5, 6.0, 3.0)


func _ready() -> void:
	var focus: Vector3 = _clamp_to_area(target.global_position)
	look_at_from_position(focus + offset, focus + Vector3.UP * look_height)


func _process(delta: float) -> void:
	# The target moves in physics steps, so follow its interpolated position.
	var focus: Vector3 = _clamp_to_area(
			target.get_global_transform_interpolated().origin)
	global_position = global_position.lerp(
			focus + offset, 1.0 - exp(-follow_speed * delta))


func _clamp_to_area(point: Vector3) -> Vector3:
	return Vector3(
			clampf(point.x, focus_area.position.x, focus_area.end.x),
			point.y,
			clampf(point.z, focus_area.position.y, focus_area.end.y))
