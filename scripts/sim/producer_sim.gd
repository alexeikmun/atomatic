class_name ProducerSim
extends SimMachine
## Makes one item at a steady pace until its storage is full.

signal item_produced(item_id: StringName)

var definition: ProducerDef
var storage: ItemBuffer
var _interval_ticks: int
var _ticks_left: int


func _init(new_definition: ProducerDef, ticks_per_second: int) -> void:
	super(new_definition, ticks_per_second)
	definition = new_definition
	storage = ItemBuffer.with_limits(definition.storage)
	_interval_ticks = maxi(1, _to_ticks(definition.interval))
	_ticks_left = _interval_ticks


func tick() -> void:
	_ticks_left -= 1
	if _ticks_left > 0:
		return
	_ticks_left = _interval_ticks
	if storage.add(definition.item.id) > 0:
		item_produced.emit(definition.item.id)


func spawn_progress() -> float:
	return 1.0 - float(_ticks_left) / _interval_ticks


func spawn_progress_per_tick() -> float:
	return 1.0 / _interval_ticks


func is_full() -> bool:
	return storage.free_space(definition.item.id) == 0


func output_storage() -> ItemBuffer:
	return storage


func output_items() -> Array[ItemDef]:
	return [definition.item]


func save_state() -> Dictionary:
	return {"ticks_left": _ticks_left, "storage": storage.save_state()}


func load_state(data: Dictionary, config: GameConfig) -> void:
	_ticks_left = clampi(
			SaveReader.get_int(data, "ticks_left", _interval_ticks), 1, _interval_ticks)
	storage.load_state(SaveReader.get_dictionary(data, "storage"), config)
