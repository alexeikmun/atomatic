class_name InventoryPanel
extends GamePanel
## The alien's inventory. Stacks can be dragged inside it and to machines, and
## one can be selected to see its details.

## Another item or stack is selected, or none.
signal selection_changed

@export var slot_scene: PackedScene

## Null if nothing is selected. It stays selected after running out.
var selected_item: ItemDef = null
## Where the selected item is, or was last.
var selected_slot: int = -1
var can_select: bool = true:
	set(value):
		can_select = value
		if not can_select:
			clear_selection()

var _simulation: Simulation
var _slots: Array[ItemSlot] = []
var _refresh_queued: bool = false

@onready var _grid: GridContainer = %Grid


func bind(simulation: Simulation) -> void:
	_simulation = simulation
	_simulation.inventory.changed.connect(_queue_refresh)
	_refresh()


func close() -> void:
	clear_selection()
	super()


func clear_selection() -> void:
	_select(null, -1)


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
	return drag != null and drag.machine != null and _can_receive(drag)


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_receive(data as StackDrag, -1)


func _can_receive(drag: StackDrag) -> bool:
	return drag.machine == null or _simulation.inventory.free_space(drag.item_id) > 0


func _receive(drag: StackDrag, slot_index: int) -> void:
	if drag.machine == null:
		_simulation.inventory.move_stack(drag.slot_index, slot_index)
		_follow(drag.slot_index, slot_index)
		_follow(slot_index, drag.slot_index)
	elif drag.is_input:
		_simulation.take_back(drag.machine, drag.item_id, slot_index)
	else:
		_simulation.take(drag.machine, drag.item_id, slot_index)


## The selection goes where its stack went.
func _follow(from_index: int, to_index: int) -> void:
	if selected_slot == from_index and not _holds_selected(from_index) \
			and _holds_selected(to_index):
		_select(selected_item, to_index)


func _on_slot_clicked(index: int) -> void:
	if can_select:
		var item: ItemDef = _simulation.config.find_item(_simulation.inventory.slot(index).item_id)
		_select(item, -1 if item == null else index)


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
		_slots[i].is_selected = i == selected_slot and _holds_selected(i)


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
			continue
		var item: ItemDef = _simulation.config.find_item(stack.item_id)
		_slots[i].show_item(item, str(stack.amount), false, stack.amount >= item.max_stack)
		_slots[i].drag = StackDrag.from_slot(stack.item_id, i)
	if selected_item != null and not _holds_selected(selected_slot):
		# This stack is gone, but there may be another one.
		for i: int in range(_slots.size() - 1, -1, -1):
			if _holds_selected(i):
				_select(selected_item, i)
				break
	_show_selection()


func _add_slot() -> void:
	var slot: ItemSlot = slot_scene.instantiate() as ItemSlot
	_grid.add_child(slot)
	slot.accepts = _can_receive
	slot.stack_dropped.connect(_receive.bind(_slots.size()))
	slot.clicked.connect(_on_slot_clicked.bind(_slots.size()))
	_slots.append(slot)
