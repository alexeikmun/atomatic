class_name PanelLayer
extends Control
## Shows one machine panel and the inventory side by side, and closes them.

## True while any panel is open.
signal open_changed(is_open: bool)

var _simulation: Simulation
var _was_open: bool = false

@onready var _backdrop: PanelBackdrop = %PanelBackdrop
@onready var _craft_panel: CraftPanel = %CraftPanel
@onready var _generator_panel: GeneratorPanel = %GeneratorPanel
@onready var _inventory_panel: InventoryPanel = %InventoryPanel
@onready var _panels: Array[GamePanel] = [_craft_panel, _generator_panel, _inventory_panel]


func _ready() -> void:
	_backdrop.clicked.connect(close_all)
	for panel: GamePanel in _panels:
		panel.closed.connect(_update_open)
	_backdrop.hide()


func bind(simulation: Simulation) -> void:
	_simulation = simulation
	_inventory_panel.bind(simulation)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_inventory"):
		get_viewport().set_input_as_handled()
		_toggle_inventory()
	elif _was_open and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close_all()


## Does nothing for machines without a panel.
func open_machine(machine: SimMachine) -> void:
	if machine is AssemblerSim:
		_craft_panel.open(_simulation, machine as AssemblerSim)
	elif machine is GeneratorSim:
		_generator_panel.open(_simulation, machine as GeneratorSim)
	_update_open()


func close_all() -> void:
	for panel: GamePanel in _panels:
		panel.close()


func _toggle_inventory() -> void:
	if _inventory_panel.visible:
		_inventory_panel.close()
	else:
		_inventory_panel.show()
		_update_open()


func _update_open() -> void:
	var is_open: bool = _panels.any(func(panel: GamePanel) -> bool: return panel.visible)
	if is_open != _was_open:
		_was_open = is_open
		_backdrop.visible = is_open
		open_changed.emit(is_open)
