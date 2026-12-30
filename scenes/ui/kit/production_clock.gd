class_name ProductionClock
extends RefCounted
## Tells how close a machine is to its next item, moving smoothly between the
## simulation's steps.

var _simulation: Simulation
var _machine: SimMachine
var _interval_ticks: float
var _last_tick: int = -1
var _ticks_left: float = 0.0
var _since_tick: float = 0.0


func _init(simulation: Simulation, machine: SimMachine, interval_seconds: float) -> void:
	_simulation = simulation
	_machine = machine
	_interval_ticks = maxf(1.0, SimMachine.seconds_to_ticks(
			interval_seconds, simulation.config.ticks_per_second))


## From 0 to 1. Call it once per frame.
func advance(delta: float) -> float:
	_since_tick += delta * _simulation.speed * _simulation.config.ticks_per_second
	if _simulation.tick_count != _last_tick:
		_last_tick = _simulation.tick_count
		_since_tick = 0.0
		_ticks_left = SaveReader.get_int(_machine.save_state(), "ticks_left")
	return clampf(1.0 - (_ticks_left - minf(_since_tick, 1.0)) / _interval_ticks, 0.0, 1.0)
