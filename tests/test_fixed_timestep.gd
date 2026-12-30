extends TestCase


func test_same_result_at_any_frame_rate() -> void:
	var reference: Dictionary = _play_with_frames([1.0 / 60.0])
	check_equal(reference["tick"], 1200, "60 seconds at 20 ticks per second")
	for fps: int in [10, 24, 30, 144, 240, 1000]:
		check_equal(_play_with_frames([1.0 / fps]), reference, "%d fps" % fps)
	check_equal(_play_with_frames([0.004, 0.3, 0.016, 0.05, 0.13]), reference, "uneven frames")


func test_leftover_time_is_kept() -> void:
	var simulation: Simulation = new_simulation()
	simulation.advance(0.03)
	check_equal(simulation.tick_count, 0, "less than one step")
	simulation.advance(0.03)
	check_equal(simulation.tick_count, 1, "two frames make one step")
	simulation.advance(0.04)
	check_equal(simulation.tick_count, 2, "leftover counts toward the next step")


func test_long_freeze_is_limited() -> void:
	var simulation: Simulation = new_simulation()
	simulation.advance(3600.0)
	check_equal(simulation.tick_count, 20, "one hour freeze runs one second")
	simulation.advance(-5.0)
	check_equal(simulation.tick_count, 20, "negative time is ignored")


## Plays 60 seconds with the given repeating frame times.
func _play_with_frames(frame_times: Array[float]) -> Dictionary:
	var config: GameConfig = editable_config()
	config.starting_coins = 10.0
	var simulation: Simulation = new_simulation(config)
	simulation.buy(&"electron_generator")
	var elapsed: float = 0.0
	var frame: int = 0
	while elapsed < 60.0 - 1.0e-6:
		var delta: float = minf(frame_times[frame % frame_times.size()], 60.0 - elapsed)
		simulation.advance(delta)
		elapsed += delta
		frame += 1
	return simulation.save_state()
