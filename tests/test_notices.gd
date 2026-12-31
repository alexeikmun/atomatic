extends TestCase
## Where the cards go, and how many fit.

const Edge := FreeSpot.Edge
const SCREEN: Rect2 = Rect2(14.0, 14.0, 1679.0, 932.0)
const WIDTH: float = 350.0
const GAP: float = 10.0


func test_settings_make_sense() -> void:
	check(CONFIG.notices.seconds > 0.0, "a card can be read")
	check(CONFIG.notices.max_visible > 0, "at least one is shown")
	check(CONFIG.notices.merge_seconds >= 0.0, "sounds can be merged")


func test_an_empty_screen_uses_the_right_edge() -> void:
	var spot: FreeSpot = _find([])
	check_equal(spot.side, Edge.RIGHT, "side")
	check_equal(spot.area, Rect2(1343.0, 14.0, 350.0, 932.0), "all of the edge")


func test_it_starts_below_the_counters() -> void:
	var spot: FreeSpot = _find([Rect2(1500.0, 14.0, 193.0, 52.0)])
	check_equal(spot.area, Rect2(1343.0, 76.0, 350.0, 870.0), "with a gap")
	var short: FreeSpot = _find([Rect2(1500.0, 14.0, 193.0, 52.0), Rect2(1200.0, 600.0, 400.0, 346.0)])
	check_equal(short.area, Rect2(1343.0, 76.0, 350.0, 514.0), "and above a panel")


func test_a_busy_right_side_moves_it() -> void:
	var panel: Rect2 = Rect2(900.0, 100.0, 793.0, 846.0)
	check_equal(_find([panel]).side, Edge.LEFT, "to the left")
	var goals: Rect2 = Rect2(20.0, 18.0, 270.0, 170.0)
	check_equal(_find([panel, goals]).area, Rect2(14.0, 198.0, 350.0, 748.0), "below the goals")
	check_equal(_find([goals], Edge.LEFT).side, Edge.LEFT, "it does not jump back while it fits")
	check_equal(_find([SCREEN]).area.size.y, 0.0, "nowhere under a full window")


func test_it_never_covers_anything() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = SEED
	for round_number: int in 400:
		var taken: Array[Rect2] = []
		for i: int in random.randi_range(1, 8):
			taken.append(Rect2(random.randf_range(0.0, 1500.0), random.randf_range(0.0, 850.0),
					random.randf_range(20.0, 700.0), random.randf_range(20.0, 500.0)))
		var area: Rect2 = _find(taken).area
		check(SCREEN.grow(0.01).encloses(area), "%d: on the screen" % round_number)
		for block: Rect2 in taken:
			check(area.size.y == 0.0 or not area.grow(-0.01).intersects(block), "%d: free" % round_number)


func test_how_many_fit() -> void:
	var heights: Array[float] = [150.0, 160.0, 170.0, 100.0]
	for expected: Array in [[1000.0, 3], [500.0, 3], [499.0, 2], [320.0, 2], [319.0, 1], [149.0, 0], [0.0, 0]]:
		check_equal(FreeSpot.fitting(heights, expected[0], GAP, 3), expected[1], "in %s" % expected[0])
	check_equal(FreeSpot.fitting([], 500.0, GAP, 3), 0, "no cards")


func _find(taken: Array[Rect2], preferred: Edge = Edge.RIGHT) -> FreeSpot:
	return FreeSpot.find(SCREEN, taken, WIDTH, 300.0, GAP, preferred)
