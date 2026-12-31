class_name MachineDef
extends Resource
## Base for every machine. Subclasses add what each kind needs.

## Stable ID used by save files. Never change it once released.
@export var id: StringName
@export var name_key: StringName
@export var icon: Texture2D
## One short sentence for the build menu.
@export var description_key: StringName
## ID of the build category that lists it.
@export var category_id: StringName
## The research that must be finished before it can be built. Named by ID,
## because research can also name machines. Empty if it is never locked.
@export var needed_research: StringName
## Where tubes can be connected. Its view needs a TubePort for each.
@export var ports: Array[PortDef] = []
## Whether the player can take it away again.
@export var is_removable: bool = false
@export_group("Footprint")
## Cells it covers, as width and depth, when it faces the front of the ship.
@export var footprint_size: Vector2i = Vector2i(2, 2)
## Cells the alien uses it from, counted from its back left cell. All of them
## must stay free and reachable. None if it can be used from anywhere.
@export var access_cells: Array[Vector2i] = [Vector2i(0, 2), Vector2i(1, 2)]


## Null if it has no such port.
func find_port(port_id: StringName) -> PortDef:
	for port: PortDef in ports:
		if port.id == port_id:
			return port
	return null


## What it takes in, to explain it to the player.
func consumed_items() -> Array[ItemDef]:
	return []


## What it can make.
func produced_items() -> Array[ItemDef]:
	return []


## How many items it takes in to make one.
func consumed_count() -> int:
	return 0
