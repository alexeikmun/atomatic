class_name InventorySlot
extends ItemContainer
## One stack of a single item, or nothing.

## Empty if the slot is empty.
var item_id: StringName = &""
var amount: int = 0
var _config: GameConfig


func _init(config: GameConfig) -> void:
	_config = config


func is_empty() -> bool:
	return amount == 0


func count(wanted_id: StringName) -> int:
	return amount if wanted_id == item_id else 0


func free_space(wanted_id: StringName) -> int:
	var item: ItemDef = _config.find_item(wanted_id)
	if item == null or (not is_empty() and wanted_id != item_id):
		return 0
	return maxi(0, item.max_stack - amount)


func item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	if not is_empty():
		ids.append(item_id)
	return ids


func swap_with(other: InventorySlot) -> void:
	var other_id: StringName = other.item_id
	var other_amount: int = other.amount
	other.item_id = item_id
	other.amount = amount
	item_id = other_id
	amount = other_amount
	changed.emit()
	other.changed.emit()


func _put(new_id: StringName, added: int) -> void:
	item_id = new_id
	amount += added


func _take(_taken_id: StringName, taken: int) -> void:
	amount -= taken
	if amount == 0:
		item_id = &""
