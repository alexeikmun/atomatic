extends TestCase
## The clock only reads the simulation, for the progress bars in the panels.


func test_fills_smoothly_until_the_next_quark() -> void:
	var simulation: Simulation = new_simulation()
	var generator: GeneratorSim = \
			simulation.find_machine(&"quark_generator_1") as GeneratorSim
	var clock: ProductionClock = ProductionClock.new(
			simulation, generator, generator.definition.spawn_interval)
	var spawns: Array[int] = [0]
	generator.quark_spawned.connect(func(_item_id: StringName) -> void: spawns[0] += 1)
	var frame: float = 1.0 / 144.0
	var last: float = 0.0
	var restarts: int = 0
	var went_back: bool = false
	var highest: float = 0.0
	for i: int in 144 * 3 + 72:
		var spawns_before: int = spawns[0]
		simulation.advance(frame)
		var progress: float = clock.advance(frame)
		highest = maxf(highest, progress)
		if spawns[0] > spawns_before:
			restarts += 1
		elif progress < last:
			went_back = true
		last = progress
	check_equal(restarts, 3, "restarts with every quark")
	check(not went_back, "never moves back between quarks")
	check(highest > 0.98, "gets full before a quark appears")
	check(absf(last - 0.5) < 0.06, "half full after half an interval")


func test_reading_it_changes_nothing() -> void:
	var watched: Simulation = new_simulation()
	var plain: Simulation = new_simulation()
	var generator: GeneratorSim = watched.find_machine(&"quark_generator_1") as GeneratorSim
	var clock: ProductionClock = ProductionClock.new(
			watched, generator, generator.definition.spawn_interval)
	for i: int in 600:
		watched.advance(1.0 / 60.0)
		plain.advance(1.0 / 60.0)
		clock.advance(1.0 / 60.0)
	check_equal(watched.save_state(), plain.save_state(), "same state")
