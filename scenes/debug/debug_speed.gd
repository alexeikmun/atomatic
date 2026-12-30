extends Label
## Debug builds only: a key cycles the simulation speed.

const _SPEEDS: Array[int] = [1, 5, 20]


func _ready() -> void:
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_cycle_speed"):
		var next: int = (_SPEEDS.find(Game.simulation.speed) + 1) % _SPEEDS.size()
		Game.simulation.speed = _SPEEDS[next]
		_refresh()


func _refresh() -> void:
	text = tr(&"DEBUG_SPEED").format({"speed": Game.simulation.speed})
