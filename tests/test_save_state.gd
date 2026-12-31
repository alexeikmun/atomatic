extends TestCase


func test_round_trip_through_json() -> void:
	var original: Simulation = _played_simulation(CONFIG)
	var restored: Simulation = _reload(original, CONFIG)
	check_equal(_as_json(restored), _as_json(original), "state after loading")
	check_equal(restored.machines().size(), 5, "bought machines are back")
	var third: SimMachine = restored.find_machine(&"quark_generator_3")
	check_equal(third.footprint.cell, Vector2i(4, 6), "third generator is in its cell")
	check_equal(third.footprint.turns, 3, "and still turned")
	check_equal((third as GeneratorSim).storage.total(),
			(original.find_machine(&"quark_generator_3") as GeneratorSim).storage.total(),
			"with its contents")
	check_number(restored.shop.next_cost(CONFIG.find_offer(GENERATOR)), "1.6e3",
			"cost keeps doubling")


func test_loaded_game_continues_the_same_way() -> void:
	var original: Simulation = _played_simulation(CONFIG)
	var restored: Simulation = _reload(original, CONFIG)
	run_seconds(original, 30.0)
	run_seconds(restored, 30.0)
	check_equal(_as_json(restored), _as_json(original), "same future, random rolls included")


func test_only_stable_ids_are_saved() -> void:
	var text: String = _as_json(_played_simulation(CONFIG))
	for forbidden: String in ["res://", "uid://", ".tres", ".gd", "MACHINE_", "slot"]:
		check(not text.contains(forbidden), "save contains '%s'" % forbidden)
	for id: String in ["quark_up", "proton", "quark_generator", "quark_generator_1",
			"craft_proton"]:
		check(text.contains('"%s"' % id), "save should contain '%s'" % id)


func test_inventory_keeps_its_arrangement() -> void:
	var simulation: Simulation = new_simulation()
	simulation.inventory.expand_to(12)
	simulation.inventory.slot(2).add(&"proton", 40)
	simulation.inventory.slot(11).add(&"proton", 7)
	var restored: Inventory = _reload(simulation, CONFIG).inventory
	check_equal(restored.slot_count(), 12, "extra slots are kept")
	check_equal(restored.slot(2).amount, 40, "first stack in place")
	check_equal(restored.slot(11).amount, 7, "second stack in place")
	check_equal(restored.total(), 47, "nothing else")


func test_unlocked_tubes_are_saved() -> void:
	var simulation: Simulation = new_simulation()
	check(not _reload(simulation, CONFIG).tubes_unlocked, "locked")
	simulation.tubes_unlocked = true
	check(_reload(simulation, CONFIG).tubes_unlocked, "unlocked")


func test_craft_in_progress_is_saved() -> void:
	var config: GameConfig = editable_config()
	for recipe: RecipeDef in (definition_of(config, ASSEMBLER) as AssemblerDef).recipes:
		recipe.craft_time = 1.0
	var simulation: Simulation = new_simulation(config)
	assembler_of(simulation).inputs.add(&"quark_up", 2)
	assembler_of(simulation).inputs.add(&"quark_down", 1)
	assembler_of(simulation).craft()
	run_steps(simulation, 15)
	var restored: Simulation = _reload(simulation, config)
	run_steps(restored, 4)
	check_equal(assembler_of(restored).tray.total(), 0, "not finished yet")
	run_steps(restored, 1)
	check_equal(assembler_of(restored).tray.count(&"proton"), 1, "finishes on time")


func test_selected_recipe_is_saved() -> void:
	var simulation: Simulation = new_simulation()
	check_equal(assembler_of(_reload(simulation, CONFIG)).selected_recipe.id, &"proton", "default")
	assembler_of(simulation).select_recipe(&"neutron")
	check_equal(assembler_of(_reload(simulation, CONFIG)).selected_recipe.id, &"neutron", "neutrons")
	for bad: Dictionary in [{}, {"selected_recipe": "gold"}, {"selected_recipe": 7}]:
		assembler_of(simulation).load_state(bad, CONFIG)
		check_equal(assembler_of(simulation).selected_recipe.id, &"proton", "from %s" % bad)


