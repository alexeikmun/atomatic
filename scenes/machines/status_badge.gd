class_name StatusBadge
extends Label3D
## A pulsing warning over a machine.

const _PULSES_PER_SECOND: float = 1.2
const _PULSE_SIZE: float = 0.08

var _time: float = 0.0


func _ready() -> void:
	hide()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		scale = Vector3.ONE * (1.0 + sin(_time * TAU * _PULSES_PER_SECOND) * _PULSE_SIZE)


## Shows the message, or hides the badge if it is empty.
func show_message(message: String) -> void:
	text = message
	visible = not message.is_empty()
