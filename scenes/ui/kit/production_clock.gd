class_name ProductionClock
extends RefCounted
## Tells how close a machine is to its next item, moving smoothly between the
## simulation's steps.

var _simulation: Simulation
var _machine: SimMachine
var _last_tick: int = -1
var _since_tick: float = 0.0


func _init(simulation: Simulation, machine: SimMachine) -> void:
	_simulation = simulation
	_machine = machine


## From 0 to 1. Call it once per frame.
func advance(delta: float) -> float:
	_since_tick += delta * _simulation.current_speed() * _simulation.config.ticks_per_second
	if _simulation.tick_count != _last_tick:
		_last_tick = _simulation.tick_count
		_since_tick = 0.0
	return clampf(_machine.spawn_progress()
			+ minf(_since_tick, 1.0) * _machine.spawn_progress_per_tick(), 0.0, 1.0)
