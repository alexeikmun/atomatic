class_name AlienBody
extends Node3D
## The alien's looks. Whoever owns it says what it is doing and calls animate();
## this moves the parts to match.

const _BLEND_SPEED: float = 14.0
# Walking. Lengths in meters, angles in radians.
const _STRIDE: float = 0.26
const _FOOT_LIFT: float = 0.17
const _TOE_ANGLE: float = 0.55
const _ARM_SWING: float = 0.2
const _BOUNCE: float = 0.07
const _ROLL: float = 0.11
const _WALK_LEAN: float = 0.17
# Standing.
const _BREATH_SPEED: float = 2.2
const _BREATH: float = 0.014
const _GLANCE: float = 0.4
const _BLINK_SECONDS: float = 0.14
# Floating.
const _DRIFT_SPEED: float = 1.7
const _PADDLE_SPEED: float = 7.0
# Drilling.
const _SQUINT: float = 0.45
const _SHAKE: float = 0.03
# The antennas are springs that lag behind the body.
const _ANTENNA_STIFFNESS: float = 190.0
const _ANTENNA_DAMPING: float = 5.0
const _ANTENNA_SWEEP: float = 0.5
## How much starting and stopping throws them.
const _ANTENNA_THROW: float = 0.07
## Longer steps would make the springs jump.
const _MAX_SPRING_STEP: float = 1.0 / 60.0

## In space the feet hang, instead of standing on the floor.
@export var is_weightless: bool = false
## Where each hand holds a tool, from this node. The other hand mirrors it.
@export var grip: Vector3 = Vector3(0.17, 0.6, 0.46)

## How fast it goes, from 0 to 1.
var pace: float = 0.0
## Two steps for each full turn. A foot lands at every half turn.
var step_phase: float = 0.0
var is_drilling: bool = false
## How hard it leans on the drill right now, from 0 to 1.
var push: float = 0.0

var _time: float = 0.0
var _next_blink: float = 2.0
var _pace: float = 0.0
## Change of the pace, for each second.
var _surge: float = 0.0
var _drilling: float = 0.0
## Adds up, because the hands and feet would jump if its speed changed all at once.
var _paddle_phase: float = 0.0
var _antenna_angle: float = 0.0
var _antenna_speed: float = 0.0

@onready var _torso: Node3D = %Torso
@onready var _head: Node3D = %Head
@onready var _eyes: Node3D = %Eyes
@onready var _antennas: Array[Node3D] = [%AntennaLeft, %AntennaRight]
@onready var _hands: Array[Node3D] = [%HandLeft, %HandRight]
@onready var _feet: Array[Node3D] = [%FootLeft, %FootRight]
@onready var _torso_rest: Vector3 = _torso.position
@onready var _hand_rest: Vector3 = _hands[1].position
@onready var _foot_rest: Vector3 = _feet[1].position
@onready var _foot_scale: Vector3 = _feet[1].scale


func animate(delta: float) -> void:
	_time += delta
	var weight: float = 1.0 - exp(-_BLEND_SPEED * delta)
	if delta > 0.0:
		_surge = (pace - _pace) * weight / delta
	_pace = lerpf(_pace, pace, weight)
	_drilling = lerpf(_drilling, 1.0 if is_drilling else 0.0, weight)
	if is_weightless:
		_paddle_phase = fposmod(
				_paddle_phase + lerpf(_DRIFT_SPEED, _PADDLE_SPEED, _pace) * delta, TAU)
		_pose_floating()
	else:
		_pose_walking()
	_pose_face()
	_swing_antennas(delta)


func _pose_walking() -> void:
	var stillness: float = 1.0 - _pace
	_torso.position = _torso_rest + Vector3.UP * absf(sin(step_phase)) * _BOUNCE * _pace
	# It leans over the foot that is on the floor.
	_torso.rotation = Vector3(_WALK_LEAN * _pace, 0.0, -sin(step_phase) * _ROLL * _pace)
	_torso.scale = _breath(stillness)
	for i: int in 2:
		var side: float = _side(i)
		var stride: Vector3 = _stride(step_phase + PI * i)
		_place_foot(i, Vector3(0.0, stride.y, stride.z) * _pace, stride.x * _pace)
		# Each hand goes with the opposite foot.
		var swing: float = -stride.z / _STRIDE * _pace
		_hands[i].position = _mirrored(_hand_rest, side) + Vector3(
				side * 0.05 * _pace, absf(swing) * 0.07, swing * _ARM_SWING)


