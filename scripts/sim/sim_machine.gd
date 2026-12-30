class_name SimMachine
extends RefCounted
## Base for simulated machines. Time is counted in whole ticks, never in
## frame time, so results do not depend on the frame rate.

var instance_id: StringName
var slot_id: StringName
## The machine's definition ID.
var machine_id: StringName
var _ticks_per_second: int


func _init(definition: MachineDef, ticks_per_second: int) -> void:
	machine_id = definition.id
	_ticks_per_second = ticks_per_second


## Advances the machine by one fixed step.
func tick() -> void:
	pass


func save_state() -> Dictionary:
	return {}


func load_state(_data: Dictionary, _config: GameConfig) -> void:
	pass


## Any positive duration lasts at least one tick.
func _to_ticks(seconds: float) -> int:
	if seconds <= 0.0:
		return 0
	return maxi(1, roundi(seconds * _ticks_per_second))
