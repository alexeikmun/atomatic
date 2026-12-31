class_name Player
extends CharacterBody3D
## The alien. Walks to clicked places, or directly with the keyboard.

## Radians within which the alien counts as facing something.
const _FACING_TOLERANCE: float = 0.15
## Slower than this part of the normal speed, steps make no sound.
const _QUIET_BELOW: float = 0.2

@export var move_speed: float = 5.0
@export var acceleration: float = 40.0
@export var turn_speed: float = 14.0
@export_group("Waddle")
@export var waddle_steps_per_meter: float = 0.55
@export var waddle_angle_degrees: float = 5.0
@export var waddle_height: float = 0.06

## While false, the alien stands still.
var controls_enabled: bool = true:
	set(value):
		controls_enabled = value
		if not controls_enabled:
			stop()

var _is_walking: bool = false
## What to use after arriving.
var _pending: Interactable = null
var _wanted_yaw: float = 0.0
var _waddle_phase: float = 0.0

@onready var _agent: NavigationAgent3D = %NavigationAgent
@onready var _step: AudioStreamPlayer = %Step
@onready var _visual: Node3D = %Visual


func _ready() -> void:
	NavigationServer3D.map_changed.connect(_on_map_changed)


func _physics_process(delta: float) -> void:
	var input: Vector2 = Vector2.ZERO
	if controls_enabled:
		input = Input.get_vector(
				&"move_left", &"move_right", &"move_forward", &"move_back")
		# "Forward" is away from the camera, wherever it is.
		input = input.rotated(-get_viewport().get_camera_3d().global_rotation.y)
	if not input.is_zero_approx():
		stop()
	var planar: Vector2 = Vector2(velocity.x, velocity.z)
	if _is_walking:
		planar = _path_velocity(planar.length(), delta)
	else:
		planar = planar.move_toward(input * move_speed, acceleration * delta)
	velocity = Vector3(planar.x, velocity.y, planar.y)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()

	if _is_walking or not input.is_zero_approx():
		if not planar.is_zero_approx():
			_wanted_yaw = atan2(planar.x, planar.y)
	_visual.rotation.y = rotate_toward(_visual.rotation.y, _wanted_yaw, turn_speed * delta)
	_animate_waddle(delta)
	_use_pending_when_ready()


## Walks to a point, or as close as possible. Returns where the walk will end.
func walk_to(point: Vector3) -> Vector3:
	stop()
	_is_walking = true
	_agent.target_position = point
	return _agent.get_final_position()


## Uses something right away if it is in reach, or walks to it first.
func use(target: Interactable) -> void:
	stop()
	if target.is_in_reach(global_position):
		_face(target)
		target.interact()
	else:
		walk_to(target.standing_point())
		_pending = target


## Forgets the destination and anything that was going to be used.
func stop() -> void:
	_is_walking = false
	_pending = null


func _path_velocity(speed: float, delta: float) -> Vector2:
	var next: Vector3 = _agent.get_next_path_position() - global_position
	if _agent.is_navigation_finished():
		_is_walking = false
		return Vector2.ZERO
	# Slow down in time to stop at the end instead of sliding past it.
	var limit: float = minf(move_speed, sqrt(2.0 * acceleration * _agent.distance_to_target()))
	return Vector2(next.x, next.z).normalized() \
			* move_toward(speed, limit, acceleration * delta)


func _use_pending_when_ready() -> void:
	if _pending == null or _is_walking:
		return
	_face(_pending)
	if absf(angle_difference(_visual.rotation.y, _wanted_yaw)) > _FACING_TOLERANCE:
		return
	var target: Interactable = _pending
	_pending = null
	if target.is_in_reach(global_position):
		target.interact()


func _face(target: Interactable) -> void:
	var offset: Vector3 = target.global_position - global_position
	_wanted_yaw = atan2(offset.x, offset.z)


## The walkable area changed, for example because a machine appeared.
func _on_map_changed(map: RID) -> void:
	if _is_walking and map == _agent.get_navigation_map():
		_agent.target_position = _agent.target_position


func _animate_waddle(delta: float) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	var strength: float = clampf(speed / move_speed, 0.0, 1.0)
	var phase: float = _waddle_phase + speed * waddle_steps_per_meter * TAU * 0.5 * delta
	# A foot lands at each half turn, when the body is lowest.
	if floori(phase / PI) != floori(_waddle_phase / PI) and strength > _QUIET_BELOW:
		_step.play()
	_waddle_phase = fposmod(phase, TAU)
	_visual.rotation.z = sin(_waddle_phase) * deg_to_rad(waddle_angle_degrees) * strength
	_visual.position.y = absf(sin(_waddle_phase)) * waddle_height * strength
