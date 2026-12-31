class_name TubeMode
extends Node3D
## Lets the player connect ports with tubes, from either end, one after another.
## The simulation decides what can be connected; this only asks, shows the answer
## and passes on the click.

## Started, stopped, or went on to the other end.
signal changed

## Pixels, in UI units, at which a port is pointed at, and at which one that fits
## pulls the end of the tube to it.
const _AIM_DISTANCE: float = 26.0
const _SNAP_DISTANCE: float = 72.0
## How far the loose end can be from the first port, in meters.
const _MAX_REACH: float = 16.0
const _DIM: float = 0.5
const _DIM_SECONDS: float = 0.25
const _LOOSE: Color = Color(0.8, 0.95, 1.0)
const _GOOD: Color = Color(0.5, 1.0, 0.6)
const _BAD: Color = Color(1.0, 0.5, 0.35)


## One port in the room, with what shows it.
class End:
	extends RefCounted
	var machine: SimMachine
	var port: PortDef
	var view: TubePort
	var marker: PortMarker
	## Where a tube would end, in the world.
	var mouth: Vector3
	## What clicking it now would do.
	var result: LinkNetwork.Result = LinkNetwork.Result.OK


@export var camera: Camera3D
@export var player: Player
@export var ship: ShipRoom
@export var overlay: TubeOverlay
@export var world: WorldEnvironment
@export var light: DirectionalLight3D

var _simulation: Simulation
var _is_active: bool = false
var _ends: Array[End] = []
## Where the current tube starts, or null.
var _first: End = null
## What the mouse is at, or null.
var _aimed: End = null
var _mouse_position: Vector2
var _cancel_click: ClickOrDrag = ClickOrDrag.new(&"build_cancel")
var _dimming: Tween

@onready var _ambient_energy: float = world.environment.ambient_light_energy
@onready var _light_energy: float = light.light_energy


func bind(simulation: Simulation) -> void:
	_simulation = simulation


func is_active() -> bool:
	return _is_active


## Whether one end of a tube is already chosen.
func has_first_end() -> bool:
	return _first != null


func start() -> void:
	if _is_active:
		return
	_is_active = true
	# Or it would still walk to a machine and open its panel.
	player.stop()
	_mouse_position = get_viewport().get_mouse_position()
	for machine: SimMachine in _simulation.machines():
		for port: PortDef in machine.footprint.definition.ports:
			var end: End = End.new()
			end.machine = machine
			end.port = port
			end.view = ship.view_of(machine).port(port.id)
			end.mouth = ship.view_of(machine).mouth_in_world(port.id)
			end.marker = overlay.add_marker(port)
			end.marker.is_small = machine is SplitterSim
			_ends.append(end)
	_dim(_DIM)
	_refresh_ends()
	changed.emit()


## Leaves the mode. Connected tubes stay.
func cancel() -> void:
	if not _is_active:
		return
	_is_active = false
	_first = null
	_aim_at(null)
	_cancel_click.reset()
	for end: End in _ends:
		end.view.show_light(TubePort.Light.NORMAL)
	_ends.clear()
	overlay.clear()
	ship.tubes.hide_preview()
	_dim(1.0)
	changed.emit()


func _process(_delta: float) -> void:
	if not _is_active:
		return
	for end: End in _ends:
		end.marker.place(camera, end.mouth)
	_aim_at(null if get_viewport().gui_get_hovered_control() != null else _find_end())
	_show_preview()
	overlay.place_note(_mouse_position)


## Only remembers where the mouse is, and tells a right click from a drag.
func _input(event: InputEvent) -> void:
	var mouse: InputEventMouse = event as InputEventMouse
	if mouse != null:
		_mouse_position = mouse.position
	if _cancel_click.is_click(event):
		_step_back()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_active:
		return
	if event.is_action_pressed(&"build_cancel"):
		# The camera also needs this one.
		_cancel_click.press()
	elif event.is_action_pressed(&"select"):
		get_viewport().set_input_as_handled()
		_mouse_position = (event as InputEventMouseButton).position
		_aim_at(_find_end())
		_choose()
	elif event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_step_back()


