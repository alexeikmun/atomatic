class_name LinkSim
extends RefCounted
## A tube that carries one kind of item from a machine's output to another
## machine's input. Space at the end is held for every item inside. A storage
## cannot hold space, so there items wait inside the tube if it is full.

signal item_sent(travel_seconds: float)

## Absorbs float drift when fractions of an item add up to a whole one.
const _EPSILON: float = 1.0e-9

var from: SimMachine
var to: SimMachine
var item_id: StringName
var definition: TubeDef
## A closed link sends nothing more, but what is inside still arrives.
var is_closed: bool = false
var _ticks_per_second: int
## Ticks left for each item inside, oldest first.
var _travelling: Array[int] = []
## Items that may be sent now. Grows with the throughput.
var _allowance: float = 1.0


func _init(
		new_from: SimMachine, new_item_id: StringName, new_to: SimMachine,
		new_definition: TubeDef, ticks_per_second: int
) -> void:
	from = new_from
	item_id = new_item_id
	to = new_to
	definition = new_definition
	_ticks_per_second = ticks_per_second


func tick() -> void:
	_advance()
	if is_closed:
		return
	var per_tick: float = definition.items_per_second / _ticks_per_second
	_allowance = minf(_allowance + per_tick, maxf(1.0, per_tick))
	while _allowance + _EPSILON >= 1.0 and _send():
		_allowance -= 1.0


func close() -> void:
	is_closed = true


func travelling_count() -> int:
	return _travelling.size()


## How far each item inside has come, from 0 to 1.
func travelling_progress() -> Array[float]:
	var result: Array[float] = []
	var travel_ticks: float = maxf(1.0, _travel_ticks())
	for ticks_left: int in _travelling:
		result.append(clampf(1.0 - ticks_left / travel_ticks, 0.0, 1.0))
	return result


func save_state() -> Dictionary:
	return {
		"from": String(from.instance_id),
		"item": String(item_id),
		"to": String(to.instance_id),
		"closed": is_closed,
		"allowance": _allowance,
		"travelling": _travelling.duplicate(),
	}


## Call it after the machines were loaded, on a new link.
func load_state(data: Dictionary) -> void:
	is_closed = SaveReader.get_bool(data, "closed")
	_allowance = clampf(SaveReader.get_float(data, "allowance", 1.0),
			0.0, maxf(1.0, definition.items_per_second / _ticks_per_second))
	for ticks_left: int in SaveReader.get_ints(data, "travelling"):
		if not to.tube_target() is ItemBuffer or _hold_space():
			_travelling.append(clampi(ticks_left, 1, maxi(1, _travel_ticks())))


func _advance() -> void:
	var still_inside: Array[int] = []
	for ticks_left: int in _travelling:
		if ticks_left > 1:
			still_inside.append(ticks_left - 1)
		elif not _deliver():
			still_inside.append(ticks_left)
	_travelling = still_inside


## Puts one item into the target. False if it has to wait.
func _deliver() -> bool:
	var buffer: ItemBuffer = to.tube_target() as ItemBuffer
	if buffer != null:
		buffer.add_reserved(item_id)
		return true
	return to.tube_target().add(item_id) == 1


## Whether one more item may enter the tube.
func _hold_space() -> bool:
	var buffer: ItemBuffer = to.tube_target() as ItemBuffer
	if buffer != null:
		return buffer.reserve(item_id)
	return to.tube_target().free_space(item_id) > _travelling.size()


## Sends one item if there is one and it has a place to go.
func _send() -> bool:
	var source: ItemContainer = from.tube_source()
	if _travel_ticks() == 0:
		if ItemContainer.move(source, to.tube_target(), item_id, 1) == 0:
			return false
	else:
		if source.count(item_id) == 0 or not _hold_space():
			return false
		_travelling.append(_travel_ticks())
		source.remove(item_id)
	item_sent.emit(definition.travel_time)
	return true


func _travel_ticks() -> int:
	return SimMachine.seconds_to_ticks(definition.travel_time, _ticks_per_second)
