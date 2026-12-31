class_name PanelLayer
extends Control
## Shows a machine panel, or the trader's, beside the inventory, and closes them.

## True while any panel is open.
signal open_changed(is_open: bool)
signal inventory_toggled(is_open: bool)
## The open panels need the view this many meters higher.
signal lift_changed(meters: float)
## The player wants to put this machine somewhere else.
signal move_requested(machine: SimMachine)
## The player wants to connect a tube to this machine's output.
signal tube_requested(machine: SimMachine, item: ItemDef)

## Heights kept for the inventory and what is below or beside it, so that it
## stays where it is when the crafting bar or the details appear.
const _BAG_HEIGHT: float = 500.0
const _BAG_HEIGHT_BESIDE_MACHINE: float = 306.0

## Whoever carries the inventory. Taken items fly there while it is closed.
var carrier: Node3D

var _simulation: Simulation
## The machine of the last opened panel.
var _machine: SimMachine
var _was_open: bool = false
var _lift: float = 0.0

@onready var _backdrop: PanelBackdrop = %PanelBackdrop
@onready var _flights: ItemFlights = %ItemFlights
@onready var _taken_pop: QuarkPop = %TakenPop
@onready var _craft_panel: CraftPanel = %CraftPanel
@onready var _generator_panel: GeneratorPanel = %GeneratorPanel
@onready var _producer_panel: ProducerPanel = %ProducerPanel
@onready var _storage_panel: StoragePanel = %StoragePanel
@onready var _trader_panel: TraderPanel = %TraderPanel
@onready var _inventory_panel: InventoryPanel = %InventoryPanel
@onready var _bag: Control = %Bag
@onready var _crafting_bar: CraftingBar = %CraftingBar
@onready var _details: ItemDetails = %ItemDetails
@onready var _trade: TradeWindow = %TradeWindow
@onready var _machine_panels: Array[MachinePanel] = [
	_craft_panel, _generator_panel, _producer_panel, _storage_panel]
@onready var _panels: Array[GamePanel] = [
	_craft_panel, _generator_panel, _producer_panel, _storage_panel, _trader_panel, _inventory_panel]


func _ready() -> void:
	_backdrop.clicked.connect(close_all)
	for panel: GamePanel in _panels:
		panel.closed.connect(_update_open)
		panel.items_taken.connect(_on_items_taken)
	for panel: MachinePanel in _machine_panels:
		panel.move_requested.connect(_on_move_requested)
		panel.tube_requested.connect(_on_tube_requested)
	_storage_panel.store_all_pressed.connect(_on_store_all_pressed)
	_inventory_panel.selection_changed.connect(_show_details)
	_inventory_panel.move_requested.connect(_on_stack_move_requested)
	_backdrop.hide()


func _process(_delta: float) -> void:
	if _details.visible:
		_place_details()


func bind(simulation: Simulation, new_carrier: Node3D) -> void:
	_simulation = simulation
	carrier = new_carrier
	_inventory_panel.bind(simulation)
	_crafting_bar.bind(simulation)
	_details.bind(simulation)
	_trade.bind(simulation)
	_simulation.hand.delivered.connect(_on_hand_delivered)


## Before the UI, because an open tooltip would use up Esc only to hide itself.
## While dragging, Esc still only stops the drag.
func _input(event: InputEvent) -> void:
	if _was_open and event.is_action_pressed(&"ui_cancel") and not get_viewport().gui_is_dragging():
		get_viewport().set_input_as_handled()
		close_all()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_inventory"):
		get_viewport().set_input_as_handled()
		toggle_inventory()


func is_open() -> bool:
	return _was_open


func is_inventory_open() -> bool:
	return _inventory_panel.visible


## Does nothing for machines without a panel.
func open_machine(machine: SimMachine, view: MachineView) -> void:
	_machine = machine
	if machine is AssemblerSim:
		_craft_panel.open(_simulation, machine as AssemblerSim, view)
	elif machine is GeneratorSim:
		_generator_panel.open(_simulation, machine as GeneratorSim, view)
	elif machine is ProducerSim:
		_producer_panel.open(_simulation, machine as ProducerSim, view)
	elif machine is StorageSim:
		_storage_panel.open(_simulation, machine as StorageSim)
		# It can only be filled from there.
		_show_inventory()
	_update_open()


## Shows items popping out of a machine and going to the inventory.
func show_collected(item: ItemDef, amount: int, from: Vector3) -> void:
	_flights.burst(item, amount, get_viewport().get_camera_3d().unproject_position(from),
			_inventory_position(item), _on_item_arrived.bind(item))


## Opens or closes the trade window. It takes the place of a machine's panel.
func toggle_trader() -> void:
	if _trade.is_open():
		_trade.close()
	elif _simulation.trader.phase != TraderSim.Phase.NOT_STARTED:
		for panel: MachinePanel in _machine_panels:
			panel.close()
		_trade.open()
		_update_open()


