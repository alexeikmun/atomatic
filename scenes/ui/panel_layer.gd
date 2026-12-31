class_name PanelLayer
extends Control
## Shows one machine panel and the inventory side by side, and closes them.

## True while any panel is open.
signal open_changed(is_open: bool)
## The open panels need the view this many meters higher.
signal lift_changed(meters: float)
## The player wants to put this machine somewhere else.
signal move_requested(machine: SimMachine)

var _simulation: Simulation
## Whoever carries the inventory. Taken items fly there while it is closed.
var _carrier: Node3D
## The machine of the last opened panel.
var _machine: SimMachine
var _was_open: bool = false
var _lift: float = 0.0

@onready var _backdrop: PanelBackdrop = %PanelBackdrop
@onready var _flights: ItemFlights = %ItemFlights
@onready var _craft_panel: CraftPanel = %CraftPanel
@onready var _generator_panel: GeneratorPanel = %GeneratorPanel
@onready var _inventory_panel: InventoryPanel = %InventoryPanel
@onready var _panels: Array[GamePanel] = [_craft_panel, _generator_panel, _inventory_panel]


func _ready() -> void:
	_backdrop.clicked.connect(close_all)
	for panel: GamePanel in _panels:
		panel.closed.connect(_update_open)
		panel.items_taken.connect(_on_items_taken)
	for panel: MachinePanel in [_craft_panel, _generator_panel]:
		panel.move_requested.connect(_on_move_requested)
	_backdrop.hide()


func bind(simulation: Simulation, carrier: Node3D) -> void:
	_simulation = simulation
	_carrier = carrier
	_inventory_panel.bind(simulation)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_inventory"):
		get_viewport().set_input_as_handled()
		_toggle_inventory()
	elif _was_open and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close_all()


func is_open() -> bool:
	return _was_open


## Does nothing for machines without a panel.
func open_machine(machine: SimMachine, view: MachineView) -> void:
	_machine = machine
	if machine is AssemblerSim:
		_craft_panel.open(_simulation, machine as AssemblerSim, view)
	elif machine is GeneratorSim:
		_generator_panel.open(_simulation, machine as GeneratorSim, view)
	_update_open()


## Shows items popping out of a machine and going to the inventory.
func show_collected(item: ItemDef, amount: int, from: Vector3) -> void:
	_flights.burst(item, amount, get_viewport().get_camera_3d().unproject_position(from),
			_inventory_position(item), _on_item_arrived.bind(item))


func close_all() -> void:
	for panel: GamePanel in _panels:
		panel.close()


func _on_move_requested() -> void:
	close_all()
	move_requested.emit(_machine)


func _on_items_taken(item: ItemDef, amount: int, from: Vector2) -> void:
	_flights.fly(item, amount, from, _inventory_position(item))


func _on_item_arrived(item: ItemDef) -> void:
	if _inventory_panel.visible:
		_inventory_panel.bump(item.id)


## Its slot, or whoever carries the inventory while the panel is closed.
func _inventory_position(item: ItemDef) -> Vector2:
	if _inventory_panel.visible:
		return _inventory_panel.position_of(item.id)
	return get_viewport().get_camera_3d().unproject_position(
			_carrier.global_position + Vector3.UP)


func _toggle_inventory() -> void:
	if _inventory_panel.visible:
		_inventory_panel.close()
	else:
		_inventory_panel.show()
		_update_open()


func _update_open() -> void:
	var is_any_open: bool = _panels.any(func(panel: GamePanel) -> bool: return panel.visible)
	if is_any_open != _was_open:
		_was_open = is_any_open
		_backdrop.visible = is_any_open
		open_changed.emit(is_any_open)
	_update_lift()


func _update_lift() -> void:
	var lift: float = 0.0
	for panel: GamePanel in _panels:
		if panel.visible:
			lift = maxf(lift, panel.view_lift)
	if lift != _lift:
		_lift = lift
		lift_changed.emit(lift)
