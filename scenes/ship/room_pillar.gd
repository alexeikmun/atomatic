class_name RoomPillar
extends Node3D
## A corner post, as tall as the lower of the two walls it joins.

@export var walls: Array[RoomWall] = []


func _process(_delta: float) -> void:
	var raised: float = 1.0
	for wall: RoomWall in walls:
		raised = minf(raised, wall.raised)
	visible = raised > 0.0
	scale.y = maxf(raised, 0.01)
