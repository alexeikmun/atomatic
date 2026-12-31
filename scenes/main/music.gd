class_name Music
extends AudioStreamPlayer
## The music. It can make room for a short sound.

## How much softer it gets, in decibels.
@export var softer_by: float = 5.0

const _DOWN_SECONDS: float = 0.08
const _UP_SECONDS: float = 0.6

var _tween: Tween

@onready var _normal_volume: float = volume_db


## Plays softer for this long, then slowly comes back.
func soften(seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"volume_db", _normal_volume - softer_by, _DOWN_SECONDS)
	_tween.tween_interval(maxf(0.0, seconds - _DOWN_SECONDS))
	_tween.tween_property(self, ^"volume_db", _normal_volume, _UP_SECONDS)
