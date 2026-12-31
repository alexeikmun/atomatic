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


func test_flavor_control_levels() -> void:
	var simulation: Simulation = new_simulation()
	var generator: GeneratorSim = generator_of(simulation)
	for level: int in 6:
		learn(simulation, &"flavor_control", level)
		generator.set_up_chance(1.0)
		check(is_equal_approx(generator.up_chance, 0.5 + level * 0.1), "level %d maximum" % level)
		generator.set_up_chance(0.0)
		check(is_equal_approx(generator.up_chance, 0.5 - level * 0.1), "level %d minimum" % level)
	learn(simulation, &"flavor_control", 99)
	check_equal(generator.slider_range, 50, "level is capped")
	learn(simulation, &"flavor_control", 0)
	check_equal(generator.up_chance, 0.5, "losing levels pulls the chance back")


func test_level_five_allows_a_single_type() -> void:
	for chance: float in [0.0, 1.0]:
		_spawned.clear()
		var simulation: Simulation = _watched_simulation(_roomy_config())
		learn(simulation, &"flavor_control", 5)
		generator_of(simulation).set_up_chance(chance)
		run_seconds(simulation, 500.0)
		var wanted: StringName = &"quark_up" if chance == 1.0 else &"quark_down"
		check_equal(_spawned, {wanted: 500} as Dictionary[StringName, int], "chance %s" % chance)


func test_full_storage_skips_the_spawn() -> void:
	var simulation: Simulation = _watched_simulation(CONFIG)
	var storage: ItemBuffer = generator_of(simulation).storage
	storage.add(&"quark_up", 10)
	run_seconds(simulation, 200.0)
	check_equal(storage.count(&"quark_up"), 10, "full type stays at 10")
	check_equal(storage.count(&"quark_down"), 10, "other type still fills to 10")
	check(not _spawned.has(&"quark_up"), "no up quark was spawned")
	check_equal(_spawned[&"quark_down"], 10, "only as many down quarks as fit")
	check_equal(_total(_spawned) + _total(_skipped), 200, "every second spawned or skipped")


func test_taking_quarks_makes_room() -> void:
	var simulation: Simulation = _watched_simulation(CONFIG)
	run_seconds(simulation, 200.0)
	check_equal(_total(_spawned), 20, "stops when both are full")
	check_equal(simulation.take_all(generator_of(simulation)), 20, "collected by hand")
	run_seconds(simulation, 5.0)
	check_equal(_total(_spawned), 25, "spawns again")


func test_reports_blocked_items() -> void:
	var generator: GeneratorSim = generator_of(new_simulation())
	generator.blocked_changed.connect(_on_blocked_changed)
	generator.storage.add(&"quark_up", 9)
	check(generator.blocked_items.is_empty(), "free at first")
	check_equal(_blocked_changes, 0, "no signal without a change")
	generator.storage.add(&"quark_up", 1)
	check_equal(generator.blocked_items, [&"quark_up"] as Array[StringName], "up is full")
	generator.storage.add(&"quark_down", 10)
	check_equal(generator.blocked_items.size(), 2, "both are full")
	generator.storage.remove(&"quark_up", 5)
	check_equal(generator.blocked_items, [&"quark_down"] as Array[StringName], "down is still full")
	generator.storage.remove(&"quark_down", 5)
	check(generator.blocked_items.is_empty(), "free again")
	check_equal(_blocked_changes, 4, "one signal per change")


func _on_blocked_changed() -> void:
	_blocked_changes += 1


func _roomy_config() -> GameConfig:
	var config: GameConfig = editable_config()
	for limit: ItemAmount in (definition_of(config, GENERATOR) as GeneratorDef).storage:
		limit.count = 1_000_000
	return config


func _watched_simulation(config: GameConfig) -> Simulation:
	var simulation: Simulation = new_simulation(config)
	generator_of(simulation).quark_spawned.connect(_on_spawned)
	generator_of(simulation).spawn_skipped.connect(_on_skipped)
	return simulation


func _on_spawned(item_id: StringName, count: int) -> void:
	_spawned[item_id] = _spawned.get(item_id, 0) + count


func _on_skipped(item_id: StringName) -> void:
	_skipped[item_id] = _skipped.get(item_id, 0) + 1


func _total(counts: Dictionary[StringName, int]) -> int:
	var sum: int = 0
	for amount: int in counts.values():
		sum += amount
	return sum
