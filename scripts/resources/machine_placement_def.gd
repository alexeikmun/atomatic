class_name MachinePlacementDef
extends Resource
## A machine that is part of the ship and cannot be moved.

## Stable ID used by save files. Never change it once released.
@export var instance_id: StringName
@export var machine: MachineDef
## The back left cell of its area.
@export var cell: Vector2i
## Quarter turns clockwise.
@export_range(0, 3) var turns: int = 0
