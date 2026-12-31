extends TestCase


func test_same_result_at_any_frame_rate() -> void:
	var expected: Dictionary = _play_with_frames([1.0 / 60.0])
	check_equal(expected["tick"], 1200, "60 seconds at 20 ticks per second")
	for fps: int in [10, 24, 30, 144, 240, 1000]:
		check_equal(_play_with_frames([1.0 / fps]), expected, "%d fps" % fps)
	check_equal(_play_with_frames([0.004, 0.3, 0.016, 0.05, 0.13]), expected, "uneven frames")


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


func test_debug_speed_runs_more_steps_with_the_same_result() -> void:
	var normal: Simulation = new_simulation()
	run_seconds(normal, 60.0)
	for speed: int in [5, 20]:
		var fast: Simulation = new_simulation()
		fast.speed = speed
		for frame: int in roundi(60.0 * 60.0 / speed):
			fast.advance(1.0 / 60.0)
		check_equal(fast.save_state(), normal.save_state(), "%dx" % speed)
	var simulation: Simulation = new_simulation()
	simulation.speed = 0
	check_equal(simulation.speed, 1, "speed cannot go below 1")
	check(not simulation.save_state().has("speed"), "speed is not saved")


## Plays 60 seconds with the given repeating frame times.
func _play_with_frames(frame_times: Array[float]) -> Dictionary:
	var config: GameConfig = editable_config()
	config.starting_coins = 900.0
	var simulation: Simulation = new_simulation(config)
	simulation.build(GENERATOR, Vector2i(3, 1), 0, ALIEN)
	var elapsed: float = 0.0
	var frame: int = 0
	while elapsed < 60.0 - 1.0e-6:
		var delta: float = minf(frame_times[frame % frame_times.size()], 60.0 - elapsed)
		simulation.advance(delta)
		elapsed += delta
		frame += 1
	return simulation.save_state()
