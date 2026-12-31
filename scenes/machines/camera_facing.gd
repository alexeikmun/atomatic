class_name CameraFacing
extends Node3D
## Turns a machine's indicators to the camera, in quarter turns, so they can be
## read however the machine or the view is turned.

## The indicators point somewhere else now.
signal turned

const _SPEED: float = 9.0
const _QUARTER: float = PI * 0.5
## A little more than half a quarter, so it never flickers between two.
const _TURN_FROM: float = _QUARTER * 0.5 + 0.12
const _CLOSE_ENOUGH: float = 0.005

## Direction in the world, and the angle shown while turning to it.
var _wanted: float = 0.0
var _shown: float = 0.0


func _ready() -> void:
	_look_for_camera()
	_shown = _wanted
	_apply()


func _process(delta: float) -> void:
	_look_for_camera()
	if _shown != _wanted:
		_shown = lerp_angle(_shown, _wanted, 1.0 - exp(-_SPEED * delta))
		if absf(angle_difference(_shown, _wanted)) < _CLOSE_ENOUGH:
			_shown = _wanted
			_apply()
			turned.emit()
	_apply()


## Keeps the direction after the machine itself was turned.
func realign() -> void:
	_apply()


## The direction in the world, without the turning animation.
func direction() -> float:
	return _wanted


func _look_for_camera() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var yaw: float = camera.global_rotation.y
	if absf(angle_difference(_wanted, yaw)) > _TURN_FROM:
		_wanted = roundf(yaw / _QUARTER) * _QUARTER


func _apply() -> void:
	rotation.y = _shown - get_parent_node_3d().global_rotation.y
