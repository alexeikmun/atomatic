class_name StoragePanel
extends MachinePanel
## The slots of a storage. Stacks can be dragged inside it, and to and from the
## inventory.

## Everything in the inventory should go in.
signal store_all_pressed

@export var slot_scene: PackedScene
@export var chip_scene: PackedScene

var _simulation: Simulation
var _storage: StorageSim
var _slots: Array[ItemSlot] = []
## One for each item in the game.
var _chips: Array[TubeChip] = []
var _refresh_queued: bool = false

@onready var _title: Label = %Title
@onready var _icon: TextureRect = %Icon
@onready var _grid: GridContainer = %Grid
@onready var _used: Label = %Used
@onready var _tubes: Control = %Tubes
@onready var _chip_box: Control = %Chips
@onready var _store_all: Button = %StoreAllButton
@onready var _take_all: Button = %TakeAllButton


func _ready() -> void:
	super()
	_store_all.pressed.connect(store_all_pressed.emit)
	_take_all.pressed.connect(_on_take_all_pressed)


func open(simulation: Simulation, storage: StorageSim) -> void:
	if _storage != null:
		_storage.contents.changed.disconnect(_queue_refresh)
		_simulation.inventory.changed.disconnect(_queue_refresh)
		_simulation.link_added.disconnect(_on_link_changed)
		_simulation.link_closed.disconnect(_on_link_changed)
	_simulation = simulation
	_storage = storage
	_storage.contents.changed.connect(_queue_refresh)
	_simulation.inventory.changed.connect(_queue_refresh)
	_simulation.link_added.connect(_on_link_changed)
	_simulation.link_closed.connect(_on_link_changed)
	_title.text = storage.definition.name_key
	_icon.texture = storage.definition.icon
	_refresh()
	show()
	UiMotion.pop_in(self)


## Where an item is on screen: its last stack, or the middle of the panel.
func position_of(item_id: StringName) -> Vector2:
	for i: int in range(_storage.contents.slot_count() - 1, -1, -1):
		if _storage.contents.slot(i).item_id == item_id:
			return _slots[i].get_global_rect().get_center()
	return get_global_rect().get_center()


## Anywhere on the panel works for stacks from the inventory.
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var drag: StackDrag = data as StackDrag
	return drag != null and drag.machine == null \
			and _storage.contents.free_space(drag.item_id) > 0


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_simulation.move_between(
			_simulation.inventory, (data as StackDrag).slot_index, _storage.contents)


func _can_receive(drag: StackDrag) -> bool:
	return drag.machine == null or drag.machine == _storage


func _receive(drag: StackDrag, slot_index: int) -> void:
	var source: Inventory = _simulation.inventory if drag.machine == null else _storage.contents
	Inventory.drop_stack(source.slot(drag.slot_index), _storage.contents.slot(slot_index))


func _on_slot_move_requested(choice: MoveAmount.Choice, index: int) -> void:
	_take(index, choice)


func _on_take_all_pressed() -> void:
	for i: int in _storage.contents.slot_count():
		_take(i, MoveAmount.Choice.ALL)


func _take(index: int, choice: MoveAmount.Choice) -> void:
	var stack: InventorySlot = _storage.contents.slot(index)
	var item: ItemDef = _simulation.config.find_item(stack.item_id)
	var taken: int = _simulation.move_between(_storage.contents, index, _simulation.inventory,
			MoveAmount.of(choice, stack.amount))
	if taken > 0:
		items_taken.emit(item, taken, _slots[index].get_global_rect().get_center())


func _on_link_changed(_link: LinkSim) -> void:
	_queue_refresh()


## Removes the tube, or asks for the machine where a new one should end.
func _on_chip_pressed(item: ItemDef) -> void:
	var link: LinkSim = _simulation.output_link(_storage, item.id)
	if link != null:
		_simulation.remove_link(link)
	else:
		tube_requested.emit(item)


## Shows what is inside and could go somewhere, and what already has a tube.
func _refresh_tubes() -> void:
	_tubes.hide()
	for i: int in _simulation.config.items.size():
		var item: ItemDef = _simulation.config.items[i]
		if i == _chips.size():
			var chip: TubeChip = chip_scene.instantiate() as TubeChip
			_chip_box.add_child(chip)
			chip.pressed.connect(_on_chip_pressed.bind(item))
			_chips.append(chip)
		var has_tube: bool = _simulation.is_output_connected(_storage, item.id)
		_chips[i].visible = has_tube or (_storage.contents.count(item.id) > 0
				and not _simulation.link_targets(_storage, item.id).is_empty())
		_chips[i].show_item(item, has_tube)
		if _chips[i].visible:
			_tubes.show()


## Moving everything changes many slots, so update once per frame.
func _queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	_refresh_tubes()
	var contents: Inventory = _storage.contents
	while _slots.size() < contents.slot_count():
		_add_slot()
	var used: int = 0
	var can_take: bool = false
	for i: int in _slots.size():
		_slots[i].visible = i < contents.slot_count()
		if not _slots[i].visible:
			continue
		var stack: InventorySlot = contents.slot(i)
		if stack.is_empty():
			_slots[i].show_item(null, "")
			_slots[i].drag = null
			continue
		var item: ItemDef = _simulation.config.find_item(stack.item_id)
		_slots[i].show_item(item, str(stack.amount), false, stack.amount >= item.max_stack)
		_slots[i].tooltip_text = "%s\n%s" % [tr(item.name_key), tr(&"SLOT_KEYS")]
		_slots[i].drag = StackDrag.from_storage(item.id, _storage, i)
		used += 1
		can_take = can_take or _simulation.inventory.free_space(item.id) > 0
	_used.text = tr(&"STORAGE_SLOTS").format({"count": used, "capacity": contents.slot_count()})
	_take_all.disabled = not can_take
	_store_all.disabled = not _simulation.inventory.item_ids().any(
			func(item_id: StringName) -> bool: return contents.free_space(item_id) > 0)


func _add_slot() -> void:
	var slot: ItemSlot = slot_scene.instantiate() as ItemSlot
	_grid.add_child(slot)
	slot.accepts = _can_receive
	slot.stack_dropped.connect(_receive.bind(_slots.size()))
	slot.move_requested.connect(_on_slot_move_requested.bind(_slots.size()))
	_slots.append(slot)
