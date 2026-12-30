extends TestCase

var _spawned: Dictionary[StringName, int] = {}
var _skipped: Dictionary[StringName, int] = {}
var _blocked_changes: int = 0


func test_spawns_one_quark_per_second() -> void:
	var simulation: Simulation = _watched_simulation(CONFIG)
	run_steps(simulation, 19)
	check_equal(_total(_spawned), 0, "nothing before one second")
	run_steps(simulation, 1)
	check_equal(_total(_spawned), 1, "first quark at one second")
	run_seconds(simulation, 9.0)
	check_equal(_total(_spawned), 10, "ten quarks in ten seconds")


func test_even_odds_by_default() -> void:
	var simulation: Simulation = _watched_simulation(_roomy_config())
	run_seconds(simulation, 4000.0)
	var up_share: float = _spawned[&"quark_up"] / 4000.0
	check(absf(up_share - 0.5) < 0.03, "up share is %.3f" % up_share)


func test_bias_levels() -> void:
	var generator: GeneratorSim = generator_of(new_simulation())
	for level: int in 6:
		generator.set_bias_level(level)
		generator.set_up_chance(1.0)
		check(is_equal_approx(generator.up_chance, 0.5 + level * 0.1), "level %d maximum" % level)
		generator.set_up_chance(0.0)
		check(is_equal_approx(generator.up_chance, 0.5 - level * 0.1), "level %d minimum" % level)
	generator.set_bias_level(99)
	check_equal(generator.bias_level, 5, "level is capped")
	generator.set_bias_level(0)
	check_equal(generator.up_chance, 0.5, "losing levels pulls the chance back")


func test_level_five_allows_a_single_type() -> void:
	for chance: float in [0.0, 1.0]:
		_spawned.clear()
		var simulation: Simulation = _watched_simulation(_roomy_config())
		generator_of(simulation).set_bias_level(5)
		generator_of(simulation).set_up_chance(chance)
		run_seconds(simulation, 500.0)
		var wanted: StringName = &"quark_up" if chance == 1.0 else &"quark_down"
		check_equal(_spawned, {wanted: 500} as Dictionary[StringName, int], "chance %s" % chance)


func test_full_buffer_skips_the_spawn() -> void:
	var simulation: Simulation = _watched_simulation(CONFIG)
	var assembler: AssemblerSim = assembler_of(simulation)
	assembler.inputs.add(&"quark_up", 20)
	run_seconds(simulation, 200.0)
	check_equal(assembler.inputs.count(&"quark_up"), 20, "full type stays at 20")
	check_equal(assembler.inputs.count(&"quark_down"), 20, "other type still fills to 20")
	check(not _spawned.has(&"quark_up"), "no up quark was spawned")
	check_equal(_spawned[&"quark_down"], 20, "only as many down quarks as fit")
	check_equal(_total(_spawned) + _total(_skipped), 200, "every second spawned or skipped")


func test_travelling_quarks_hold_their_place() -> void:
	var assembler: AssemblerSim = assembler_of(new_simulation())
	assembler.inputs.add(&"quark_up", 18)
	check(assembler.send(&"quark_up", 30), "19th fits")
	check(assembler.send(&"quark_up", 30), "20th fits")
	check(not assembler.send(&"quark_up", 30), "21st is refused while two travel")
	check(assembler.send(&"quark_down", 30), "other type is unaffected")
	for i: int in 29:
		assembler.tick()
	check_equal(assembler.inputs.count(&"quark_up"), 18, "still travelling")
	assembler.tick()
	check_equal(assembler.inputs.count(&"quark_up"), 20, "arrived")
	check_equal(assembler.in_transit_count(&"quark_up"), 0, "tube is empty")


func test_reports_blocked_items() -> void:
	var simulation: Simulation = new_simulation()
	var generator: GeneratorSim = generator_of(simulation)
	var inputs: ItemBuffer = assembler_of(simulation).inputs
	generator.blocked_changed.connect(_on_blocked_changed)
	run_steps(simulation, 5)
	check(generator.blocked_items.is_empty(), "free at first")
	check_equal(_blocked_changes, 0, "no signal without a change")
	inputs.add(&"quark_up", 20)
	run_steps(simulation, 5)
	check_equal(generator.blocked_items, [&"quark_up"] as Array[StringName], "up is full")
	inputs.add(&"quark_down", 20)
	run_steps(simulation, 5)
	check_equal(generator.blocked_items.size(), 2, "both are full")
	inputs.remove(&"quark_up", 5)
	inputs.remove(&"quark_down", 5)
	run_steps(simulation, 1)
	check(generator.blocked_items.is_empty(), "free again")
	check_equal(_blocked_changes, 3, "one signal per change")


func _on_blocked_changed() -> void:
	_blocked_changes += 1


func _roomy_config() -> GameConfig:
	var config: GameConfig = editable_config()
	(config.layout.placements[1].machine as AssemblerDef).input_capacity = 1_000_000
	return config


func _watched_simulation(config: GameConfig) -> Simulation:
	var simulation: Simulation = new_simulation(config)
	generator_of(simulation).quark_spawned.connect(_on_spawned)
	generator_of(simulation).spawn_skipped.connect(_on_skipped)
	return simulation


func _on_spawned(item_id: StringName, _seconds: float) -> void:
	_spawned[item_id] = _spawned.get(item_id, 0) + 1


func _on_skipped(item_id: StringName) -> void:
	_skipped[item_id] = _skipped.get(item_id, 0) + 1


func _total(counts: Dictionary[StringName, int]) -> int:
	var sum: int = 0
	for amount: int in counts.values():
		sum += amount
	return sum
