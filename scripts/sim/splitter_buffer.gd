class_name SplitterBuffer
extends ItemContainer
## What waits inside a Splitter, oldest first. A place is always kept for every
## kind of item it takes, so a kind that is stuck never stops the others.

var _places: int
var _items: Array[StringName] = []
## Kinds that at least one output takes.
var _accepted: Array[StringName] = []
## How many more of each kind there is room for after the outputs.
var _room_after: Dictionary[StringName, int] = {}


func _init(places: int) -> void:
	_places = places


## SplitterRoutes calls it whenever this may be different.
func set_accepted(accepted: Array[StringName], room_after: Dictionary[StringName, int]) -> void:
	_accepted = accepted
	_room_after = room_after


func copy() -> ItemContainer:
	var other: SplitterBuffer = SplitterBuffer.new(_places)
	other._items = _items.duplicate()
	other._accepted = _accepted.duplicate()
	other._room_after = _room_after.duplicate()
	return other


func accepts(item_id: StringName) -> bool:
	return _accepted.has(item_id)


func room_ahead(item_id: StringName) -> int:
	return free_space(item_id) + _room_after.get(item_id, 0)


func count(item_id: StringName) -> int:
	return _items.count(item_id)


## Items that no output takes any more do not use up places.
func free_space(item_id: StringName) -> int:
	if not accepts(item_id):
		return 0
	var free: int = maxi(_places, _accepted.size())
	for kind: StringName in _accepted:
		free -= maxi(count(kind), 0 if kind == item_id else 1)
	return maxi(free, 0 if _items.has(item_id) else 1)


func item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item_id: StringName in _items:
		if not ids.has(item_id):
			ids.append(item_id)
	return ids


## Each item inside, oldest first.
func all_items() -> Array[StringName]:
	return _items.duplicate()


## Kinds inside that no output takes any more.
func stray_ids() -> Array[StringName]:
	return item_ids().filter(func(item_id: StringName) -> bool: return not accepts(item_id))


## Keeps items that have nowhere else to go, also without a place for them.
func hold(items: Array[StringName]) -> void:
	if not items.is_empty():
		_items.append_array(items)
		changed.emit()


func clear() -> void:
	_items.clear()
	changed.emit()


func save_state() -> Array[String]:
	var data: Array[String] = []
	for item_id: StringName in _items:
		data.append(String(item_id))
	return data


func load_state(data: Array[String], config: GameConfig) -> void:
	_items.clear()
	for item_id: String in data:
		if config.find_item(StringName(item_id)) != null:
			_items.append(StringName(item_id))
	changed.emit()


func _put(item_id: StringName, amount: int) -> void:
	for i: int in amount:
		_items.append(item_id)


func _take(item_id: StringName, amount: int) -> void:
	for i: int in amount:
		_items.erase(item_id)
