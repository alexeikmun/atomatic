class_name StorageSection
extends VBoxContainer
## Shows a machine's input or output with buttons to move items by hand.
## Works for any machine.

## Items went to the inventory. The position is where they were on screen.
signal items_taken(item: ItemDef, amount: int, from: Vector2)

enum Kind {
	OUTPUT,  ## Buttons take items.
	INPUT,  ## Buttons deposit items.
}

@export var kind: Kind = Kind.OUTPUT
## May contain {count} and {capacity}.
@export var title_key: StringName
@export var row_scene: PackedScene
@export var title_icon: Texture2D
@export var row_icon: Texture2D
@export var all_icon: Texture2D
## Whether one button moves every item at once.
@export var has_all_button: bool = true

## If set, it comes first, and other items only show while some are stored.
var main_item: ItemDef:
	set(value):
		if value != main_item:
			main_item = value
			_queue_refresh()

var _simulation: Simulation
var _machine: SimMachine
var _storage: ItemBuffer
var _items: Array[ItemDef] = []
var _rows: Array[StorageRow] = []
var _refresh_queued: bool = false

@onready var _title_icon: TextureRect = %TitleIcon
@onready var _title: Label = %Title
@onready var _row_box: VBoxContainer = %Rows
@onready var _all_button: Button = %AllButton


func _ready() -> void:
	_all_button.text = "STORAGE_TAKE_ALL" if kind == Kind.OUTPUT else "STORAGE_DEPOSIT_ALL"
	_all_button.icon = all_icon
	_all_button.visible = has_all_button
	_title_icon.texture = title_icon
	_all_button.pressed.connect(_on_all_pressed)


func show_machine(simulation: Simulation, machine: SimMachine) -> void:
	if machine != _machine:
		_disconnect_machine()
		_simulation = simulation
		_machine = machine
		_connect_machine()
	_refresh()


func _connect_machine() -> void:
	_storage = _machine.output_storage() if kind == Kind.OUTPUT else _machine.input_storage()
	_items = _machine.output_items() if kind == Kind.OUTPUT else _machine.input_items()
	_storage.changed.connect(_queue_refresh)
	_simulation.inventory.changed.connect(_queue_refresh)
	_simulation.network.link_added.connect(_on_link_changed)
	_simulation.network.link_removed.connect(_on_link_changed)
	for item: ItemDef in _items:
		var row: StorageRow = row_scene.instantiate() as StorageRow
		_row_box.add_child(row)
		row.move_icon = row_icon
		row.move_requested.connect(_on_row_pressed.bind(row, item))
		row.slot.move_requested.connect(_on_slot_clicked.bind(row, item))
		row.disconnect_requested.connect(_on_disconnect_requested.bind(item))
		_rows.append(row)


func _disconnect_machine() -> void:
	if _machine == null:
		return
	_storage.changed.disconnect(_queue_refresh)
	_simulation.inventory.changed.disconnect(_queue_refresh)
	_simulation.network.link_added.disconnect(_on_link_changed)
	_simulation.network.link_removed.disconnect(_on_link_changed)
	for row: StorageRow in _rows:
		row.queue_free()
	_rows.clear()


func _on_row_pressed(choice: MoveAmount.Choice, row: StorageRow, item: ItemDef) -> void:
	if kind == Kind.OUTPUT:
		_take(row, item, choice)
	else:
		_simulation.deposit(_machine, item.id, -1,
				MoveAmount.of(choice, _simulation.inventory.count(item.id)))


## The shortcuts on a slot take from it, also from an input.
func _on_slot_clicked(choice: MoveAmount.Choice, row: StorageRow, item: ItemDef) -> void:
	_take(row, item, choice)


## Where an item is on screen.
func position_of(item_id: StringName) -> Vector2:
	for i: int in _rows.size():
		if _items[i].id == item_id:
			return _rows[i].slot.get_global_rect().get_center()
	return get_global_rect().get_center()


func _on_all_pressed() -> void:
	if kind == Kind.OUTPUT:
		_take_all()
	else:
		_simulation.deposit_all(_machine)


func _take_all() -> void:
	for i: int in _rows.size():
		_take(_rows[i], _items[i], MoveAmount.Choice.ALL)


func _take(row: StorageRow, item: ItemDef, choice: MoveAmount.Choice) -> void:
	var amount: int = MoveAmount.of(choice, _storage.count(item.id))
	var taken: int = 0
	if kind == Kind.OUTPUT:
		taken = _simulation.take(_machine, item.id, -1, amount)
	else:
		taken = _simulation.take_back(_machine, item.id, -1, amount)
	if taken > 0:
		items_taken.emit(item, taken, row.slot.get_global_rect().get_center())


func _on_disconnect_requested(item: ItemDef) -> void:
	for link: LinkSim in _simulation.network.output_links(_machine, item.id):
		_simulation.network.remove(link)


func _on_link_changed(_link: LinkSim) -> void:
	_queue_refresh()


## Moving many items changes several things, so update once per frame.
func _queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	if _machine == null:
		return
	_title.text = tr(title_key).format({
		"count": _storage.total(), "capacity": _storage.capacity(),
	})
	var can_move_any: bool = false
	for i: int in _rows.size():
		_refresh_row(_rows[i], _items[i])
		_rows[i].visible = main_item == null or _items[i] == main_item \
				or _storage.count(_items[i].id) > 0 \
				or (kind == Kind.OUTPUT and _simulation.is_output_connected(_machine, _items[i].id))
		if _items[i] == main_item:
			_row_box.move_child(_rows[i], 0)
		can_move_any = can_move_any \
				or not (_rows[i].button.disabled or _rows[i].is_connected_to_tube)
	_all_button.disabled = not can_move_any


func _refresh_row(row: StorageRow, item: ItemDef) -> void:
	var stored: int = _storage.count(item.id)
	var amount: String = str(stored)
	if not _storage.is_shared:
		amount = tr(&"COUNT_OF_CAPACITY").format({
			"count": stored, "capacity": _storage.capacity(item.id),
		})
	var is_full: bool = not _storage.is_shared and stored >= _storage.capacity(item.id)
	row.slot.show_item(item, amount, stored == 0, is_full)

	var has_tube: bool = kind == Kind.OUTPUT \
			and _simulation.is_output_connected(_machine, item.id)
	row.is_connected_to_tube = has_tube
	var can_drag: bool = stored > 0 and not has_tube
	row.slot.tooltip_text = "%s\n%s" % [tr(item.name_key), tr(&"SLOT_KEYS")]
	row.slot.drag = StackDrag.from_machine(item.id, _machine, kind == Kind.INPUT) \
			if can_drag else null

	var available: int = stored
	var space: int = _simulation.inventory.free_space(item.id)
	row.button.text = "STORAGE_TAKE"
	row.button.tooltip_text = "STORAGE_TAKE_TOOLTIP"
	if kind == Kind.INPUT:
		available = _simulation.inventory.count(item.id)
		space = _storage.free_space(item.id)
		row.button.text = "STORAGE_DEPOSIT"
		row.button.tooltip_text = "STORAGE_DEPOSIT_TOOLTIP"
	elif has_tube:
		row.button.text = "TUBE_DISCONNECT"
		row.button.tooltip_text = ""
	elif available > 0 and space == 0:
		row.button.text = "STORAGE_NO_SPACE"
	row.button.disabled = not has_tube and (available == 0 or space == 0)
