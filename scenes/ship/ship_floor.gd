class_name ShipFloor
extends MeshInstance3D
## The floor's look: panels of 2 x 2 build cells, and a few that are special.
## The shader draws all of them on one box.

enum Detail { NONE, VENT, HATCH, PATCH, CRACK }

## Cells along each side of a tile.
const TILE_CELLS: int = 2
## One of this many tiles is special.
const _TILES_PER_DETAIL: int = 7
## Another number puts the special tiles somewhere else.
const _SEED: int = 11


func fit(grid: FloorGrid) -> void:
	var material: ShaderMaterial = get_surface_override_material(0) as ShaderMaterial
	material.set_shader_parameter(&"room_cells", grid.size)
	material.set_shader_parameter(&"cell_size", grid.cell_size)
	material.set_shader_parameter(&"tiles", _draw_tiles(grid.size))


## How many tiles cover the room. With an odd size, the first row or the last
## column has tiles half as big.
static func tile_count(cells: Vector2i) -> Vector2i:
	@warning_ignore("integer_division")
	return (cells + Vector2i.ONE * (TILE_CELLS - 1)) / TILE_CELLS


## Always the same ones for a room of this size. They are whole tiles and never
## touch each other.
static func details(cells: Vector2i) -> Dictionary[Vector2i, Detail]:
	@warning_ignore("integer_division")
	var whole_columns: int = cells.x / TILE_CELLS
	var free: Array[Vector2i] = []
	for y: int in range(cells.y % TILE_CELLS, tile_count(cells).y):
		for x: int in whole_columns:
			free.append(Vector2i(x, y))
	@warning_ignore("integer_division")
	var wanted: int = free.size() / _TILES_PER_DETAIL
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = _SEED
	var chosen: Dictionary[Vector2i, Detail] = {}
	while chosen.size() < wanted and not free.is_empty():
		var tile: Vector2i = free[random.randi_range(0, free.size() - 1)]
		chosen[tile] = (Detail.VENT + chosen.size() % (Detail.size() - 1)) as Detail
		free = free.filter(func(other: Vector2i) -> bool:
				return maxi(absi(other.x - tile.x), absi(other.y - tile.y)) > 1)
	return chosen


## One pixel for each tile, as the shader reads it.
static func _draw_tiles(cells: Vector2i) -> ImageTexture:
	var count: Vector2i = tile_count(cells)
	var special: Dictionary[Vector2i, Detail] = details(cells)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = _SEED
	var image: Image = Image.create_empty(count.x, count.y, false, Image.FORMAT_RGB8)
	for y: int in count.y:
		for x: int in count.x:
			var detail: Detail = special.get(Vector2i(x, y), Detail.NONE)
			image.set_pixel(x, y, Color8(detail, random.randi_range(0, 3), random.randi_range(0, 255)))
	return ImageTexture.create_from_image(image)
