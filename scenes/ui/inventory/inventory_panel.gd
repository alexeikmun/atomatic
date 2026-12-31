class_name InventoryPanel
extends GamePanel
## The alien's inventory. Stacks can be dragged inside it and to machines, and
## one can be selected to see its details.

## Another item or stack is selected, or none.
signal selection_changed
## While trading, a stack was clicked. Null if the slot is empty.
signal stack_picked(stack: StackDrag)
## Part of a stack should go to the other open panel.
signal move_requested(stack: StackDrag, choice: MoveAmount.Choice)
## A stack dropped here did not fit completely.
signal left_behind(count: int)
signal load_all_pressed

enum Mode {
	ALONE,  ## A stack can be selected to see its details.
	BESIDE_MACHINE,
	TRADING,  ## Shows prices and what the trader does not buy.
}

@export var slot_scene: PackedScene
@export var locked_icon: Texture2D

## Null if nothing is selected. It stays selected after running out.
var selected_item: ItemDef = null
## Where the selected item is, or was last.
var selected_slot: int = -1
var mode: Mode = Mode.ALONE:
	set(value):
		if value == mode:
			return
		mode = value
		if mode != Mode.ALONE:
			clear_selection()
		picked_slot = -1
		_footer.visible = mode == Mode.TRADING
		_refresh()
## The slot whose stack is being traded, or -1.
var picked_slot: int = -1:
	set(value):
		picked_slot = value
		_show_selection()

var _simulation: Simulation
var _slots: Array[ItemSlot] = []
var _refresh_queued: bool = false

@onready var _grid: GridContainer = %Grid
@onready var _footer: Control = %TradeFooter
@onready var _load_all: Button = %LoadAllButton
@onready var _body: Control = $Body


func _ready() -> void:
	super()
	_footer.hide()
	_load_all.pressed.connect(load_all_pressed.emit)


func bind(simulation: Simulation) -> void:
	_simulation = simulation
	_simulation.inventory.changed.connect(_queue_refresh)
	_simulation.trader.locks_changed.connect(_queue_refresh)
	_simulation.trader.arrived.connect(_queue_refresh)
	_simulation.trader.left.connect(func(_sale: TraderSale) -> void: _queue_refresh())
	_refresh()


func close() -> void:
	clear_selection()
	super()


func clear_selection() -> void:
	_select(null, -1)


## What the content needs, whatever height the panel was given.
func content_height() -> float:
	return _body.get_combined_minimum_size().y


## Where a slot is on screen.
func slot_rect(index: int) -> Rect2:
	return _slots[index].get_global_rect()


## The middle of the selected slot's row on screen.
func selected_row_y() -> float:
	return _slots[selected_slot].get_global_rect().get_center().y


## Where an item is on screen: its last stack, or the middle of the panel.
func position_of(item_id: StringName) -> Vector2:
	return _place_of(item_id).get_global_rect().get_center()


## Shows that some of this item just arrived.
func bump(item_id: StringName) -> void:
	UiMotion.bump(_place_of(item_id))


func _place_of(item_id: StringName) -> Control:
	for i: int in range(_slots.size() - 1, -1, -1):
		if _simulation.inventory.slot(i).item_id == item_id:
			return _slots[i]
	return self


## Anywhere on the panel works for items coming from a machine.
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var drag: StackDrag = data as StackDrag
	return drag != null and drag.machine != null \
			and _simulation.inventory.free_space(drag.item_id) > 0


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_receive(data as StackDrag, -1)


func _can_receive(drag: StackDrag) -> bool:
	# Between slots, two stacks can also swap.
	return drag.machine == null or drag.machine is StorageSim \
			or _simulation.inventory.free_space(drag.item_id) > 0


func _receive(drag: StackDrag, slot_index: int) -> void:
	if drag.machine == null:
		_simulation.inventory.move_stack(drag.slot_index, slot_index)
		_follow(drag.slot_index, slot_index)
		_follow(slot_index, drag.slot_index)
		return
	if drag.machine is StorageSim:
		_receive_from_storage((drag.machine as StorageSim).contents, drag.slot_index, slot_index)
		return
	var storage: ItemBuffer = drag.machine.input_storage() if drag.is_input \
			else drag.machine.output_storage()
	if drag.is_input:
		_simulation.take_back(drag.machine, drag.item_id, slot_index)
	else:
		_simulation.take(drag.machine, drag.item_id, slot_index)
	if storage.count(drag.item_id) > 0:
		left_behind.emit(storage.count(drag.item_id))


