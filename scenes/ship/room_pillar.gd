class_name RoomPillar
extends Node3D
## A round corner post. It sinks as far as the lower of the two walls it joins.

@export var walls: Array[RoomWall] = []


func _process(_delta: float) -> void:
	var depth: float = 0.0
	for wall: RoomWall in walls:
		depth = maxf(depth, wall.sunk())
	position.y = -depth
