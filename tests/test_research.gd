extends TestCase

const Result := ResearchSim.Result
const FLOW: StringName = &"quark_flow"
const STORAGE: StringName = &"quark_storage"
const FLAVOR: StringName = &"flavor_control"
const CLUSTERS: StringName = &"quark_clusters"
const GLUON: StringName = &"gluon_binding"


func test_the_tree_is_sound() -> void:
	var tree: ResearchTreeDef = CONFIG.research
	for node: ResearchNodeDef in tree.nodes:
		check(tree.tabs.any(func(tab: ResearchTabDef) -> bool: return tab.id == node.tab_id),
				"%s is in a tab" % node.id)
		check(node.icon != null, "%s has an icon" % node.id)
		check(not node.is_known or (node.base_cost > 0.0 and node.seconds > 0.0
				and node.max_level > 0 and _does_something(node)), "%s is complete" % node.id)
		for requirement: ResearchRequirement in node.requirements:
			var needed: ResearchNodeDef = tree.find_node(requirement.node_id)
			check(needed != null and needed.is_known and requirement.level <= needed.max_level,
					"%s can be unlocked" % node.id)
			check(needed.tab_id == node.tab_id and needed.position.x < node.position.x,
					"%s is to the right of what it needs" % node.id)
		for other: ResearchNodeDef in tree.nodes_in(node.tab_id):
			check(other == node or other.position != node.position, "%s has its own place" % node.id)


## It changes a number, or lets a machine be built.
func _does_something(node: ResearchNodeDef) -> bool:
	return not node.effects.is_empty() or CONFIG.layout.offers.any(
			func(offer: ShopOfferDef) -> bool: return offer.machine.needed_research == node.id)


func test_only_upgrades_show_levels() -> void:
	for node: ResearchNodeDef in CONFIG.research.nodes:
		var is_machine: bool = CONFIG.find_offer(node.id) != null
		check_equal(node.shows_levels(), node.is_known and not is_machine, "%s" % node.id)


func test_numbers_from_the_design() -> void:
	# Cost of each level, then the seconds.
	var expected: Dictionary[StringName, Array] = {
		GENERATOR: [50, 10],
		ASSEMBLER: [150, 20],
		FLOW: [150, 270, 486, 875, 1575, 20],
		STORAGE: [100, 200, 400, 15],
		FLAVOR: [250, 400, 640, 1024, 1638, 30],
		CLUSTERS: [500, 1250, 3125, 45],
		GLUON: [800, 60],
		&"electron_generator": [1000, 60],
		&"storage_tier_1": [1200, 60],
		&"quark_tubes": [1000, 60],
		&"longer_hose": [100, 180, 324, 583, 1050, 15],
		&"better_drill": [150, 270, 486, 875, 1575, 20],
	}
	var simulation: Simulation = new_simulation()
	for node_id: StringName in expected:
		var node: ResearchNodeDef = CONFIG.research.find_node(node_id)
		check_equal(node.max_level, expected[node_id].size() - 1, "%s levels" % node_id)
		check_equal(node.seconds, float(expected[node_id][-1]), "%s time" % node_id)
		for level: int in node.max_level:
			learn(simulation, node_id, level)
			_check_coins(simulation.research.next_cost(node), expected[node_id][level],
					"%s %d" % [node_id, level + 1])


func test_needs_no_machines() -> void:
	var simulation: Simulation = Simulation.new(CONFIG, SEED)
	check(simulation.wallet.coins.is_zero(), "a new game has no coins")
	check_equal(simulation.research.check(GENERATOR), Result.NOT_ENOUGH_COINS, "only coins are missing")
	simulation.wallet.earn(BigNumber.from_float(50.0))
	check_equal(simulation.research.start(GENERATOR), Result.OK, "starts without any machine")


func test_costs_coins_at_the_start() -> void:
	var simulation: Simulation = _rich_simulation(249.0)
	var research: ResearchSim = simulation.research
	var node: ResearchNodeDef = CONFIG.research.find_node(FLOW)
	check_equal(research.start(FLOW), Result.OK, "starts")
	_check_coins(simulation.wallet.coins, 99, "150 less")
	_check_coins(simulation.wallet.total_earned, 249, "spending is not earning")
	run_seconds(simulation, 19.95)
	check_equal(research.level_of(FLOW), 0, "not before 20 seconds")
	check(research.progress() > 0.99, "nearly done")
	run_steps(simulation, 1)
	check_equal(research.level_of(FLOW), 1, "done after 20 seconds")
	check(research.active == null, "and idle")
	_check_coins(research.missing_coins(node), 171, "270 minus 99")
	check_equal(research.start(FLOW), Result.NOT_ENOUGH_COINS, "too expensive")
	_check_coins(simulation.wallet.coins, 99, "nothing was paid")


