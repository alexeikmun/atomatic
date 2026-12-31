class_name MachineDef
extends Resource
## Base for every machine. Subclasses add what each kind needs.

## Stable ID used by save files. Never change it once released.
@export var id: StringName
@export var name_key: StringName
@export var icon: Texture2D
@export_group("Footprint")
## Cells it covers, as width and depth, when it faces the front of the ship.
@export var footprint_size: Vector2i = Vector2i(2, 2)
## Cells the alien uses it from, counted from its back left cell. All of them
## must stay free and reachable.
@export var access_cells: Array[Vector2i] = [Vector2i(0, 2), Vector2i(1, 2)]