## Drops the current tube, or leaves the mode if there is none.
func _step_back() -> void:
	if not _is_active:
		return
	if _first == null:
		cancel()
	else:
		_set_first(null)


func _choose() -> void:
	if _aimed == null:
		return
	if _aimed.result != LinkNetwork.Result.OK:
		overlay.refuse()
	elif _first == null:
		_set_first(_aimed)
	else:
		_simulation.network.add(_first.machine, _first.port.id, _aimed.machine, _aimed.port.id)
		_set_first(null)


func _set_first(end: End) -> void:
	_first = end
	_refresh_ends()
	_show_note()
	changed.emit()


func _refresh_ends() -> void:
	var network: LinkNetwork = _simulation.network
	for end: End in _ends:
		if _first == null:
			end.result = network.check_port(end.machine, end.port.id)
		else:
			end.result = network.check(
					_first.machine, _first.port.id, end.machine, end.port.id)
		var is_lit: bool = end == _first or end.result == LinkNetwork.Result.OK
		end.view.show_light(TubePort.Light.LIT if is_lit else TubePort.Light.DARK)
		end.marker.is_lit = is_lit


## The port under the mouse, or a close one that fits.
func _find_end() -> End:
	var found: End = null
	var closest: float = _AIM_DISTANCE
	for end: End in _ends:
		var distance: float = end.marker.distance_to(_mouse_position)
		if distance < closest:
			closest = distance
			found = end
	if found != null or _first == null:
		return found
	closest = _SNAP_DISTANCE
	for end: End in _ends:
		var distance: float = end.marker.distance_to(_mouse_position)
		if end.result == LinkNetwork.Result.OK and distance < closest:
			closest = distance
			found = end
	return found


func _aim_at(end: End) -> void:
	if end == _aimed:
		return
	if _aimed != null:
		_aimed.marker.is_aimed = false
	_aimed = end
	if _aimed != null:
		_aimed.marker.is_aimed = true
	Input.set_default_cursor_shape(
			Input.CURSOR_ARROW if _aimed == null else Input.CURSOR_POINTING_HAND)
	_show_note()


## What the port is, or why it cannot be used.
func _show_note() -> void:
	if _aimed == null or _aimed == _first:
		overlay.hide_note()
	elif _aimed.result == LinkNetwork.Result.OK:
		overlay.show_note(TubeText.port(_aimed.port), false)
	else:
		overlay.show_note(TubeText.refusal(_aimed.result), true)


func _show_preview() -> void:
	if _first == null:
		ship.tubes.hide_preview()
		return
	var is_aiming: bool = _aimed != null and _aimed != _first
	var loose: Vector3 = _aimed.mouth if is_aiming else _mouse_in_room()
	var color: Color = _LOOSE
	if is_aiming:
		color = _GOOD if _aimed.result == LinkNetwork.Result.OK else _BAD
	ship.tubes.show_preview(_first.mouth, loose, color)


## The mouse at the height of the first port.
func _mouse_in_room() -> Vector3:
	var from: Vector3 = camera.project_ray_origin(_mouse_position)
	var point: Variant = Plane(Vector3.UP, _first.mouth.y).intersects_ray(
			from, camera.project_ray_normal(_mouse_position))
	if point is not Vector3:
		return _first.mouth
	return _first.mouth + ((point as Vector3) - _first.mouth).limit_length(_MAX_REACH)


## The ports glow on their own, so they stand out in less light.
func _dim(share: float) -> void:
	if _dimming != null:
		_dimming.kill()
	_dimming = create_tween().set_parallel()
	_dimming.tween_property(world.environment, ^"ambient_light_energy",
			_ambient_energy * share, _DIM_SECONDS)
	_dimming.tween_property(light, ^"light_energy", _light_energy * share, _DIM_SECONDS)
