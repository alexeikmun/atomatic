class_name GeneratorSim
extends SimMachine
## Spawns up or down quarks into its own storage.

## Two at once if research made a cluster.
signal quark_spawned(item_id: StringName, count: int)
## The chosen quark had no room, so nothing was spawned.
signal spawn_skipped(item_id: StringName)
## The slider, its range or the pace is different.
signal bias_changed
## blocked_items changed: storage filled up or has room again.
signal blocked_changed

const _EVEN_CHANCE: float = 0.5
## Progress per tick at the normal pace, so that 1 is one percent.
const _NORMAL_PACE: int = 100

var definition: GeneratorDef
var storage: ItemBuffer
## How many percent points up_chance may move away from 50%. 0 locks it.
var slider_range: int = 0
## How much faster than normal, in percent.
var extra_pace: int = 0
## Chance of two quarks at once, in percent.
var double_chance: int = 0
var up_chance: float = _EVEN_CHANCE
## Items that would be skipped because their storage is full.
var blocked_items: Array[StringName] = []
var _rng: RandomNumberGenerator
## Counted in whole steps, so that any pace is exact on average.
var _progress: int = 0
var _progress_needed: int


func _init(
		new_definition: GeneratorDef, ticks_per_second: int, rng: RandomNumberGenerator
) -> void:
	super(new_definition, ticks_per_second)
	definition = new_definition
	storage = ItemBuffer.with_limits(definition.storage)
	storage.changed.connect(_update_blocked)
	_rng = rng
	_progress_needed = maxi(1, _to_ticks(definition.spawn_interval)) * _NORMAL_PACE


func tick() -> void:
	_progress += _NORMAL_PACE + extra_pace
	while _progress >= _progress_needed:
		_progress -= _progress_needed
		_spawn()


## How close the next quark is, from 0 to 1.
func spawn_progress() -> float:
	return float(_progress) / _progress_needed


## How much spawn_progress() grows with each tick.
func spawn_progress_per_tick() -> float:
	return float(_NORMAL_PACE + extra_pace) / _progress_needed


## Average quarks per second if there is room for all of them.
func quarks_per_second() -> float:
	return spawn_progress_per_tick() * _ticks_per_second * (1.0 + double_chance / 100.0)


func apply_research(research: ResearchSim) -> void:
	extra_pace = research.bonus(machine_id, ResearchEffectDef.Kind.SPAWN_RATE)
	double_chance = research.bonus(machine_id, ResearchEffectDef.Kind.DOUBLE_SPAWN)
	slider_range = research.bonus(machine_id, ResearchEffectDef.Kind.SLIDER_RANGE)
	storage.extra_capacity = research.bonus(
			machine_id, ResearchEffectDef.Kind.OUTPUT_CAPACITY)
	set_up_chance(up_chance)


func output_storage() -> ItemBuffer:
	return storage


func output_items() -> Array[ItemDef]:
	return [definition.up_item, definition.down_item]


## Sets the chance of an up quark, limited by the slider's range.
func set_up_chance(chance: float) -> void:
	var reach: float = minf(slider_range / 100.0, _EVEN_CHANCE)
	up_chance = clampf(chance, _EVEN_CHANCE - reach, _EVEN_CHANCE + reach)
	bias_changed.emit()


func save_state() -> Dictionary:
	return {
		"progress": _progress,
		"up_chance": up_chance,
		"storage": storage.save_state(),
	}


func load_state(data: Dictionary, config: GameConfig) -> void:
	_progress = clampi(SaveReader.get_int(data, "progress"), 0, _progress_needed - 1)
	set_up_chance(SaveReader.get_float(data, "up_chance", _EVEN_CHANCE))
	storage.load_state(SaveReader.get_dictionary(data, "storage"), config)


func _spawn() -> void:
	# randf() can return exactly 1.0, which must still count as up at 100%.
	var is_up: bool = up_chance >= 1.0 or _rng.randf() < up_chance
	var item: ItemDef = definition.up_item if is_up else definition.down_item
	var wanted: int = 1
	# No roll without the research, so it changes nothing for other players.
	if double_chance > 0 and _rng.randi_range(1, 100) <= double_chance:
		wanted = 2
	var added: int = storage.add(item.id, wanted)
	if added > 0:
		quark_spawned.emit(item.id, added)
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
