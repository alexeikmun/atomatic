class_name Meteorite
extends RefCounted
## A rock full of quarks that slowly circles its own spot.

var zone: SpaceZoneDef
var start_amount: int
var left: int
## The middle of its circle, in meters from the hatch.
var spot: Vector2
## Where on its circle it is, in whole steps, so that saving it is exact.
var phase: int = 0
## 1 or -1: which way it circles.
var turn: int = 1

var _definition: SpaceDef
## Steps for a whole circle.
var _period: int


func _init(
		definition: SpaceDef, new_zone: SpaceZoneDef, amount: int, new_spot: Vector2,
		ticks_per_second: int
) -> void:
	_definition = definition
	_period = definition.drift_period(ticks_per_second)
	zone = new_zone
	start_amount = amount
	left = amount
	spot = new_spot


func tick() -> void:
	phase = posmod(phase + turn, _period)


## Where it is, or where it was some steps ago.
func position(steps_ago: float = 0.0) -> Vector2:
	return spot + Vector2.from_angle(TAU * (phase - turn * steps_ago) / _period) \
			* _definition.drift_radius


## Its size now. It shrinks while it empties.
func radius() -> float:
	return full_radius() * lerpf(_definition.empty_scale, 1.0, float(left) / start_amount)


func full_radius() -> float:
	return _definition.radius_of(start_amount)


## The hose length needed to drill it at any moment, until it is empty.
func needed_hose() -> float:
	return spot.length() + _definition.drift_radius \
			- full_radius() * _definition.empty_scale - _definition.alien_radius


func save_state() -> Dictionary:
	return {
		"zone": String(zone.id),
		"amount": start_amount,
		"left": left,
		"x": spot.x,
		"y": spot.y,
		"phase": phase,
		"turn": turn,
	}
