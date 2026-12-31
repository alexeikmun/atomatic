class_name RoomShell
extends Node3D
## The floor and walls of the ship. They are sized in code, because the room
## can grow.

const _WALL_THICKNESS: float = 0.4
const _FLOOR_THICKNESS: float = 1.0
const _TRIM_OVERLAP: float = 0.9
const _STRIP_GAP: float = 0.8
const _PILLAR_INSET: float = 0.1
const _STRIP_INSET: float = 0.03

@onready var _floor: MeshInstance3D = $Floor
@onready var _strip: MeshInstance3D = $LightStrip
@onready var _back: RoomWall = $Walls/Back
@onready var _front: RoomWall = $Walls/Front
@onready var _left: RoomWall = $Walls/Left
@onready var _right: RoomWall = $Walls/Right


## The size is the free floor between the walls, in meters.
func fit(room: Vector2) -> void:
	var half: Vector2 = room * 0.5
	var outer: Vector2 = room + Vector2.ONE * _WALL_THICKNESS * 2.0
	(_floor.mesh as BoxMesh).size = Vector3(outer.x, _FLOOR_THICKNESS, outer.y)
	(($Collision/Floor as CollisionShape3D).shape as BoxShape3D).size = \
			Vector3(outer.x, _FLOOR_THICKNESS, outer.y)
	var wall_middle: Vector2 = half + Vector2.ONE * _WALL_THICKNESS * 0.5
	_place_wall(_back, $Collision/Back, Vector2(0.0, -wall_middle.y), room.x)
	_place_wall(_front, $Collision/Front, Vector2(0.0, wall_middle.y), room.x)
	_place_wall(_left, $Collision/Left, Vector2(-wall_middle.x, 0.0), room.y)
	_place_wall(_right, $Collision/Right, Vector2(wall_middle.x, 0.0), room.y)
	var corner: Vector2 = half + Vector2.ONE * _PILLAR_INSET
	($Walls/PillarBackLeft as Node3D).position = Vector3(-corner.x, 0.0, -corner.y)
	($Walls/PillarBackRight as Node3D).position = Vector3(corner.x, 0.0, -corner.y)
	($Walls/PillarFrontLeft as Node3D).position = Vector3(-corner.x, 0.0, corner.y)
	($Walls/PillarFrontRight as Node3D).position = Vector3(corner.x, 0.0, corner.y)
	(_strip.mesh as CapsuleMesh).height = room.x - _STRIP_GAP
	_strip.position.z = -half.y + _STRIP_INSET


## Facing walls share their meshes, so they also share their length.
func _place_wall(wall: RoomWall, body: CollisionShape3D, at: Vector2, length: float) -> void:
	wall.position = Vector3(at.x, 0.0, at.y)
	((wall.get_node(^"Body/Mesh") as MeshInstance3D).mesh as BoxMesh).size.x = \
			length + _WALL_THICKNESS
	((wall.get_node(^"Trim") as MeshInstance3D).mesh as CapsuleMesh).height = length + _TRIM_OVERLAP
	body.position = Vector3(at.x, body.position.y, at.y)
	var shape: BoxShape3D = body.shape as BoxShape3D
	var outer_length: float = length + _WALL_THICKNESS * 2.0
	if is_zero_approx(at.x):
		shape.size.x = outer_length
	else:
		shape.size.z = outer_length
