class_name QuarkPop
extends AudioStreamPlayer
## A pop for each quark that comes out of something. Several at once pop one
## after another, faster if there are many.

const _SECONDS_BETWEEN: float = 0.07
const _SHORTEST_BETWEEN: float = 0.03
## Many at once are over in about this time.
const _SECONDS_FOR_ALL: float = 1.2
const _MOST_WAITING: int = 100

var _waiting: int = 0
var _gap: float = _SECONDS_BETWEEN
## Until the next one may pop.
var _pause: float = 0.0


func pop(count: int) -> void:
	_waiting = mini(_waiting + count, _MOST_WAITING)
	_gap = clampf(_SECONDS_FOR_ALL / maxi(1, _waiting), _SHORTEST_BETWEEN, _SECONDS_BETWEEN)


func _process(delta: float) -> void:
	_pause -= delta
	if _pause > 0.0:
		return
	if _waiting == 0:
		_pause = 0.0
		return
	_waiting -= 1
	# What is left of this frame counts, so the pace does not depend on them.
	_pause = maxf(_pause, -_gap) + _gap
	play()