func test_damaged_places_get_a_free_one() -> void:
	var original: Simulation = new_simulation()
	generator_of(original).storage.add(&"quark_up", 6)
	var data: Dictionary = JSON.parse_string(_as_json(original))
	for bad: Variant in [null, {}, {"cell": [1]}, {"cell": ["a", {}]}, {"cell": [-3, 1]},
			{"cell": [900, 900]}, {"cell": [11, 1]}, {"cell": [11, 3]}]:
		data["machines"][1]["place"] = bad
		var restored: Simulation = Simulation.new(CONFIG, SEED)
		restored.load_state(data)
		check_equal(restored.machines().size(), 3, "all machines after %s" % bad)
		check_equal(generator_of(restored).storage.count(&"quark_up"), 6, "contents are kept")
		for machine: SimMachine in restored.machines():
			check_equal(BuildRules.check_place(machine.footprint, restored.footprints(machine),
					restored.grid, BuildRules.NO_ALIEN, 0.0), BuildRules.Result.OK,
					"%s stands well after %s" % [machine.instance_id, bad])


func test_unknown_ids_and_bad_values_are_ignored() -> void:
	var simulation: Simulation = new_simulation()
	simulation.load_state({
		"tick": "soon", "rng_state": [],
		"inventory": [{"item": "unobtainium", "count": 3}, {"item": "proton", "count": 999},
				{"item": "neutron", "count": -2}, {}],
		"wallet": {"coins": "lots", "total_earned": "-5e0"},
		"goals": {"escape": 1, "craft_proton": -4},
		"machines": [
			7, {}, {"instance": "death_ray_1", "machine": "death_ray"},
			{"instance": "quark_generator_1", "machine": "nucleon_assembler"},
			{"instance": "nucleon_assembler_1", "machine": "nucleon_assembler",
					"state": {"inputs": {"quark_up": 500, "quark_down": "x"}, "recipe": "gold"}},
		],
	})
	check_equal(simulation.machines().size(), 3, "no unknown machines")
	check_equal(simulation.inventory.total(), 99, "stack limit still applies")
	check(simulation.wallet.coins.is_zero(), "bad coins keep the default")
	check_equal(assembler_of(simulation).inputs.count(&"quark_up"), 20, "input limit applies")
	check_equal(simulation.goals.small_goals().size(), 3, "goals are untouched")
	run_seconds(simulation, 5.0)
	check_equal(simulation.tick_count, 100, "still runs")


## Three generators, one moved, items everywhere and some progress.
func _played_simulation(config: GameConfig) -> Simulation:
	var simulation: Simulation = new_simulation(config)
	simulation.wallet.earn(BigNumber.from_float(1233.25))
	simulation.build(GENERATOR, Vector2i(3, 1), 0, ALIEN)
	simulation.build(GENERATOR, Vector2i(8, 6), 3, ALIEN)
	run_seconds(simulation, 25.35)
	var assembler: AssemblerSim = assembler_of(simulation)
	simulation.take_all(generator_of(simulation))
	simulation.deposit_all(assembler)
	simulation.take(simulation.find_machine(&"quark_generator_2"), &"quark_up")
	simulation.move(simulation.find_machine(&"quark_generator_3"), Vector2i(4, 6), 3, ALIEN)
	assembler.craft()
	assembler.select_recipe(&"neutron")
	assembler.craft()
	assembler.select_recipe(&"proton")
	simulation.take_all(assembler)
	assembler.craft()
	run_seconds(simulation, 3.0)
	generator_of(simulation).set_bias_level(3)
	generator_of(simulation).set_up_chance(0.7)
	return simulation


func _reload(simulation: Simulation, config: GameConfig) -> Simulation:
	var parsed: Dictionary = JSON.parse_string(_as_json(simulation))
	# A different seed proves that the random state comes from the save.
	var restored: Simulation = Simulation.new(config, SEED + 1)
	restored.load_state(parsed)
	return restored


func _as_json(simulation: Simulation) -> String:
	return JSON.stringify(simulation.save_state(), "", true, true)
