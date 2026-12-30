extends Node
## Owns the running simulation and drives it from the frame loop.

const CONFIG: GameConfig = preload("res://data/game_config.tres")

var simulation: Simulation = Simulation.new(CONFIG, randi())


func _process(delta: float) -> void:
	simulation.advance(delta)
