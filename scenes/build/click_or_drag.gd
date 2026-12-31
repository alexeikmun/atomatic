class_name ClickOrDrag
extends RefCounted
## Tells a click from a drag, for a mouse button that also turns the camera.

## A press that moves further than this, in UI units, is a drag.
const _CLICK_DISTANCE: float = 11.0

var _action: StringName
var _is_down: bool = false
var _distance: float = 0.0


func _init(action: StringName) -> void:
	_action = action


func press() -> void:
	_is_down = true
	_distance = 0.0


func reset() -> void:
	_is_down = false


## Pass it every event. True when the button was released without dragging.
func is_click(event: InputEvent) -> bool:
	if not _is_down:
		return false
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_distance += motion.relative.length()
	if not event.is_action_released(_action):
		return false
	_is_down = false
	return _distance <= _CLICK_DISTANCE
