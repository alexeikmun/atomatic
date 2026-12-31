class_name SpaceAlien
extends Node3D
## The alien outside: it floats, leans, drills, and gets pulled by its hose.

const _TURN_SPEED: float = 9.0
const _LEAN: float = 0.45
const _BOB_HEIGHT: float = 0.1
const _BOB_SPEED: float = 1.8
const _SMALLEST_SPEED: float = 0.25
const _PULL_SECONDS: float = 0.7
## How much it leans into a turn, in parts of the angle left to turn.
const _BANK: float = 0.35
const _DRILL_LEAN: float = 0.1
## Pushes into the rock each second, and how far each one goes.
const _PUSH_SPEED: float = 2.4
const _PUSH_LENGTH: float = 0.28
const _PUSH_ROCK: float = 0.2
const _KICK_LENGTH: float = 0.3
const _KICK_ROCK: float = 0.25
const _KICK_FADE_SPEED: float = 9.0
const _BIT_SPEED: float = 26.0
const _DRAW_SECONDS: float = 0.28

var _time: float = 0.0
var _yaw: float = PI * 0.5
var _lean: float = 0.0
var _bank: float = 0.0
var _pull: Tween
var _is_drilling: bool = false
var _draw: Tween
var _push_time: float = 0.0
## Fades from 1 to 0 after each kick.
var _kick: float = 0.0
## Turning speed of the drill, from 0 to 1.
var _spin: float = 0.0

@onready var _body: Node3D = %Body
@onready var _alien: AlienBody = %Alien
@onready var _drill: Node3D = %Drill
@onready var _bit: Node3D = %Bit
@onready var _sparks: CPUParticles3D = %Sparks
@onready var _hose_end: Node3D = %HoseEnd


## The meteorite's place is only used while drilling. The extra pace of the drill
## is in percent.
func show_state(place: Vector3, velocity: Vector2, is_drilling: bool,
		meteorite_place: Vector3, extra_pace: int, delta: float) -> void:
	_time += delta
	position = place + Vector3.UP * sin(_time * _BOB_SPEED) * _BOB_HEIGHT
	var heading: Vector2 = velocity
	if is_drilling:
		heading = Vector2(meteorite_place.x - place.x, meteorite_place.z - place.z)
	if heading.length() > _SMALLEST_SPEED:
		_yaw = atan2(heading.x, heading.y)
	var weight: float = 1.0 - exp(-_TURN_SPEED * delta)
	var pace: float = minf(velocity.length() / 5.0, 1.0)
	_bank = lerpf(_bank, -angle_difference(_body.rotation.y, _yaw) * _BANK * pace, weight)
	_lean = lerpf(_lean, _DRILL_LEAN if is_drilling else pace * _LEAN, weight)
	_body.rotation = Vector3(_lean, lerp_angle(_body.rotation.y, _yaw, weight),
			sin(_time * 1.3) * 0.06 + _bank)
	_show_drilling(is_drilling, 1.0 + extra_pace / 100.0, delta)
	_alien.pace = 0.0 if is_drilling else pace
	_alien.is_drilling = is_drilling
	_alien.animate(delta)


## The drill just broke something loose, and jumps back.
func kick() -> void:
	_kick = 1.0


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


func _show_drilling(is_drilling: bool, speed: float, delta: float) -> void:
	if is_drilling != _is_drilling:
		_is_drilling = is_drilling
		_push_time = 0.0
		_draw_drill(is_drilling)
	_sparks.emitting = is_drilling
	var weight: float = 1.0 - exp(-_TURN_SPEED * delta)
	_spin = lerpf(_spin, 1.0 if is_drilling else 0.0, weight)
	_bit.rotation.z = fposmod(_bit.rotation.z + _BIT_SPEED * speed * _spin * delta, TAU)
	_kick *= exp(-_KICK_FADE_SPEED * delta)
	_push_time += delta
	# Slowly in, quickly back.
	var stroke: float = fposmod(_push_time * _PUSH_SPEED, 1.0)
	var push: float = smoothstep(0.0, 0.7, stroke) * (1.0 - smoothstep(0.7, 1.0, stroke))
	_alien.push = push
	var forward: Vector3 = Vector3(sin(_body.rotation.y), 0.0, cos(_body.rotation.y))
	_body.position = (Vector3(sin(_time * 71.0), sin(_time * 83.0), 0.0) * 0.012
			+ forward * ((push - 0.55) * _PUSH_LENGTH - _kick * _KICK_LENGTH)) * _spin
	_body.rotation.x += ((push - 0.55) * _PUSH_ROCK - _kick * _KICK_ROCK) * _spin


## Takes the drill out, or puts it away.
func _draw_drill(is_out: bool) -> void:
	if _draw != null:
		_draw.kill()
	_draw = create_tween()
	if is_out:
		_drill.scale = Vector3.ONE * 0.1
		_drill.show()
		_draw.tween_property(_drill, ^"scale", Vector3.ONE, _DRAW_SECONDS) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_draw.tween_property(_drill, ^"scale", Vector3.ONE * 0.1, _DRAW_SECONDS * 0.7) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		_draw.tween_callback(_drill.hide)
