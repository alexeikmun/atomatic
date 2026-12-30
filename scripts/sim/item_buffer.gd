class_name ItemBuffer
extends RefCounted
## Holds items by ID, up to a limit.

signal changed

enum Limit {
	PER_ITEM,  ## Each item has its own capacity.
	TOTAL,  ## All items share the capacity.
}

var capacity: int
var _limit: Limit
var _counts: Dictionary[StringName, int] = {}


func _init(new_capacity: int, limit: Limit) -> void:
	capacity = new_capacity
	_limit = limit


func count(item_id: StringName) -> int:
	return _counts.get(item_id, 0)


func total() -> int:
	var sum: int = 0
	for amount: int in _counts.values():
		sum += amount
	return sum


func free_space(item_id: StringName) -> int:
	var used: int = count(item_id) if _limit == Limit.PER_ITEM else total()
	return maxi(0, capacity - used)


func item_ids() -> Array[StringName]:
	return _counts.keys()


## Adds what fits and returns how many were added.
func add(item_id: StringName, amount: int = 1) -> int:
	var added: int = clampi(amount, 0, free_space(item_id))
	if added > 0:
		_counts[item_id] = count(item_id) + added
		changed.emit()
	return added


## Removes the full amount, or nothing if there is not enough.
func remove(item_id: StringName, amount: int = 1) -> bool:
	if amount <= 0 or count(item_id) < amount:
		return false
	_counts[item_id] -= amount
	if _counts[item_id] == 0:
		_counts.erase(item_id)
	changed.emit()
	return true


## Moves as much as fits into another buffer and returns how many moved.
func move_all_to(target: ItemBuffer) -> int:
	var moved: int = 0
	for item_id: StringName in item_ids():
		var accepted: int = target.add(item_id, count(item_id))
		if accepted > 0:
			remove(item_id, accepted)
			moved += accepted
	return moved


func save_state() -> Dictionary:
	var data: Dictionary = {}
	for item_id: StringName in _counts:
		data[String(item_id)] = _counts[item_id]
	return data


## Replaces the contents. Unknown items are dropped and limits still apply.
func load_state(data: Dictionary, config: GameConfig) -> void:
	_counts.clear()
	for item: ItemDef in config.items:
		add(item.id, SaveReader.get_int(data, String(item.id)))
	changed.emit()
