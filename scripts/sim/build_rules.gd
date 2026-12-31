class_name BuildRules
## Decides where machines may stand.

enum Result {
	OK,
	UNKNOWN_MACHINE,
	LOCKED,  ## Its research is not finished.
	FIXED,  ## This machine cannot be moved.
	NOT_ENOUGH_COINS,
	OUTSIDE_ROOM,
	OVERLAP,
	ON_ALIEN,
	ACCESS_BLOCKED,  ## Something is where the alien would use it.
	BLOCKS_ACCESS,  ## It stands where the alien uses another machine.
	UNREACHABLE,  ## The alien could no longer walk to every machine.
}

## For when nobody is in the room, such as while loading.
const NO_ALIEN: Vector2 = Vector2.INF

const _STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


## Checks a place against the other machines. The alien is a circle, with its
## position in meters.
static func check_place(
		place: Footprint, others: Array[Footprint], grid: FloorGrid,
		alien: Vector2, alien_radius: float
) -> Result:
	var area: Rect2i = place.area()
	if not grid.has_area(area):
		return Result.OUTSIDE_ROOM
	for other: Footprint in others:
		if area.intersects(other.area()):
			return Result.OVERLAP
	var has_alien: bool = alien.is_finite()
	if has_alien and _touches(area, grid.to_cells(alien), alien_radius / grid.cell_size):
		return Result.ON_ALIEN
	for cell: Vector2i in place.access_cells():
		if not is_free(cell, others, grid):
			return Result.ACCESS_BLOCKED
	for other: Footprint in others:
		for cell: Vector2i in other.access_cells():
			if area.has_point(cell):
				return Result.BLOCKS_ACCESS
	var everything: Array[Footprint] = others.duplicate()
	everything.append(place)
	var start: Vector2i = Vector2i(grid.to_cells(alien).floor()) if has_alien \
			else _walkable_cell(everything, grid)
	return Result.OK if _reaches_all(start, everything, grid) else Result.UNREACHABLE


## Whether a cell is inside the room and has no machine on it.
static func is_free(cell: Vector2i, machines: Array[Footprint], grid: FloorGrid) -> bool:
	if not grid.has_cell(cell):
		return false
	for machine: Footprint in machines:
		if machine.area().has_point(cell):
			return false
	return true


## The first allowed place, row by row from the back. Null if there is none.
static func find_place(
		definition: MachineDef, others: Array[Footprint], grid: FloorGrid
) -> Footprint:
	for turns: int in 4:
		for y: int in grid.size.y:
			for x: int in grid.size.x:
				var place: Footprint = Footprint.new(definition, Vector2i(x, y), turns)
				if check_place(place, others, grid, NO_ALIEN, 0.0) == Result.OK:
					return place
	return null


## Where the alien can stand and walk to every machine, closest to a point. All
## positions are in meters.
static func nearest_free_spot(
		wanted: Vector2, machines: Array[Footprint], grid: FloorGrid, alien_radius: float
) -> Vector2:
	var is_blocked: bool = machines.any(func(machine: Footprint) -> bool:
		return _touches(machine.area(), grid.to_cells(wanted), alien_radius / grid.cell_size))
	if not is_blocked and _reaches_all(
			Vector2i(grid.to_cells(wanted).floor()), machines, grid):
		return wanted
	var best: Vector2 = wanted
	var best_distance: float = INF
	for cell: Vector2i in _reachable(_walkable_cell(machines, grid), machines, grid):
		var spot: Vector2 = grid.to_meters(Vector2(cell) + Vector2(0.5, 0.5))
		if spot.distance_to(wanted) < best_distance:
			best = spot
			best_distance = spot.distance_to(wanted)
	return best


## Where the alien uses the first machine that needs it, or else any free cell.
static func _walkable_cell(machines: Array[Footprint], grid: FloorGrid) -> Vector2i:
	for machine: Footprint in machines:
		if not machine.access_cells().is_empty():
			return machine.access_cells()[0]
	for y: int in grid.size.y:
		for x: int in grid.size.x:
			if is_free(Vector2i(x, y), machines, grid):
				return Vector2i(x, y)
	return Vector2i.ZERO


static func _touches(area: Rect2i, point: Vector2, radius: float) -> bool:
	var nearest: Vector2 = point.clamp(Vector2(area.position), Vector2(area.end))
	return nearest.distance_to(point) < radius


static func _reaches_all(start: Vector2i, machines: Array[Footprint], grid: FloorGrid) -> bool:
	var reached: Dictionary[Vector2i, bool] = _reachable(start, machines, grid)
	for machine: Footprint in machines:
		for cell: Vector2i in machine.access_cells():
			if not reached.has(cell):
				return false
	return true


## Walks over free cells, never diagonally between two machines.
static func _reachable(
		start: Vector2i, machines: Array[Footprint], grid: FloorGrid
) -> Dictionary[Vector2i, bool]:
	var closed: Dictionary[Vector2i, bool] = {}
	for machine: Footprint in machines:
		var area: Rect2i = machine.area()
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				closed[Vector2i(x, y)] = true
	var reached: Dictionary[Vector2i, bool] = {start: true}
	var waiting: Array[Vector2i] = [start]
	while not waiting.is_empty():
		var cell: Vector2i = waiting.pop_back()
		for step: Vector2i in _STEPS:
			var next: Vector2i = cell + step
			if grid.has_cell(next) and not closed.has(next) and not reached.has(next):
				reached[next] = true
				waiting.append(next)
	return reached