func test_one_at_a_time() -> void:
	var simulation: Simulation = _rich_simulation()
	var research: ResearchSim = simulation.research
	research.start(FLOW)
	var coins: BigNumber = simulation.wallet.coins
	check_equal(research.start(STORAGE), Result.BUSY, "another one")
	check_equal(research.start(FLOW), Result.BUSY, "the same one")
	check(simulation.wallet.coins.is_equal(coins), "nothing was paid")
	check_equal(research.active.id, FLOW, "still the first")
	run_seconds(simulation, 20.0)
	check_equal(research.start(STORAGE), Result.OK, "free again")


func test_requirements() -> void:
	var simulation: Simulation = _rich_simulation()
	var research: ResearchSim = simulation.research
	research.load_state({})
	for node_id: StringName in [FLOW, STORAGE, FLAVOR, CLUSTERS, ASSEMBLER, GLUON]:
		check_equal(research.start(node_id), Result.LOCKED, "%s at first" % node_id)
	learn(simulation, GENERATOR, 1)
	for node_id: StringName in [FLOW, STORAGE, ASSEMBLER]:
		check_equal(research.check(node_id), Result.OK, "%s needs the generator" % node_id)
	learn(simulation, FLOW, 1)
	check_equal(research.check(FLAVOR), Result.OK, "flavor needs flow 1")
	learn(simulation, FLOW, 2)
	check_equal(research.check(CLUSTERS), Result.LOCKED, "clusters need more than flow 2")
	check_equal(research.missing_requirements(
			CONFIG.research.find_node(CLUSTERS)).size(), 1, "and says so")
	learn(simulation, FLOW, 3)
	check_equal(research.check(CLUSTERS), Result.OK, "clusters need flow 3")
	check_equal(research.check(GLUON), Result.LOCKED, "gluons need the assembler")
	learn(simulation, ASSEMBLER, 1)
	check_equal(research.check(GLUON), Result.OK, "and only that")


func test_unknown_nodes_cannot_be_researched() -> void:
	var config: GameConfig = _config_with_unknown_node()
	var simulation: Simulation = new_simulation(config)
	for node: ResearchNodeDef in config.research.nodes:
		if node.is_known:
			learn(simulation, node.id, node.max_level)
	for node: ResearchNodeDef in config.research.nodes:
		check_equal(simulation.research.start(node.id),
				Result.MAX_LEVEL if node.is_known else Result.UNKNOWN, "%s" % node.id)
	check_equal(simulation.research.start(&"time_travel"), Result.UNKNOWN, "no such node")


func test_every_level_to_the_top() -> void:
	var simulation: Simulation = _rich_simulation()
	var levels: Array[int] = []
	simulation.research.completed.connect(func(_node: ResearchNodeDef, level: int) -> void:
		levels.append(level))
	for i: int in 5:
		check_equal(simulation.research.start(FLOW), Result.OK, "level %d" % (i + 1))
		run_seconds(simulation, 20.0)
	check_equal(levels, [1, 2, 3, 4, 5] as Array[int], "one level each")
	check_equal(simulation.research.start(FLOW), Result.MAX_LEVEL, "no sixth level")


func test_quark_flow() -> void:
	for level: int in 6:
		var simulation: Simulation = new_simulation(_roomy_config())
		learn(simulation, FLOW, level)
		run_seconds(simulation, 100.0)
		check_equal(generator_of(simulation).storage.total(), 100 + level * 20,
				"quarks in 100 s at level %d" % level)


func test_quark_storage() -> void:
	var simulation: Simulation = new_simulation()
	learn(simulation, STORAGE, 3)
	check_equal(generator_of(simulation).storage.capacity(&"quark_up"), 40, "generator up")
	check_equal(generator_of(simulation).storage.capacity(&"quark_down"), 40, "generator down")
	check_equal(generator_of(simulation).storage.capacity(&"proton"), 0, "still only quarks")
	check_equal(assembler_of(simulation).inputs.capacity(&"quark_up"), 50, "assembler input")
	check_equal(assembler_of(simulation).inputs.add(&"quark_up", 99), 50, "really fits")
	check_equal(assembler_of(simulation).tray.capacity(), 25, "assembler output")


