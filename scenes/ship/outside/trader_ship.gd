class_name TraderShip
extends Node3D
## Shows the trader's visits. He flies past a window, stops behind the one with
## the landing pad, and leaves on the other side. Only TraderSim decides when.

## He is on his way this long before he arrives, and after he leaves.
const _FLIGHT_SECONDS: float = 6.0
const _BOB_HEIGHT: float = 0.035
## From the window to the pad.
const _DOCK_OFFSET: Vector3 = Vector3(0.0, -1.13, -1.75)
## Lets him sit on the pad.
const _SEAT: Vector3 = Vector3(0.0, -0.14, 0.0)
## Points of his way in, from the dock. The middle one is seen through the next
## window. He leaves the same way, but to the other side.
const _FAR: Vector3 = Vector3(-34.0, -9.0, -34.0)
const _PASSING: Vector3 = Vector3(-6.2, -3.2, -6.5)

var _simulation: Simulation
var _trader: TraderSim
var _wall: RoomWall
var _dock: Vector3
var _seconds_away: float = _FLIGHT_SECONDS
var _time: float = 0.0

@onready var _ship: Node3D = %Ship
@onready var _flame: Node3D = %Flame


## The window is where he stops, in the space of the parent.
func bind(simulation: Simulation, wall: RoomWall, window: Vector3) -> void:
	_simulation = simulation
	_trader = simulation.trader
	_trader.left.connect(_on_left)
	_wall = wall
	_dock = window + _DOCK_OFFSET


func _on_left(_sale: TraderSale) -> void:
	_seconds_away = 0.0


func _process(delta: float) -> void:
	if _trader == null or not is_visible_in_tree():
		return
	_time += delta
	_seconds_away += delta
	# With the wall, so he is never in front of the room.
	position = _dock + Vector3.DOWN * _wall.sunk()
	var way: float = _way_left()
	_ship.visible = absf(way) < 1.0
	if not _ship.visible:
		return
	var place: Vector3 = _path(absf(way))
	if way > 0.0:
		place.x = -place.x
	place.y += sin(_time * 1.8) * _BOB_HEIGHT
	_ship.position = place + _SEAT
	_ship.rotation.z = signf(way) * -0.35 * minf(absf(way) * 3.0, 1.0) + sin(_time * 1.3) * 0.02
	_flame.scale = Vector3.ONE * (0.35 + minf(absf(way) * 4.0, 1.0)) \
			* (1.0 + 0.12 * sin(_time * 40.0))


## 0 at the dock, -1 when he appears and 1 when he is gone.
func _way_left() -> float:
	if _trader.is_docked():
		return 0.0
	if _trader.phase == TraderSim.Phase.AWAY:
		var left: float = _trader.seconds_left() \
				- _simulation.step_fraction() / _simulation.config.ticks_per_second
		if left < _FLIGHT_SECONDS:
			return -clampf(left / _FLIGHT_SECONDS, 0.0, 1.0)
	return minf(_seconds_away / _FLIGHT_SECONDS, 1.0)


## Slow near the dock and fast far away.
static func _path(way: float) -> Vector3:
	var part: float = way * way
	# A curve through both points. He passes the window at a third of it.
	const MIDDLE: float = 0.34
	var bend: Vector3 = (_PASSING - _FAR * MIDDLE * MIDDLE) / (2.0 * MIDDLE * (1.0 - MIDDLE))
	return bend * 2.0 * part * (1.0 - part) + _FAR * part * part
