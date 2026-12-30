class_name FollowCamera
extends Camera3D
## Smoothly follows a target from a fixed angle, staying inside the room.

@export var target: Node3D
@export var offset: Vector3 = Vector3(0.0, 8.5, 9.5)
## Raises the view to leave room above the machines for overhead tubes.
@export var look_height: float = 1.4
@export var follow_speed: float = 6.0
## Area on the floor (x, z) the camera may center on, so it never shows
## mostly empty space or hides the target behind a side wall.
@export var focus_area: Rect2 = Rect2(-3.0, -1.0, 6.0, 1.5)

## Moves the picture up without turning the camera, in meters.
var lift: float = 0.0


func _ready() -> void:
	var focus: Vector3 = _clamp_to_area(target.global_position)
	look_at_from_position(focus + offset, focus + Vector3.UP * look_height)


func _process(delta: float) -> void:
	# The target moves in physics steps, so follow its interpolated position.
	var focus: Vector3 = _clamp_to_area(
			target.get_global_transform_interpolated().origin)
	var weight: float = 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(focus + offset, weight)
	v_offset = lerpf(v_offset, -lift, weight)


func _clamp_to_area(point: Vector3) -> Vector3:
	return Vector3(
			clampf(point.x, focus_area.position.x, focus_area.end.x),
			point.y,
			clampf(point.z, focus_area.position.y, focus_area.end.y))
