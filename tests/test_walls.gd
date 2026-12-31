extends TestCase

const Kind := WallPlan.Kind


func test_the_walls_never_change() -> void:
	var grid: FloorGrid = FloorGrid.new(CONFIG.layout.grid_size, CONFIG.layout.cell_size)
	check_equal(_kinds(WallPlan.new(grid)), _kinds(WallPlan.new(grid)), "the same each time")


func test_each_detail_is_there_once() -> void:
	var grid: FloorGrid = FloorGrid.new(CONFIG.layout.grid_size, CONFIG.layout.cell_size)
	var plan: WallPlan = WallPlan.new(grid)
	var seen: Array = []
	for panel: WallPlan.Section in plan.back + plan.left + plan.right:
		seen.append(panel.kind)
	for kind: Kind in [Kind.CABLES, Kind.GAUGE, Kind.VENT, Kind.PATCH, Kind.PHOTO]:
		check_equal(seen.count(kind), 1, "one of kind %d" % kind)
	check(is_zero_approx(plan.dock.middle), "the trader stops in the middle")


func test_walls_fit_any_room() -> void:
	for y: int in range(1, 20):
		for x: int in range(1, 20):
			var plan: WallPlan = WallPlan.new(FloorGrid.new(Vector2i(x, y), 1.0))
			_check_wall(plan.back, x)
			_check_wall(plan.front, x)
			_check_wall(plan.left, y)
			_check_wall(plan.right, y)
			check_equal(plan.dock != null, x >= 2, "a dock in %d x %d" % [x, y])
			for panel: WallPlan.Section in plan.back:
				if plan.is_by_dock(plan.back, panel):
					check(panel.kind == Kind.PLAIN, "clean beside the dock")


func _check_wall(wall: Array[WallPlan.Section], length: float) -> void:
	var from: float = -length * 0.5
	for panel: WallPlan.Section in wall:
		check(is_equal_approx(panel.middle - panel.width * 0.5, from), "no gaps")
		check(panel.is_whole or panel.kind == Kind.PLAIN, "nothing on narrow panels")
		from += panel.width
	check(is_equal_approx(from, length * 0.5), "covers the wall")


func _kinds(plan: WallPlan) -> Array:
	return (plan.back + plan.front + plan.left + plan.right).map(
			func(panel: WallPlan.Section) -> int: return panel.kind)
