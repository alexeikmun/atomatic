class_name DrillSim
extends RefCounted
## Takes quarks out of one meteorite at a time, straight to the inventory.
## Sometimes a glowing crack appears, which gives extra quarks if it is hit.

signal quarks_mined(item_id: StringName, count: int)
## The next quark does not fit, so it stayed in the meteorite.
signal inventory_full
signal crack_changed

## Progress per tick at the normal pace, so that 1 is one percent.
const _NORMAL_PACE: int = 100

## What is being drilled, or null.
var target: Meteorite = null
## How much faster than normal, in percent.
var extra_pace: int = 0
var is_crack_open: bool = false
## Quarks mined in the whole game.
var total_mined: int = 0

var _definition: SpaceDef
var _field: MeteoriteField
var _inventory: Inventory
var _rng: RandomNumberGenerator
var _ticks_per_second: int
var _progress: int = 0
var _progress_needed: int
## Until the crack opens, or closes if it is open.
var _crack_ticks: int = 0


func _init(
		definition: SpaceDef, field: MeteoriteField, inventory: Inventory,
		ticks_per_second: int, rng: RandomNumberGenerator
) -> void:
	_definition = definition
	_field = field
	_inventory = inventory
	_ticks_per_second = ticks_per_second
	_rng = rng
	_progress_needed = maxi(1, _to_ticks(definition.drill_interval)) * _NORMAL_PACE


func start(meteorite: Meteorite) -> void:
	target = meteorite
	_progress = 0
	_wait_for_crack()


func stop() -> void:
	target = null
	_set_crack(false)


func tick() -> void:
	if target == null:
		return
	_crack_ticks -= 1
	if _crack_ticks <= 0:
		if is_crack_open:
			_wait_for_crack()
		else:
			_crack_ticks = maxi(1, _to_ticks(_definition.crack_seconds))
			_set_crack(true)
	_progress += _NORMAL_PACE + extra_pace
	while target != null and _progress >= _progress_needed:
		_progress -= _progress_needed
		if not _mine_one():
			inventory_full.emit()
			return


## Returns how many extra quarks came out. What does not fit stays inside.
func hit_crack() -> int:
	if target == null or not is_crack_open:
		return 0
	_wait_for_crack()
	var mined: int = 0
	for i: int in _definition.crack_quarks:
		if target != null and _mine_one():
			mined += 1
	return mined


## The target may be gone afterwards, if this was its last quark.
func _mine_one() -> bool:
	var item: ItemDef = _roll()
	if _inventory.free_space(item.id) < 1:
		return false
	total_mined += 1
	_inventory.add(item.id)
	var mined_from: Meteorite = target
	quarks_mined.emit(item.id, 1)
	_field.take(mined_from, 1)
	return true


func _roll() -> ItemDef:
	if total_mined < _definition.first_quarks.size():
		return _definition.first_quarks[total_mined]
	return _definition.quarks[_rng.randi_range(0, _definition.quarks.size() - 1)]


func _wait_for_crack() -> void:
	_crack_ticks = _to_ticks(_rng.randf_range(
			_definition.crack_min_wait, _definition.crack_max_wait))
	_set_crack(false)


func _set_crack(is_open: bool) -> void:
	if is_crack_open != is_open:
		is_crack_open = is_open
		crack_changed.emit()


func _to_ticks(seconds: float) -> int:
	return roundi(seconds * _ticks_per_second)
