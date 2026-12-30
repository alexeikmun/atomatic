class_name GeneratorSim
extends SimMachine
## Spawns up or down quarks into its own storage.

signal quark_spawned(item_id: StringName)
## The chosen quark had no room, so nothing was spawned.
signal spawn_skipped(item_id: StringName)
signal bias_changed
## blocked_items changed: storage filled up or has room again.
signal blocked_changed

const _EVEN_CHANCE: float = 0.5

var definition: GeneratorDef
var storage: ItemBuffer
var bias_level: int = 0
var up_chance: float = _EVEN_CHANCE
## Items that would be skipped because their storage is full.
var blocked_items: Array[StringName] = []
var _rng: RandomNumberGenerator
var _interval_ticks: int
var _ticks_left: int


func _init(
		new_definition: GeneratorDef, ticks_per_second: int, rng: RandomNumberGenerator
) -> void:
	super(new_definition, ticks_per_second)
	definition = new_definition
	storage = ItemBuffer.with_limits(definition.storage)
	storage.changed.connect(_update_blocked)
	_rng = rng
	_interval_ticks = maxi(1, _to_ticks(definition.spawn_interval))
	_ticks_left = _interval_ticks


func tick() -> void:
	_ticks_left -= 1
	if _ticks_left <= 0:
		_ticks_left = _interval_ticks
		_spawn()


func output_storage() -> ItemBuffer:
	return storage


func output_items() -> Array[ItemDef]:
	return [definition.up_item, definition.down_item]


## How far up_chance may move from 50% at the current level.
func bias_range() -> float:
	return minf(bias_level * definition.bias_range_per_level, _EVEN_CHANCE)


func set_bias_level(level: int) -> void:
	bias_level = clampi(level, 0, definition.max_bias_level)
	set_up_chance(up_chance)


## Sets the chance of an up quark, limited by the bias level.
func set_up_chance(chance: float) -> void:
	up_chance = clampf(chance, _EVEN_CHANCE - bias_range(), _EVEN_CHANCE + bias_range())
	bias_changed.emit()


func save_state() -> Dictionary:
	return {
		"ticks_left": _ticks_left,
		"bias_level": bias_level,
		"up_chance": up_chance,
		"storage": storage.save_state(),
	}


func load_state(data: Dictionary, config: GameConfig) -> void:
	_ticks_left = clampi(
			SaveReader.get_int(data, "ticks_left", _interval_ticks), 1, _interval_ticks)
	set_bias_level(SaveReader.get_int(data, "bias_level"))
	set_up_chance(SaveReader.get_float(data, "up_chance", _EVEN_CHANCE))
	storage.load_state(SaveReader.get_dictionary(data, "storage"), config)


func _spawn() -> void:
	# randf() can return exactly 1.0, which must still count as up at 100%.
	var is_up: bool = up_chance >= 1.0 or _rng.randf() < up_chance
	var item: ItemDef = definition.up_item if is_up else definition.down_item
	if storage.add(item.id) > 0:
		quark_spawned.emit(item.id)
	else:
		spawn_skipped.emit(item.id)


func _update_blocked() -> void:
	var now_blocked: Array[StringName] = []
	for item: ItemDef in output_items():
		if storage.free_space(item.id) == 0:
			now_blocked.append(item.id)
	if now_blocked != blocked_items:
		blocked_items = now_blocked
		blocked_changed.emit()