func test_more_storage_unblocks_a_full_generator() -> void:
	var simulation: Simulation = new_simulation()
	run_seconds(simulation, 200.0)
	check_equal(generator_of(simulation).blocked_items.size(), 2, "full")
	learn(simulation, STORAGE, 1)
	check(generator_of(simulation).blocked_items.is_empty(), "room again")


func test_quark_clusters() -> void:
	for level: int in [0, 3]:
		var simulation: Simulation = new_simulation(_roomy_config())
		learn(simulation, CLUSTERS, level)
		var counts: Dictionary[int, int] = {}
		generator_of(simulation).quark_spawned.connect(func(_id: StringName, count: int) -> void:
			counts[count] = counts.get(count, 0) + 1)
		run_seconds(simulation, 4000.0)
		var share: float = counts.get(2, 0) / 4000.0
		check(absf(share - level * 0.1) < 0.03, "level %d: %.3f doubles" % [level, share])
		check_equal(generator_of(simulation).storage.total(),
				counts[1] + 2 * counts.get(2, 0), "all of them are stored")


func test_a_cluster_only_adds_what_fits() -> void:
	var simulation: Simulation = new_simulation()
	learn(simulation, CLUSTERS, 3)
	run_seconds(simulation, 400.0)
	check_equal(generator_of(simulation).storage.count(&"quark_up"), 10, "up")
	check_equal(generator_of(simulation).storage.count(&"quark_down"), 10, "down")


func test_gluon_binding_crafts_faster() -> void:
	var simulation: Simulation = new_simulation()
	var assembler: AssemblerSim = assembler_of(simulation)
	assembler.inputs.add(&"quark_up", 20)
	assembler.inputs.add(&"quark_down", 20)
	check_equal(assembler.seconds_per_craft(), 5.0, "normal pace")
	learn(simulation, GLUON, 1)
	check_equal(assembler.seconds_per_craft(), 2.0, "new pace")
	run_seconds(simulation, 1.95)
	check_equal(assembler.tray.total(), 0, "not yet")
	run_steps(simulation, 1)
	check_equal(assembler.tray.count(&"proton"), 1, "first after 2 s")
	assembler.select_recipe(&"neutron")
	run_seconds(simulation, 6.0)
	# The proton went to the inventory with the change.
	check_equal(assembler.tray.count(&"neutron"), 3, "three more in 6 s, of the selected recipe")


func test_auto_crafting_says_why_it_stopped() -> void:
	var simulation: Simulation = new_simulation()
	var assembler: AssemblerSim = assembler_of(simulation)
	learn(simulation, GLUON, 1)
	var changes: Array[int] = [0]
	assembler.auto_craft_changed.connect(func() -> void: changes[0] += 1)
	assembler.inputs.add(&"quark_up", 20)
	run_seconds(simulation, 2.0)
	check_equal(assembler.auto_stop, AssemblerSim.CraftResult.MISSING_INPUTS, "stopped")
	check_equal(assembler.auto_missing, {&"quark_down": 1} as Dictionary[StringName, int], "down")
	run_seconds(simulation, 5.0)
	check_equal(changes[0], 1, "says it once")
	assembler.inputs.add(&"quark_down", 1)
	run_steps(simulation, 1)
	check_equal(assembler.tray.total(), 1, "goes on at once")
	check_equal(assembler.auto_stop, AssemblerSim.CraftResult.OK, "nothing to say")
	assembler.inputs.remove(&"quark_up", 18)
	assembler.inputs.add(&"quark_down", 20)
	run_seconds(simulation, 2.0)
	check_equal(assembler.auto_missing, {&"quark_up": 2} as Dictionary[StringName, int], "up")
	assembler.tray.add(&"proton", 99)
	run_steps(simulation, 1)
	check_equal(assembler.auto_stop, AssemblerSim.CraftResult.TRAY_FULL, "output full")
	check(assembler.auto_missing.is_empty(), "and nothing about quarks")


