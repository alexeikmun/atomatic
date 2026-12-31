class_name ProductionClock
extends RefCounted
## Tells how close a generator is to its next quark, moving smoothly between the
## simulation's steps.

var _simulation: Simulation
var _generator: GeneratorSim
var _last_tick: int = -1
var _since_tick: float = 0.0


func _init(simulation: Simulation, generator: GeneratorSim) -> void:
	_simulation = simulation
	_generator = generator


## From 0 to 1. Call it once per frame.
func advance(delta: float) -> float:
	_since_tick += delta * _simulation.speed * _simulation.config.ticks_per_second
	if _simulation.tick_count != _last_tick:
		_last_tick = _simulation.tick_count
		_since_tick = 0.0
	return clampf(_generator.spawn_progress()
			+ minf(_since_tick, 1.0) * _generator.spawn_progress_per_tick(), 0.0, 1.0)
