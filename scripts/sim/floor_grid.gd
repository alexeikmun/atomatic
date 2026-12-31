class_name FloorGrid
extends RefCounted
## The ship's floor, divided into square cells. Cell (0, 0) is the back left
## corner. Positions in meters are measured from the middle of the room.

var size: Vector2i
var cell_size: float


func _init(new_size: Vector2i, new_cell_size: float) -> void:
	size = new_size
	cell_size = new_cell_size


func size_in_meters() -> Vector2:
	return Vector2(size) * cell_size


## Whole numbers are the lines between cells.
func to_cells(meters: Vector2) -> Vector2:
	return meters / cell_size + Vector2(size) * 0.5


func to_meters(cells: Vector2) -> Vector2:
	return (cells - Vector2(size) * 0.5) * cell_size


func has_cell(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


func has_area(area: Rect2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).encloses(area)
