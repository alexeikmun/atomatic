class_name FollowCamera
extends Camera3D
## Smoothly follows a target. The player can zoom with the wheel, and turn
## around the target with the keyboard or by dragging with the right button.

@export var target: Node3D
## Where the camera starts, from the target.
@export var offset: Vector3 = Vector3(0.0, 8.5, 9.5)
## Raises the view to leave room above the machines for overhead tubes.
@export var look_height: float = 1.4
@export var follow_speed: float = 6.0
## Area on the floor (x, z) the camera may center on, so it never shows
## mostly empty space.
@export var focus_area: Rect2 = Rect2(-3.0, -1.0, 6.0, 1.5)
## The same, when zoomed in all the way.
@export var close_focus_area: Rect2 = Rect2(-6.5, -4.0, 13.0, 8.0)
@export_group("Controls")
## Distance from the target, in meters.
@export var min_distance: float = 5.0
@export var max_distance: float = 15.0
## Each wheel step multiplies or divides the distance by this.
@export var zoom_step: float = 1.12
@export var min_tilt_degrees: float = 20.0
@export var max_tilt_degrees: float = 75.0
@export var keyboard_degrees_per_second: float = 130.0
## Degrees for each UI unit, so it feels the same at any resolution.
@export var drag_degrees: float = 0.3
## How fast the view catches up with the controls.
@export var control_speed: float = 14.0

## False while a panel is open.
var controls_enabled: bool = true:
	set(value):
		controls_enabled = value
		if not controls_enabled:
			is_dragging = false
## True while the player turns the view with the mouse.
var is_dragging: bool = false
## Moves the picture up without turning the camera. In meters, as seen from
## the starting distance.
var lift: float = 0.0

var _focus: Vector3
var _start_distance: float
# What the controls ask for, and what is shown now. Angles in radians.
var _wanted_turn: float = 0.0
var _wanted_tilt: float
var _wanted_distance: float
var _turn: float = 0.0
var _tilt: float
var _distance: float


func _ready() -> void:
	var arm: Vector3 = offset - Vector3.UP * look_height
	_start_distance = arm.length()
	_wanted_distance = _start_distance
	_wanted_turn = atan2(arm.x, arm.z)
	_wanted_tilt = asin(arm.y / _start_distance)
	_distance = _wanted_distance
	_turn = _wanted_turn
	_tilt = _wanted_tilt
	_focus = _clamp_to_area(target.global_position)
	_place()


func _process(delta: float) -> void:
	if controls_enabled:
		_wanted_turn += Input.get_axis(&"camera_rotate_left", &"camera_rotate_right") \
				* deg_to_rad(keyboard_degrees_per_second) * delta
	var control_weight: float = 1.0 - exp(-control_speed * delta)
	_turn = lerpf(_turn, _wanted_turn, control_weight)
	_tilt = lerpf(_tilt, _wanted_tilt, control_weight)
	_distance = lerpf(_distance, _wanted_distance, control_weight)

	# The target moves in physics steps, so follow its interpolated position.
	var weight: float = 1.0 - exp(-follow_speed * delta)
	_focus = _focus.lerp(
			_clamp_to_area(target.get_global_transform_interpolated().origin), weight)
	v_offset = lerpf(v_offset, -lift * _distance / _start_distance, weight)
	_place()


## A drag that started on the world continues over the UI.
func _input(event: InputEvent) -> void:
	if not is_dragging:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_wanted_turn -= deg_to_rad(motion.relative.x * drag_degrees)
		_wanted_tilt = clampf(_wanted_tilt + deg_to_rad(motion.relative.y * drag_degrees),
				deg_to_rad(min_tilt_degrees), deg_to_rad(max_tilt_degrees))
	elif event.is_action_released(&"camera_drag"):
		is_dragging = false


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event.is_action_pressed(&"camera_drag"):
		is_dragging = true
	elif event.is_action_pressed(&"camera_zoom_in"):
		_zoom(1.0 / zoom_step)
	elif event.is_action_pressed(&"camera_zoom_out"):
		_zoom(zoom_step)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		is_dragging = false


func _zoom(factor: float) -> void:
	_wanted_distance = clampf(_wanted_distance * factor, min_distance, max_distance)


func _place() -> void:
	var pivot: Vector3 = _focus + Vector3.UP * look_height
	var arm: Vector3 = Vector3(0.0, sin(_tilt), cos(_tilt)) * _distance
	look_at_from_position(pivot + arm.rotated(Vector3.UP, _turn), pivot)


func _clamp_to_area(point: Vector3) -> Vector3:
	var closeness: float = clampf(
			inverse_lerp(_start_distance, min_distance, _distance), 0.0, 1.0)
	var start: Vector2 = focus_area.position.lerp(close_focus_area.position, closeness)
	var end: Vector2 = focus_area.end.lerp(close_focus_area.end, closeness)
	return Vector3(clampf(point.x, start.x, end.x), point.y, clampf(point.z, start.y, end.y))
