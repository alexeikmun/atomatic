class_name Player
extends CharacterBody3D
## The captive alien: moves on the floor plane and turns to face its heading.

@export var move_speed: float = 5.0
@export var acceleration: float = 40.0
@export var turn_speed: float = 14.0
@export_group("Waddle")
@export var waddle_steps_per_meter: float = 0.55
@export var waddle_angle_degrees: float = 5.0
@export var waddle_height: float = 0.06

## While false, the alien stands still and cannot use machines.
var controls_enabled: bool = true:
	set(value):
		controls_enabled = value
		interactor.enabled = value

var _waddle_phase: float = 0.0

@onready var interactor: Interactor = %Interactor
@onready var held_items: ItemDisplay = %HeldItems
@onready var _visual: Node3D = %Visual


func _physics_process(delta: float) -> void:
	var input: Vector2 = Vector2.ZERO
	if controls_enabled:
		input = Input.get_vector(
				&"move_left", &"move_right", &"move_forward", &"move_back")
	var planar: Vector2 = Vector2(velocity.x, velocity.z) \
			.move_toward(input * move_speed, acceleration * delta)
	velocity = Vector3(planar.x, velocity.y, planar.y)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()

	if not input.is_zero_approx():
		_visual.rotation.y = rotate_toward(
				_visual.rotation.y, atan2(input.x, input.y), turn_speed * delta)
	_animate_waddle(delta)


func _animate_waddle(delta: float) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	var strength: float = clampf(speed / move_speed, 0.0, 1.0)
	_waddle_phase = fposmod(
			_waddle_phase + speed * waddle_steps_per_meter * TAU * 0.5 * delta, TAU)
	_visual.rotation.z = sin(_waddle_phase) * deg_to_rad(waddle_angle_degrees) * strength
	_visual.position.y = absf(sin(_waddle_phase)) * waddle_height * strength