func test_effects_reach_machines_built_later() -> void:
	var simulation: Simulation = _rich_simulation()
	for node_id: StringName in [FLOW, STORAGE, FLAVOR, CLUSTERS, GLUON]:
		learn(simulation, node_id, 1)
	simulation.build(GENERATOR, Vector2i(3, 6), 0, ALIEN)
	simulation.build(ASSEMBLER, Vector2i(8, 6), 0, ALIEN)
	var generator: GeneratorSim = simulation.find_machine(&"quark_generator_2") as GeneratorSim
	var assembler: AssemblerSim = simulation.find_machine(&"nucleon_assembler_2") as AssemblerSim
	check_equal([generator.extra_pace, generator.slider_range, generator.double_chance],
			[20, 10, 10], "generator")
	check_equal(generator.storage.capacity(&"quark_up"), 20, "generator storage")
	check_equal(assembler.seconds_per_craft(), 2.0, "assembler pace")
	check_equal(assembler.selected_recipe.id, &"proton", "on protons")
	check_equal(assembler.tray.capacity(), 15, "assembler output")


func test_saved_in_the_middle() -> void:
	var original: Simulation = _rich_simulation(5000.0)
	learn(original, STORAGE, 3)
	learn(original, GLUON, 1)
	generator_of(original).storage.add(&"quark_up", 40)
	assembler_of(original).inputs.add(&"quark_down", 50)
	assembler_of(original).tray.add(&"proton", 25)
	assembler_of(original).select_recipe(&"neutron")
	original.research.start(FLOW)
	run_seconds(original, 7.35)
	var text: String = JSON.stringify(original.save_state(), "", true, true)
	var restored: Simulation = Simulation.new(CONFIG, SEED + 1)
	restored.load_state(JSON.parse_string(text))
	check_equal(JSON.stringify(restored.save_state(), "", true, true), text, "same state")
	check_equal(generator_of(restored).storage.count(&"quark_up"), 40, "nothing is cut off")
	check_equal(assembler_of(restored).inputs.count(&"quark_down"), 50, "nor here")
	check_equal(assembler_of(restored).selected_recipe.id, &"neutron", "recipe")
	check_equal(restored.research.active.id, FLOW, "still going")
	var coins: BigNumber = restored.wallet.coins
	run_seconds(restored, 12.6)
	check_equal(restored.research.level_of(FLOW), 0, "not early")
	run_steps(restored, 1)
	check_equal(restored.research.level_of(FLOW), 1, "finishes on time")
	check(restored.wallet.coins.is_equal(coins), "without paying again")
	run_seconds(original, 12.65)
	check_equal(restored.save_state(), original.save_state(), "same future")


func test_damaged_saves() -> void:
	var research: ResearchSim = new_simulation(_config_with_unknown_node()).research
	for bad: Dictionary in [{}, {"levels": 3, "active": 4}, {"levels": {"gold": 2}, "active": "gold"},
			{"levels": {"quark_tubes": 1, "quark_flow": -2}, "active": "quark_tubes"},
			{"levels": {"quark_flow": "x"}, "ticks_left": 50}]:
		research.load_state(bad)
		check(research.active == null, "idle after %s" % bad)
		check_equal(research.save_state(), {"levels": {}}, "empty after %s" % bad)
	research.load_state({"levels": {"quark_flow": 99}, "active": "quark_flow"})
	check_equal(research.level_of(FLOW), 5, "level is capped")
	check(research.active == null, "nothing left to research")
	research.load_state({"active": "quark_flow", "ticks_left": 99999})
	check(is_equal_approx(research.seconds_left(), 20.0), "time is capped")


func _config_with_unknown_node() -> GameConfig:
	var config: GameConfig = editable_config()
	config.research.find_node(&"quark_tubes").is_known = false
	return config


func _check_coins(actual: BigNumber, expected: float, message: String) -> void:
	check(actual.is_equal(BigNumber.from_float(expected)),
			"%s: expected %s, got %s" % [message, expected, actual])


func _rich_simulation(coins: float = 1.0e6) -> Simulation:
	var simulation: Simulation = new_simulation()
	var amount: String = BigNumber.from_float(coins).to_save_string()
	simulation.wallet.load_state({"coins": amount, "total_earned": amount})
	return simulation


func _roomy_config() -> GameConfig:
	var config: GameConfig = editable_config()
	for limit: ItemAmount in (definition_of(config, GENERATOR) as GeneratorDef).storage:
		limit.count = 1_000_000
	return config
