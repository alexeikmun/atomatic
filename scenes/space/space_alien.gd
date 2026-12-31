class_name SpaceAlien
extends Node3D
## The alien outside: it floats, leans, drills, and gets pulled by its hose.

const _TURN_SPEED: float = 9.0
const _LEAN: float = 0.45
const _BOB_HEIGHT: float = 0.1
const _BOB_SPEED: float = 1.8
const _SMALLEST_SPEED: float = 0.25
const _PULL_SECONDS: float = 0.7

var _time: float = 0.0
var _yaw: float = PI * 0.5
var _lean: float = 0.0
var _pull: Tween

@onready var _body: Node3D = %Body
@onready var _drill: Node3D = %Drill
@onready var _bit: Node3D = %Bit
@onready var _sparks: CPUParticles3D = %Sparks
@onready var _hose_end: Node3D = %HoseEnd


## The meteorite's place is only used while drilling.
func show_state(
		place: Vector3, velocity: Vector2, is_drilling: bool, meteorite_place: Vector3, delta: float
) -> void:
	_time += delta
	position = place + Vector3.UP * sin(_time * _BOB_SPEED) * _BOB_HEIGHT
	var heading: Vector2 = velocity
	if is_drilling:
		heading = Vector2(meteorite_place.x - place.x, meteorite_place.z - place.z)
	if heading.length() > _SMALLEST_SPEED:
		_yaw = atan2(heading.x, heading.y)
	var weight: float = 1.0 - exp(-_TURN_SPEED * delta)
	_lean = lerpf(_lean, 0.0 if is_drilling else minf(velocity.length() / 5.0, 1.0) * _LEAN, weight)
	_body.rotation = Vector3(_lean, lerp_angle(_body.rotation.y, _yaw, weight),
			sin(_time * 1.3) * 0.06)
	_drill.visible = is_drilling
	_sparks.emitting = is_drilling
	if is_drilling:
		_bit.rotation.z = fposmod(_bit.rotation.z + 26.0 * delta, TAU)
		_body.position = Vector3(sin(_time * 71.0), sin(_time * 83.0), 0.0) * 0.012
	else:
		_body.position = Vector3.ZERO


func hose_end() -> Vector3:
	return _hose_end.global_position


## The hose went tight: it gets long and thin, then springs back.
func pull() -> void:
	if _pull != null:
		_pull.kill()
	_body.scale = Vector3(1.18, 0.8, 1.3)
	_pull = create_tween()
	_pull.tween_property(_body, ^"scale", Vector3.ONE, _PULL_SECONDS) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
