class_name RoomShell
extends Node3D
## The floor and walls of the ship, and what is outside. They are sized in
## code, because the room can grow.

const _WALL_THICKNESS: float = 0.4
const _FLOOR_THICKNESS: float = 1.0
## Deep enough to hide the walls when they sink. Only the look, not the
## collision.
const _HULL_DEPTH: float = 3.6
const _PILLAR_INSET: float = 0.1

@onready var _floor: ShipFloor = $Floor
@onready var _back: RoomWall = $Walls/Back
@onready var _front: RoomWall = $Walls/Front
@onready var _left: RoomWall = $Walls/Left
@onready var _right: RoomWall = $Walls/Right
@onready var _outside: OutsideView = %Outside


## The simulation's grid is the free floor between the walls.
func fit(simulation: Simulation) -> void:
	var room: Vector2 = simulation.grid.size_in_meters()
	var half: Vector2 = room * 0.5
	var outer: Vector2 = room + Vector2.ONE * _WALL_THICKNESS * 2.0
	(_floor.mesh as BoxMesh).size = Vector3(outer.x, _HULL_DEPTH, outer.y)
	_floor.position.y = -_HULL_DEPTH * 0.5
	_floor.fit(simulation.grid)
	(($Collision/Floor as CollisionShape3D).shape as BoxShape3D).size = \
			Vector3(outer.x, _FLOOR_THICKNESS, outer.y)
	var wall_middle: Vector2 = half + Vector2.ONE * _WALL_THICKNESS * 0.5
	_place_wall(_back, $Collision/Back, Vector2(0.0, -wall_middle.y), room.x)
	_place_wall(_front, $Collision/Front, Vector2(0.0, wall_middle.y), room.x)
	_place_wall(_left, $Collision/Left, Vector2(-wall_middle.x, 0.0), room.y)
	_place_wall(_right, $Collision/Right, Vector2(wall_middle.x, 0.0), room.y)
	var plan: WallPlan = WallPlan.new(simulation.grid)
	_back.build(plan.back)
	_front.build(plan.front)
	_left.build(plan.left)
	_right.build(plan.right)
	_outside.fit(room)
	if plan.dock != null:
		_outside.trader.bind(simulation, _back, _back.window_position(plan.dock))
	var corner: Vector2 = half + Vector2.ONE * _PILLAR_INSET
	($Walls/PillarBackLeft as Node3D).position = Vector3(-corner.x, 0.0, -corner.y)
	($Walls/PillarBackRight as Node3D).position = Vector3(corner.x, 0.0, -corner.y)
	($Walls/PillarFrontLeft as Node3D).position = Vector3(-corner.x, 0.0, corner.y)
	($Walls/PillarFrontRight as Node3D).position = Vector3(corner.x, 0.0, corner.y)


func _place_wall(wall: RoomWall, body: CollisionShape3D, at: Vector2, length: float) -> void:
	wall.position = Vector3(at.x, 0.0, at.y)
	body.position = Vector3(at.x, body.position.y, at.y)
	var shape: BoxShape3D = body.shape as BoxShape3D
	var outer_length: float = length + _WALL_THICKNESS * 2.0
	if is_zero_approx(at.x):
		shape.size.x = outer_length
	else:
		shape.size.z = outer_length
