class_name FloatSound
extends AudioStreamPlayer
## The little air jets that push the alien around. The faster it floats, the
## louder they blow.

const _FOLLOW_SPEED: float = 7.0
## Pitch when barely moving, in parts of the pitch at full speed.
const _SLOWEST: float = 0.75
const _SILENT: float = 0.01

@export_range(0.0, 1.0) var loudness: float = 0.4

## 0 is quiet, 1 is full speed.
var _flow: float = 0.0


## The speed is in parts of the top speed.
func show_state(speed: float, delta: float) -> void:
	_flow = lerpf(_flow, clampf(speed, 0.0, 1.0), 1.0 - exp(-_FOLLOW_SPEED * delta))
	if _flow < _SILENT:
		stop()
		return
	pitch_scale = lerpf(_SLOWEST, 1.0, _flow)
	volume_linear = loudness * _flow
	if not playing:
		play()


func silence() -> void:
	_flow = 0.0
	stop()
