class_name DrillSound
extends AudioStreamPlayer
## The noise of the drill. The motor spins up when it starts, and winds down
## when it stops.

const _SPIN_UP_SPEED: float = 9.0
const _WIND_DOWN_SPEED: float = 14.0
## Pitch of a motor that has just started, in parts of its normal pitch.
const _SLOWEST: float = 0.45
## Pitch added by a drill that is twice as fast.
const _EXTRA_PITCH: float = 0.25
const _SILENT: float = 0.01

@export_range(0.0, 1.0) var loudness: float = 0.35

## 0 is standing still, 1 is full speed.
var _spin: float = 0.0


## The extra pace of the drill is in percent.
func show_state(is_drilling: bool, extra_pace: int, delta: float) -> void:
	var speed: float = _SPIN_UP_SPEED if is_drilling else _WIND_DOWN_SPEED
	_spin = lerpf(_spin, 1.0 if is_drilling else 0.0, 1.0 - exp(-speed * delta))
	if not is_drilling and _spin < _SILENT:
		silence()
		return
	pitch_scale = lerpf(_SLOWEST, 1.0, _spin) * (1.0 + _EXTRA_PITCH * extra_pace / 100.0)
	volume_linear = loudness * _spin
	if not playing:
		play()


func silence() -> void:
	_spin = 0.0
	stop()