## Offset of a foot in y and z, and the angle of its toes in x. During the first
## half turn it swings forward through the air. Then it stays on the floor.
func _stride(phase: float) -> Vector3:
	var turn: float = fposmod(phase, TAU) / PI
	if turn >= 1.0:
		return Vector3(0.0, 0.0, lerpf(_STRIDE, -_STRIDE, turn - 1.0))
	return Vector3(cos(turn * PI) * _TOE_ANGLE * sin(turn * PI), sin(turn * PI) * _FOOT_LIFT,
			lerpf(-_STRIDE, _STRIDE, smoothstep(0.0, 1.0, turn)))


func _pose_floating() -> void:
	_torso.position = _torso_rest
	_torso.rotation = Vector3(0.05 * _drilling, 0.0, 0.0)
	_torso.scale = _breath(1.0 - _drilling)
	for i: int in 2:
		var side: float = _side(i)
		var paddle: float = sin(_paddle_phase + PI * i)
		var free_foot: Vector3 = Vector3(side * 0.03, 0.02 + paddle * 0.03,
				lerpf(0.0, -0.2, _pace) + paddle * lerpf(0.04, 0.13, _pace))
		# Behind the body, one higher than the other, as if pushing off something.
		var braced_foot: Vector3 = Vector3(
				side * 0.08, 0.06 + 0.07 * i, -0.2 - 0.08 * i - 0.1 * push)
		_place_foot(i, free_foot.lerp(braced_foot, _drilling),
				lerpf(0.5 * _pace, 0.8, _drilling))
		var free_hand: Vector3 = _mirrored(_hand_rest, side) + Vector3(
				side * 0.07, 0.06 - paddle * 0.05, lerpf(0.0, -0.16, _pace))
		var holding_hand: Vector3 = _mirrored(grip, side) - _torso_rest
		_hands[i].position = free_hand.lerp(holding_hand, _drilling)


func _pose_face() -> void:
	# Mostly ahead, with a look to each side now and then.
	var glance: float = pow(sin(_time * 0.7), 5.0) * _GLANCE
	var shake: float = sin(_time * 67.0) * _SHAKE * _drilling
	_head.rotation = Vector3(-_torso.rotation.x * 0.6 + 0.08 * push * _drilling,
			glance * (1.0 - _pace) * (1.0 - _drilling) + shake, -_torso.rotation.z * 0.7)
	if _time > _next_blink + _BLINK_SECONDS:
		_next_blink = _time + randf_range(1.8, 5.0)
	var blink: float = sin(clampf((_time - _next_blink) / _BLINK_SECONDS, 0.0, 1.0) * PI)
	_eyes.scale.y = lerpf(1.0, _SQUINT, _drilling) * (1.0 - 0.9 * blink)


func _swing_antennas(delta: float) -> void:
	var goal: float = -_ANTENNA_SWEEP * _pace - _ANTENNA_THROW * _surge + sin(_time * 1.6) * 0.05
	if not is_weightless:
		goal += cos(step_phase * 2.0) * 0.16 * _pace
	var steps: int = ceili(delta / _MAX_SPRING_STEP)
	for step: int in steps:
		var seconds: float = minf(delta / steps, _MAX_SPRING_STEP)
		_antenna_speed += ((goal - _antenna_angle) * _ANTENNA_STIFFNESS
				- _antenna_speed * _ANTENNA_DAMPING) * seconds
		_antenna_angle += _antenna_speed * seconds
	for i: int in 2:
		_antennas[i].rotation = Vector3(
				_antenna_angle, 0.0, sin(_time * 58.0 + 2.0 * i) * 0.12 * _drilling)


func _place_foot(index: int, offset: Vector3, toe_angle: float) -> void:
	var angles: Basis = Basis.from_euler(Vector3(toe_angle, 0.0, 0.0))
	_feet[index].transform = Transform3D(angles * Basis.from_scale(_foot_scale),
			_mirrored(_foot_rest, _side(index)) + offset)


func _breath(amount: float) -> Vector3:
	var breath: float = sin(_time * _BREATH_SPEED) * _BREATH * amount
	return Vector3(1.0 - breath, 1.0 + breath, 1.0 - breath)


func _side(index: int) -> float:
	return -1.0 if index == 0 else 1.0


func _mirrored(place: Vector3, side: float) -> Vector3:
	return Vector3(place.x * side, place.y, place.z)
