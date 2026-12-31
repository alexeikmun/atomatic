class_name WorldPointer
extends Node3D
## Turns the mouse into hovering and clicks on the 3D world. UI comes first:
## clicks it handles never get here, and nothing is hovered under it.

## The hovered thing changed; null when there is none.
signal hovered_changed(target: Interactable)
signal target_clicked(target: Interactable)
## Nothing was there, only the floor.
signal floor_clicked(point: Vector3)
## Only while there are choices. Null if the click missed them.
signal choice_clicked(target: Interactable)

const _RAY_LENGTH: float = 100.0
## Shorter presses are clicks and show nothing.
const _HOLD_SHOWS_AFTER: float = 0.15

@export var camera: FollowCamera
@export_flags_3d_physics var interactable_layer: int = 2
## How long the button must be held on something that can be held.
@export var hold_seconds: float = 1.0

## Height of the floor in the world.
var floor_height: float = 0.0
## False while a panel is open.
var enabled: bool = true:
	set(value):
		enabled = value
		if not enabled:
			_set_hovered(null)

## If not empty, only these can be hovered and clicked, and nothing can be held.
var choices: Array[Interactable] = []:
	set(value):
		choices = value
		_set_hovered(null)

var _hovered: Interactable = null
## What the button is held on. Always the hovered thing, or null.
var _pressed: Interactable = null
var _pressed_seconds: float = 0.0
var _mouse_position: Vector2 = Vector2.ZERO
## Also false until the mouse first moves.
var _is_mouse_in_window: bool = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_is_mouse_in_window = false


## Only remembers where the mouse is; clicks are handled after the UI.
func _input(event: InputEvent) -> void:
	var mouse: InputEventMouse = event as InputEventMouse
	if mouse != null:
		_mouse_position = mouse.position
		_is_mouse_in_window = true
	# Here, so that it is seen wherever the button is released.
	if _pressed != null and event.is_action_released(&"select"):
		get_viewport().set_input_as_handled()
		var target: Interactable = _pressed
		_stop_holding()
		target_clicked.emit(target)


func _process(delta: float) -> void:
	if _pressed == null:
		return
	_pressed_seconds += delta
	if _pressed_seconds >= hold_seconds:
		var target: Interactable = _pressed
		_stop_holding()
		target.held.emit()
	elif _pressed_seconds > _HOLD_SHOWS_AFTER:
		_pressed.show_hold(inverse_lerp(_HOLD_SHOWS_AFTER, hold_seconds, _pressed_seconds))


## Checked every frame, because the camera moves under a still mouse.
func _physics_process(_delta: float) -> void:
	if enabled and not camera.is_dragging and _is_mouse_in_window and get_viewport().gui_get_hovered_control() == null:
		_set_hovered(_find_interactable(_mouse_position))
	else:
		_set_hovered(null)
	if enabled:
		_update_cursor()


func _unhandled_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if not enabled or click == null or not click.is_action_pressed(&"select"):
		return
	get_viewport().set_input_as_handled()
	var target: Interactable = _find_interactable(click.position)
	if not choices.is_empty():
		choice_clicked.emit(target)
		return
	if target != null and target.can_hold:
		_set_hovered(target)
		_pressed = target
		_pressed_seconds = 0.0
		return
	if target != null:
		target_clicked.emit(target)
		return
	var point: Variant = Plane(Vector3.UP, floor_height).intersects_ray(
			camera.project_ray_origin(click.position), camera.project_ray_normal(click.position))
	if point is Vector3:
		floor_clicked.emit(point)


func _find_interactable(screen_position: Vector2) -> Interactable:
	var from: Vector3 = camera.project_ray_origin(screen_position)
	var to: Vector3 = from + camera.project_ray_normal(screen_position) * _RAY_LENGTH
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			from, to, interactable_layer)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var target: Interactable = hit.get("collider") as Interactable
	return target if choices.is_empty() or choices.has(target) else null


func _set_hovered(target: Interactable) -> void:
	if target == _hovered:
		return
	# Moving away from it is how to change your mind.
	_stop_holding()
	if _hovered != null:
		_hovered.set_highlighted(false)
		_hovered.tree_exiting.disconnect(_set_hovered)
	_hovered = target
	if _hovered != null:
		_hovered.set_highlighted(true)
		_hovered.tree_exiting.connect(_set_hovered.bind(null))
	_update_cursor()
	hovered_changed.emit(_hovered)


func _stop_holding() -> void:
	if _pressed != null:
		_pressed.set_highlighted(true)
		_pressed = null


func _update_cursor() -> void:
	var shape: Input.CursorShape = Input.CURSOR_ARROW
	if camera.is_dragging:
		shape = Input.CURSOR_DRAG
	elif _hovered != null:
		shape = Input.CURSOR_POINTING_HAND
	if shape != Input.get_current_cursor_shape():
		Input.set_default_cursor_shape(shape)
