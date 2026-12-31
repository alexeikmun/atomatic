class_name SimMachine
extends RefCounted
## Base for simulated machines. Time is counted in whole ticks, never in
## frame time, so results do not depend on the frame rate.

var instance_id: StringName
var footprint: Footprint
## Part of the ship, so it cannot be moved.
var is_fixed: bool = false
## The machine's definition ID.
var machine_id: StringName
var _ticks_per_second: int


func _init(definition: MachineDef, ticks_per_second: int) -> void:
	machine_id = definition.id
	_ticks_per_second = ticks_per_second


## Any positive duration lasts at least one tick.
static func seconds_to_ticks(seconds: float, ticks_per_second: int) -> int:
	if seconds <= 0.0:
		return 0
	return maxi(1, roundi(seconds * ticks_per_second))


## Advances the machine by one fixed step.
func tick() -> void:
	pass


## Takes over what was researched for its type. Called again after every change.
func apply_research(_research: ResearchSim) -> void:
	pass


## How close the next item is, from 0 to 1, for machines that make them at a
## steady pace.
func spawn_progress() -> float:
	return 0.0


## How much spawn_progress() grows with each tick.
func spawn_progress_per_tick() -> float:
	return 0.0


## Where items can be put in. Null if the machine takes none.
func input_storage() -> ItemBuffer:
	return null


func input_items() -> Array[ItemDef]:
	return []


## Where finished items wait. Null if the machine makes none.
func output_storage() -> ItemBuffer:
	return null


func output_items() -> Array[ItemDef]:
	return []


## What tubes fill, and what they take from. Its ports say which items.
func tube_target() -> ItemContainer:
	return input_storage()


func tube_source() -> ItemContainer:
	return output_storage()


## Whether a tube at this port may take an item out now.
func sends(_port: PortDef, _item_id: StringName) -> bool:
	return true


## A tube at this port took one item.
func on_sent(_port: PortDef) -> void:
	pass


func save_state() -> Dictionary:
	return {}


func load_state(_data: Dictionary, _config: GameConfig) -> void:
	pass


func _to_ticks(seconds: float) -> int:
	return seconds_to_ticks(seconds, _ticks_per_second)
