class_name ItemBuffer
extends ItemContainer
## A machine's storage. Either each item has its own capacity, or all items
## share one.

## True if all items share one capacity.
var is_shared: bool = false
## Added to the capacity by research.
var extra_capacity: int = 0:
	set(value):
		if value != extra_capacity:
			extra_capacity = value
			changed.emit()
var _shared_capacity: int = 0
## If not empty, nothing else can be stored.
var _accepted: Array[StringName] = []
var _capacities: Dictionary[StringName, int] = {}
var _counts: Dictionary[StringName, int] = {}
## Space held for items that are on their way here.
var _reserved: Dictionary[StringName, int] = {}


## Accepts only the listed items, each up to its own amount.
static func with_limits(limits: Array[ItemAmount]) -> ItemBuffer:
	var buffer: ItemBuffer = ItemBuffer.new()
	for limit: ItemAmount in limits:
		buffer._capacities[limit.item.id] = limit.count
	return buffer


## Accepts any item, up to a common total.
static func with_shared_limit(new_capacity: int) -> ItemBuffer:
	var buffer: ItemBuffer = ItemBuffer.new()
	buffer.is_shared = true
	buffer._shared_capacity = new_capacity
	return buffer


func only_accept(items: Array[ItemDef]) -> void:
	_accepted.clear()
	for item: ItemDef in items:
		_accepted.append(item.id)


## The most of an item that could ever be stored.
func capacity(item_id: StringName = &"") -> int:
	if is_shared:
		return _shared_capacity + extra_capacity
	return _capacities[item_id] + extra_capacity if _capacities.has(item_id) else 0


func count(item_id: StringName) -> int:
	return _counts.get(item_id, 0)


func free_space(item_id: StringName) -> int:
	if not _accepted.is_empty() and not _accepted.has(item_id):
		return 0
	var used: int = count(item_id) + _reserved.get(item_id, 0)
	if is_shared:
		used = total()
		for amount: int in _reserved.values():
			used += amount
	return maxi(0, capacity(item_id) - used)


func item_ids() -> Array[StringName]:
	return _counts.keys()


## Holds a place for one item that will arrive later. False if there is none.
func reserve(item_id: StringName) -> bool:
	if free_space(item_id) <= 0:
		return false
	_reserved[item_id] = _reserved.get(item_id, 0) + 1
	return true


## Stores an item in the place held for it.
func add_reserved(item_id: StringName) -> void:
	_reserved[item_id] -= 1
	if _reserved[item_id] == 0:
		_reserved.erase(item_id)
	_put(item_id, 1)
	changed.emit()


func save_state() -> Dictionary:
	var data: Dictionary = {}
	for item_id: StringName in _counts:
		data[String(item_id)] = _counts[item_id]
	return data


## Replaces the contents. Unknown items are dropped and limits still apply.
func load_state(data: Dictionary, config: GameConfig) -> void:
	_counts.clear()
	_reserved.clear()
	for item: ItemDef in config.items:
		var amount: int = SaveReader.get_int(data, String(item.id))
		amount = clampi(amount, 0, free_space(item.id))
		if amount > 0:
			_put(item.id, amount)
	changed.emit()


func _put(item_id: StringName, amount: int) -> void:
	_counts[item_id] = count(item_id) + amount


func _take(item_id: StringName, amount: int) -> void:
	_counts[item_id] -= amount
	if _counts[item_id] == 0:
		_counts.erase(item_id)