func _receive_from_storage(contents: Inventory, from_index: int, to_index: int) -> void:
	if to_index < 0:
		_simulation.move_between(contents, from_index, _simulation.inventory)
	else:
		Inventory.drop_stack(contents.slot(from_index), _simulation.inventory.slot(to_index))


## The selection goes where its stack went.
func _follow(from_index: int, to_index: int) -> void:
	if selected_slot == from_index and not _holds_selected(from_index) \
			and _holds_selected(to_index):
		_select(selected_item, to_index)


func _on_slot_clicked(index: int) -> void:
	if mode == Mode.TRADING:
		stack_picked.emit(_slots[index].drag)
	elif mode == Mode.ALONE:
		var item: ItemDef = _simulation.config.find_item(_simulation.inventory.slot(index).item_id)
		_select(item, -1 if item == null else index)


## Without another panel there is nowhere to move it, so it is a normal click.
func _on_slot_move_requested(choice: MoveAmount.Choice, index: int) -> void:
	if mode == Mode.ALONE:
		_on_slot_clicked(index)
	elif _slots[index].drag != null:
		move_requested.emit(_slots[index].drag, choice)


func _select(item: ItemDef, slot_index: int) -> void:
	if item == selected_item and slot_index == selected_slot:
		return
	selected_item = item
	selected_slot = slot_index
	_show_selection()
	selection_changed.emit()


func _holds_selected(index: int) -> bool:
	return selected_item != null \
			and _simulation.inventory.slot(index).item_id == selected_item.id


func _show_selection() -> void:
	for i: int in _slots.size():
		_slots[i].is_selected = i == picked_slot \
				or (i == selected_slot and _holds_selected(i))


func _queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	var inventory: Inventory = _simulation.inventory
	while _slots.size() < inventory.slot_count():
		_add_slot()
	for i: int in _slots.size():
		var stack: InventorySlot = inventory.slot(i)
		if stack.is_empty():
			_slots[i].show_item(null, "")
			_slots[i].drag = null
			_show_trade(_slots[i], null)
			continue
		var item: ItemDef = _simulation.config.find_item(stack.item_id)
		_slots[i].show_item(item, str(stack.amount), false, stack.amount >= item.max_stack)
		_slots[i].drag = StackDrag.from_slot(stack.item_id, i)
		if mode == Mode.BESIDE_MACHINE:
			_slots[i].tooltip_text = "%s\n%s" % [tr(item.name_key), tr(&"SLOT_KEYS")]
		_show_trade(_slots[i], item)
	if selected_item != null and not _holds_selected(selected_slot):
		# This stack is gone, but there may be another one.
		for i: int in range(_slots.size() - 1, -1, -1):
			if _holds_selected(i):
				_select(selected_item, i)
				break
	_show_selection()
	_refresh_load_all()


## Null for an empty slot.
func _show_trade(slot: ItemSlot, item: ItemDef) -> void:
	if mode != Mode.TRADING:
		slot.hide_trade()
		return
	TradeText.mark_slot(slot, item, _simulation.trader)
	slot.show_lock(item != null and _simulation.trader.is_locked(item.id), false, locked_icon)


func _refresh_load_all() -> void:
	if mode != Mode.TRADING:
		return
	var trader: TraderSim = _simulation.trader
	var has_any: bool = trader.items_to_sell().any(func(item: ItemDef) -> bool:
			return _simulation.inventory.count(item.id) > 0)
	_load_all.disabled = not trader.is_docked() or not has_any
	_load_all.tooltip_text = ""
	if not trader.is_docked():
		_load_all.tooltip_text = tr(&"TRADER_NOT_HERE")
	elif not has_any:
		_load_all.tooltip_text = tr(&"LOAD_ALL_NOTHING")


func _add_slot() -> void:
	var slot: ItemSlot = slot_scene.instantiate() as ItemSlot
	_grid.add_child(slot)
	slot.accepts = _can_receive
	slot.stack_dropped.connect(_receive.bind(_slots.size()))
	slot.clicked.connect(_on_slot_clicked.bind(_slots.size()))
	slot.move_requested.connect(_on_slot_move_requested.bind(_slots.size()))
	_slots.append(slot)
