extends TestCase


func test_special_tiles_never_change() -> void:
	var cells: Vector2i = CONFIG.layout.grid_size
	var special: Dictionary[Vector2i, ShipFloor.Detail] = ShipFloor.details(cells)
	check_equal(ShipFloor.details(cells), special, "the same each time")
	for detail: ShipFloor.Detail in [ShipFloor.Detail.VENT, ShipFloor.Detail.HATCH,
			ShipFloor.Detail.PATCH, ShipFloor.Detail.CRACK]:
		check_equal(special.values().count(detail), 1, "one of kind %d" % detail)


func test_special_tiles_fit_any_room() -> void:
	for y: int in range(1, 24):
		for x: int in range(1, 24):
			var cells: Vector2i = Vector2i(x, y)
			var special: Dictionary[Vector2i, ShipFloor.Detail] = ShipFloor.details(cells)
			@warning_ignore("integer_division")
			var whole_tiles: int = (x / 2) * (y / 2)
			check(special.size() * 7 <= whole_tiles, "few in %s" % cells)
			for tile: Vector2i in special:
				# With an odd size, the half tiles are at the back and the right.
				var area: Rect2i = Rect2i(tile * 2 - Vector2i(0, y % 2), Vector2i(2, 2))
				check(Rect2i(Vector2i.ZERO, cells).encloses(area), "whole tile in %s" % cells)


func test_tiles_cover_the_room() -> void:
	check_equal(ShipFloor.tile_count(Vector2i(14, 9)), Vector2i(7, 5), "odd")
	check_equal(ShipFloor.tile_count(Vector2i(14, 10)), Vector2i(7, 5), "even")
