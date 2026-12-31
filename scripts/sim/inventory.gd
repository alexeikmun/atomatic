class_name Inventory
extends ItemContainer
## Stacks in a fixed row of slots: what the alien carries, or what is in a
## storage.

var _config: GameConfig
var _slots: Array[InventorySlot] = []


func _init(config: GameConfig, new_slot_count: int) -> void:
	_config = config
	expand_to(new_slot_count)


func copy() -> ItemContainer:
	var other: Inventory = Inventory.new(_config, slot_count())
	other.load_state(save_state())
	return other


## Adds empty slots until there are this many. Never removes any.
func expand_to(new_count: int) -> void:
	if new_count <= _slots.size():
		return
	while _slots.size() < new_count:
		var new_slot: InventorySlot = InventorySlot.new(_config)
		new_slot.changed.connect(changed.emit)
		_slots.append(new_slot)
	changed.emit()


func slot_count() -> int:
	return _slots.size()


## Null if there is no such slot.
func slot(index: int) -> InventorySlot:
	return _slots[index] if index >= 0 and index < _slots.size() else null


func count(item_id: StringName) -> int:
	var sum: int = 0
	for entry: InventorySlot in _slots:
		sum += entry.count(item_id)
	return sum


func free_space(item_id: StringName) -> int:
	var sum: int = 0
	for entry: InventorySlot in _slots:
		sum += entry.free_space(item_id)
	return sum


func item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: InventorySlot in _slots:
		if not entry.is_empty() and not ids.has(entry.item_id):
			ids.append(entry.item_id)
	return ids


## Drops one stack on another: moves it, merges what fits, or swaps the two.
func move_stack(from_index: int, to_index: int) -> void:
	drop_stack(slot(from_index), slot(to_index))


## The same between any two slots, also of different inventories.
static func drop_stack(from: InventorySlot, to: InventorySlot) -> void:
	if from == null or to == null or from == to or from.is_empty():
		return
	if to.is_empty() or to.item_id == from.item_id:
		ItemContainer.move(from, to, from.item_id)
	else:
		from.swap_with(to)


## One entry per slot, so stacks come back in the same place.
func save_state() -> Array[Dictionary]:
	var data: Array[Dictionary] = []
	for entry: InventorySlot in _slots:
		data.append({} if entry.is_empty()
				else {"item": String(entry.item_id), "count": entry.amount})
	return data


## Replaces the contents. Unknown items are dropped and limits still apply.
func load_state(data: Array[Dictionary]) -> void:
	expand_to(data.size())
	for i: int in _slots.size():
		var entry: InventorySlot = _slots[i]
		if not entry.is_empty():
			entry._take(entry.item_id, entry.amount)
		if i < data.size():
			var item_id: StringName = StringName(SaveReader.get_text(data[i], "item"))
			var amount: int = clampi(
					SaveReader.get_int(data[i], "count"), 0, entry.free_space(item_id))
			if amount > 0:
				entry._put(item_id, amount)
	changed.emit()


## Existing stacks fill up first, then empty slots.
func _put(item_id: StringName, amount: int) -> void:
	for only_existing: bool in [true, false]:
		for entry: InventorySlot in _slots:
			if amount == 0:
				return
			if only_existing and entry.is_empty():
				continue
			var added: int = mini(amount, entry.free_space(item_id))
			if added > 0:
				entry._put(item_id, added)
				amount -= added


## Takes from the last stacks first, so the first ones stay full.
func _take(item_id: StringName, amount: int) -> void:
	for i: int in range(_slots.size() - 1, -1, -1):
		var taken: int = mini(amount, _slots[i].count(item_id))
		if taken > 0:
			_slots[i]._take(item_id, taken)
			amount -= taken
