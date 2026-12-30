class_name Interactor
extends Area3D
## Tracks the nearest Interactable in reach and uses it on demand.

## Emitted when the nearest target changes; null when nothing is in reach.
signal target_changed(target: Interactable)

## While false, nothing can be targeted.
var enabled: bool = true:
	set(value):
		enabled = value
		if not enabled:
			_set_target(null)

var _target: Interactable = null


func _physics_process(_delta: float) -> void:
	if enabled:
		_set_target(_find_nearest())


func _unhandled_input(event: InputEvent) -> void:
	if _target != null and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		_target.interact()


func _set_target(target: Interactable) -> void:
	if target != _target:
		_target = target
		target_changed.emit(_target)


func _find_nearest() -> Interactable:
	var nearest: Interactable = null
	var nearest_distance: float = INF
	for area: Area3D in get_overlapping_areas():
		var candidate: Interactable = area as Interactable
		if candidate == null:
			continue
		var offset: Vector3 = candidate.global_position - global_position
		var distance: float = Vector2(offset.x, offset.z).length_squared()
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest
