class_name BuildMode
extends Node3D
## Lets the player choose where a new or moved machine goes. The simulation
## decides if it may stand there; this only asks, shows the answer and passes
## on the click.

## Started, stopped or changed to another machine.
signal changed
## What clicking right now would do.
signal result_changed(result: BuildRules.Result)
## Clicking now would put it into a tube.
signal insertion_offered
## The player tried a place that is not allowed.
signal refused

const _FLOOR: Plane = Plane(Vector3.UP, 0.0)
## The alien must move this far, in meters, before the place is checked again.
const _ALIEN_STEP: float = 0.05

@export var camera: Camera3D
@export var player: Player
@export var ship: ShipRoom

## What is being placed. Both are null while this is not active.
var offer: ShopOfferDef = null
var moved_machine: SimMachine = null

var _simulation: Simulation
var _mouse_position: Vector2
var _cell: Vector2i
var _turns: int = 0
var _result: BuildRules.Result = BuildRules.Result.OK
## The tube it would go into, or null.
var _tube: LinkSim = null
## What the last check was about, to skip checks that would say the same.
var _checked: Array = []
var _cancel_click: ClickOrDrag = ClickOrDrag.new(&"build_cancel")

@onready var _ghost: BuildGhost = %Ghost
@onready var _tiles: FloorTiles = %Tiles


func bind(simulation: Simulation) -> void:
	_simulation = simulation
	_tiles.hide()
	_ghost.hide()


func is_active() -> bool:
	return offer != null or moved_machine != null


func start_building(new_offer: ShopOfferDef) -> void:
	_clear()
	offer = new_offer
	_start()


func start_moving(machine: SimMachine) -> void:
	_clear()
	moved_machine = machine
	_turns = machine.footprint.turns
	ship.view_of(machine).set_faded(true)
	_start()


## Leaves everything as it was.
func cancel() -> void:
	if is_active():
		_clear()
		changed.emit()


func _process(_delta: float) -> void:
	if is_active():
		_update_cell()
		_check()
		if moved_machine != null:
			ship.tubes.follow(moved_machine, _ghost.transform)


## Only remembers where the mouse is, and tells a right click from a drag.
func _input(event: InputEvent) -> void:
	var mouse: InputEventMouse = event as InputEventMouse
	if mouse != null:
		_mouse_position = mouse.position
	if _cancel_click.is_click(event):
		cancel()


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		return
	if event.is_action_pressed(&"build_cancel"):
		# The camera also needs this one.
		_cancel_click.press()
	elif event.is_action_pressed(&"select"):
		get_viewport().set_input_as_handled()
		_mouse_position = (event as InputEventMouseButton).position
		_update_cell()
		_try_place()
	elif event.is_action_pressed(&"build_rotate"):
		get_viewport().set_input_as_handled()
		_turns = posmod(_turns + 1, 4)
	elif event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel()


func _start() -> void:
	# Or it would still walk to a machine and open its panel.
	player.stop()
	_ghost.show_machine(ship.machine_scenes[_definition().id])
	_tiles.show()
	_checked = []
	_update_cell()
	_check(true)
	changed.emit()


func _clear() -> void:
	if moved_machine != null:
		ship.view_of(moved_machine).set_faded(false)
		ship.tubes.settle(moved_machine)
	offer = null
	moved_machine = null
	_tube = null
	ship.tubes.highlight(null)
	_turns = 0
	_cancel_click.reset()
	_ghost.clear()
	_tiles.hide()


func _try_place() -> void:
	var result: BuildRules.Result
	# The tube may be gone since the last check.
	_find_tube()
	var output: StringName = _output_for_tube()
	if offer != null and _tube != null:
		result = _simulation.build_into(
				_tube, output, offer.machine.id, _cell, _turns, _alien())
	elif offer != null:
		result = _simulation.build(offer.machine.id, _cell, _turns, _alien())
	else:
		result = _simulation.move(moved_machine, _cell, _turns, _alien())
		if result == BuildRules.Result.OK and _tube != null:
			_simulation.network.insert(_tube, moved_machine as SplitterSim, output)
	if result != BuildRules.Result.OK:
		_check()
		refused.emit()
	elif offer != null and Input.is_action_pressed(&"build_keep") \
			and _simulation.shop.can_afford(offer):
		_checked = []
	else:
		cancel()


func _definition() -> MachineDef:
	return offer.machine if offer != null else moved_machine.footprint.definition


func _alien() -> Vector2:
	var place: Vector3 = ship.to_local(player.global_position)
	return Vector2(place.x, place.z)


## The middle of the machine follows the mouse.
func _update_cell() -> void:
	var point: Variant = _FLOOR.intersects_ray(
			camera.project_ray_origin(_mouse_position), camera.project_ray_normal(_mouse_position))
	if point is Vector3:
		var place: Vector3 = ship.to_local(point as Vector3)
		var middle: Vector2 = _simulation.grid.to_cells(Vector2(place.x, place.z))
		_cell = Vector2i((middle - Vector2(Footprint.turned_size(_definition(), _turns)) * 0.5).round())


func _check(is_first: bool = false) -> void:
	var about: Array = [_cell, _turns, _alien().snappedf(_ALIEN_STEP)]
	if about == _checked:
		return
	_checked = about
	if offer != null:
		_result = _simulation.check_build(offer.machine.id, _cell, _turns, _alien())
	else:
		_result = _simulation.check_move(moved_machine, _cell, _turns, _alien())
	var place: Footprint = Footprint.new(_definition(), _cell, _turns)
	_ghost.place(ship.place_of(place), is_first)
	_ghost.set_good(_result == BuildRules.Result.OK)
	_tiles.show_tiles(_simulation.grid, _tile_kinds(place))
	result_changed.emit(_result)
	_find_tube()
	ship.tubes.highlight(_tube)
	if _tube != null:
		insertion_offered.emit()


## A Splitter without tubes goes into the one above it.
func _find_tube() -> void:
	_tube = null
	if _result != BuildRules.Result.OK or not _definition() is SplitterDef:
		return
	var middle: Vector3 = _place().origin
	var found: LinkSim = ship.tubes.find_over(
			Vector2(middle.x, middle.z), _simulation.grid.cell_size * 0.5)
	if found != null and _simulation.network.can_insert(found, moved_machine as SplitterSim):
		_tube = found


## The one that points the most to where the tube goes.
func _output_for_tube() -> StringName:
	return &"" if _tube == null else _ghost.output_toward(ship.tubes.end_of(_tube), _place())


func _place() -> Transform3D:
	return ship.place_of(Footprint.new(_definition(), _cell, _turns))


func _tile_kinds(place: Footprint) -> Dictionary[Vector2i, FloorTiles.Kind]:
	var grid: FloorGrid = _simulation.grid
	var others: Array[Footprint] = _simulation.footprints(moved_machine)
	var kinds: Dictionary[Vector2i, FloorTiles.Kind] = {}
	for y: int in grid.size.y:
		for x: int in grid.size.x:
			var cell: Vector2i = Vector2i(x, y)
			kinds[cell] = FloorTiles.Kind.FREE if BuildRules.is_free(cell, others, grid) \
					else FloorTiles.Kind.TAKEN
	for cell: Vector2i in place.access_cells():
		kinds[cell] = FloorTiles.Kind.GOOD_ACCESS if BuildRules.is_free(cell, others, grid) \
				else FloorTiles.Kind.BAD
	# If the machine itself is fine and only its access is blocked, that is
	# where the cross belongs.
	var is_good: bool = _result == BuildRules.Result.OK \
			or _result == BuildRules.Result.ACCESS_BLOCKED
	var area: Rect2i = place.area()
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			kinds[Vector2i(x, y)] = FloorTiles.Kind.GOOD if is_good else FloorTiles.Kind.BAD
	return kinds
