class_name FloorTiles
extends MultiMeshInstance3D
## Draws the grid on the floor. Each cell shows one kind of tile.

enum Kind { FREE, TAKEN, GOOD, GOOD_ACCESS, BAD }

## Just above the floor and its decoration.
const _HEIGHT: float = 0.035


func show_tiles(grid: FloorGrid, kinds: Dictionary[Vector2i, Kind]) -> void:
	if multimesh.instance_count < kinds.size():
		multimesh.instance_count = kinds.size()
	multimesh.visible_instance_count = kinds.size()
	var index: int = 0
	for cell: Vector2i in kinds:
		var middle: Vector2 = grid.to_meters(Vector2(cell) + Vector2.ONE * 0.5)
		multimesh.set_instance_transform(index, Transform3D(
				Basis.from_scale(Vector3.ONE * grid.cell_size),
				Vector3(middle.x, _HEIGHT, middle.y)))
		multimesh.set_instance_custom_data(index, Color(kinds[cell], 0.0, 0.0, 0.0))
		index += 1