func close_all() -> void:
	for panel: GamePanel in _panels:
		panel.close()


func _show_details() -> void:
	_details.show_item(_inventory_panel.selected_item, _inventory_panel.selected_slot)
	if _details.visible:
		_place_details()


func _place_details() -> void:
	_details.place_beside(
			_inventory_panel.get_global_rect(), _inventory_panel.selected_row_y())


func _on_hand_delivered(item_id: StringName, _count: int) -> void:
	if _inventory_panel.visible:
		_inventory_panel.bump(item_id)


func _on_move_requested() -> void:
	close_all()
	move_requested.emit(_machine)


func _on_tube_requested(item: ItemDef) -> void:
	close_all()
	tube_requested.emit(_machine, item)


## From the inventory into the open machine. The trade window moves its own.
func _on_stack_move_requested(stack: StackDrag, choice: MoveAmount.Choice) -> void:
	if _trade.is_open() or _machine == null:
		return
	var item: ItemDef = _simulation.config.find_item(stack.item_id)
	var amount: int = MoveAmount.of(
			choice, _simulation.inventory.slot(stack.slot_index).count(item.id))
	if _machine is StorageSim:
		_store(item, stack.slot_index, amount)
		return
	var from: Vector2 = _inventory_panel.slot_rect(stack.slot_index).get_center()
	var moved: int = _simulation.deposit(_machine, item.id, stack.slot_index, amount)
	if moved > 0:
		_taken_pop.pop(moved)
		_flights.fly(item, moved, from, _craft_panel.position_of(item.id))


func _on_store_all_pressed() -> void:
	for i: int in _simulation.inventory.slot_count():
		var stack: InventorySlot = _simulation.inventory.slot(i)
		if not stack.is_empty():
			_store(_simulation.config.find_item(stack.item_id), i, stack.amount)


func _store(item: ItemDef, slot_index: int, amount: int) -> void:
	var moved: int = _simulation.move_between(_simulation.inventory, slot_index,
			(_machine as StorageSim).contents, amount)
	if moved > 0:
		_taken_pop.pop(moved)
		_flights.fly(item, moved, _inventory_panel.slot_rect(slot_index).get_center(),
				_storage_panel.position_of(item.id))


func _on_items_taken(item: ItemDef, amount: int, from: Vector2) -> void:
	_taken_pop.pop(amount)
	_flights.fly(item, amount, from, _inventory_position(item))


func _on_item_arrived(item: ItemDef) -> void:
	if _inventory_panel.visible:
		_inventory_panel.bump(item.id)


## Its slot, or whoever carries the inventory while the panel is closed.
func _inventory_position(item: ItemDef) -> Vector2:
	if _inventory_panel.visible:
		return _inventory_panel.position_of(item.id)
	return get_viewport().get_camera_3d().unproject_position(
			carrier.global_position + Vector3.UP)


func toggle_inventory() -> void:
	if _trade.is_open():
		_trade.close()
	elif _inventory_panel.visible:
		_inventory_panel.close()
	else:
		_show_inventory()
		_update_open()


func _show_inventory() -> void:
	if not _inventory_panel.visible:
		_inventory_panel.show()
		UiMotion.pop_in(_inventory_panel)


func _update_open() -> void:
	var is_machine_open: bool = _machine_panels.any(
			func(panel: MachinePanel) -> bool: return panel.visible)
	var mode: InventoryPanel.Mode = InventoryPanel.Mode.ALONE
	if _trade.is_open():
		mode = InventoryPanel.Mode.TRADING
	elif is_machine_open:
		mode = InventoryPanel.Mode.BESIDE_MACHINE
	_crafting_bar.is_covered = _trade.is_open()
	if _bag.visible != _inventory_panel.visible:
		_bag.visible = _inventory_panel.visible
		inventory_toggled.emit(_bag.visible)
	_bag.custom_minimum_size.y = _BAG_HEIGHT if mode == InventoryPanel.Mode.ALONE \
			else _BAG_HEIGHT_BESIDE_MACHINE
	_inventory_panel.mode = mode
	var is_any_open: bool = _panels.any(func(panel: GamePanel) -> bool: return panel.visible)
	if is_any_open != _was_open:
		_was_open = is_any_open
		_backdrop.visible = is_any_open
		open_changed.emit(is_any_open)
	_update_lift()


func _update_lift() -> void:
	var lift: float = 0.0
	# Beside a machine panel, the inventory is lower and needs no more than it.
	for panel: GamePanel in [_inventory_panel, _craft_panel, _generator_panel, _producer_panel,
			_storage_panel, _trader_panel]:
		if panel.visible:
			lift = panel.view_lift
	if lift != _lift:
		_lift = lift
		lift_changed.emit(lift)
