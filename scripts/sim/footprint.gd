class_name Footprint
extends RefCounted
## Where a machine stands: its cells and which way it faces.

var definition: MachineDef
## The back left corner of the area it covers.
var cell: Vector2i
## Quarter turns clockwise, seen from above. Without any, it faces the front of
## the ship.
var turns: int


func _init(new_definition: MachineDef, new_cell: Vector2i, new_turns: int = 0) -> void:
	definition = new_definition
	cell = new_cell
	turns = posmod(new_turns, 4)


## The size of a machine's area after turning it.
static func turned_size(of_definition: MachineDef, quarter_turns: int) -> Vector2i:
	var size: Vector2i = of_definition.footprint_size
	return size if quarter_turns % 2 == 0 else Vector2i(size.y, size.x)


func area() -> Rect2i:
	return Rect2i(cell, turned_size(definition, turns))


## The middle of the area, in cells.
func center() -> Vector2:
	return Vector2(cell) + Vector2(area().size) * 0.5


## Every cell the alien must be able to stand on to use the machine.
func access_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for access: Vector2i in definition.access_cells:
		var depth: int = definition.footprint_size.y
		var width: int = definition.footprint_size.x
		for i: int in turns:
			access = Vector2i(depth - 1 - access.y, access.x)
			var old_width: int = width
			width = depth
			depth = old_width
		cells.append(cell + access)
	return cells


func is_same_place(other: Footprint) -> bool:
	return cell == other.cell and turns == other.turns


func save_state() -> Dictionary:
	return {"cell": [cell.x, cell.y], "turns": turns}


## Null if the data has no cell.
static func from_save(of_definition: MachineDef, data: Dictionary) -> Footprint:
	var saved: Array[int] = SaveReader.get_ints(data, "cell")
	if saved.size() != 2:
		return null
	return Footprint.new(
			of_definition, Vector2i(saved[0], saved[1]), SaveReader.get_int(data, "turns"))
