extends TestCase

var _completed: Array[StringName] = []


func test_goals_complete_through_play() -> void:
	var simulation: Simulation = empty_simulation()
	simulation.goals.completed.connect(_on_completed)
	check_equal(simulation.goals.main_goal().id, &"own_second_generator", "main goal")
	check_equal(simulation.goals.small_goals().size(), 3, "three small goals")
	simulation.build(GENERATOR, Vector2i(1, 1), 0, ALIEN)
	simulation.build(ASSEMBLER, Vector2i(6, 1), 0, ALIEN)
	check_equal(_completed, [&"place_generator", &"place_assembler"] as Array[StringName],
			"placing goals")
	check_equal(simulation.goals.progress(simulation.goals.main_goal()), 1, "1 of 2 generators")
	var assembler: AssemblerSim = assembler_of(simulation)
	assembler.inputs.add(&"quark_up", 20)
	assembler.inputs.add(&"quark_down", 20)
	assembler.craft()
	check_equal(_completed.back(), &"craft_proton", "proton goal")
	check_equal(_completed.size(), 3, "and only that one")
	assembler.select_recipe(&"neutron")
	assembler.craft()
	simulation.take_all(assembler)
	sell_all(simulation)
	check(_completed.has(&"sell_proton"), "sold a proton")
	check_equal(simulation.goals.progress(_find(&"sell_particles")), 2, "2 of 5 sold")
	simulation.inventory.add(&"proton", 5)
	sell_all(simulation)
	check(simulation.goals.is_complete(_find(&"sell_particles")), "selling goal is done")
	simulation.wallet.earn(BigNumber.from_float(5000.0))
	simulation.move(generator_of(simulation), Vector2i(0, 5), 0, ALIEN)
	check(simulation.goals.main_goal() != null, "moving one does not count")
	simulation.build(GENERATOR, Vector2i(1, 1), 0, ALIEN)
	simulation.build(GENERATOR, Vector2i(3, 1), 0, ALIEN)
	check(simulation.goals.main_goal() == null, "main goal is done")
	check_equal(_completed, [&"place_generator", &"place_assembler", &"craft_proton",
			&"craft_neutron", &"load_proton", &"sell_proton", &"sell_particles", &"own_second_generator"] as Array[StringName], "each completes once, in order")


func test_one_goal_at_a_time() -> void:
	var simulation: Simulation = empty_simulation()
	check_equal(simulation.goals.current(), CONFIG.goals[0], "the first in the data")
	for goal: GoalDef in CONFIG.goals:
		check(not simulation.goals.is_complete(goal), "%s is open" % goal.id)
	simulation.goals.load_state({String(CONFIG.goals[0].id): 1, String(CONFIG.goals[2].id): 1})
	check_equal(simulation.goals.current(), CONFIG.goals[1], "skips finished goals")
	var all: Dictionary = {}
	for goal: GoalDef in CONFIG.goals:
		all[String(goal.id)] = goal.amount
	simulation.goals.load_state(all)
	check(simulation.goals.current() == null, "none when all are done")


func test_goals_come_in_groups() -> void:
	var goals: GoalTracker = empty_simulation().goals
	var all: Array[GoalDef] = CONFIG.goals
	var done: Dictionary = {}
	check_equal(goals.page(3), all.slice(0, 3), "the first three")
	for i: int in all.size():
		# A group stays until all of it is done, and the last one is full too.
		var start: int = mini(i - i % 3, all.size() - 3)
		check_equal(goals.page(3), all.slice(start, start + 3), "%d done" % i)
		check(goals.page(3).has(goals.current()), "%d done: with the current one" % i)
		done[String(all[i].id)] = all[i].amount
		goals.load_state(done)
	check(goals.page(3).is_empty(), "none when all are done")
	goals.load_state({String(all[1].id): all[1].amount, String(all[4].id): all[4].amount})
	check_equal(goals.page(3), all.slice(0, 3), "one done early stays in its place")
	check(goals.is_complete(goals.page(3)[1]), "and can be checked")
	check_equal(goals.page(99).size(), all.size(), "never more than there are")


func test_small_goal_limit() -> void:
	var config: GameConfig = editable_config()
	config.max_small_goals = 2
	check_equal(new_simulation(config).goals.small_goals().size(), 2, "limit applies")


func test_the_first_goals_lead_outside_and_back() -> void:
	var simulation: Simulation = Simulation.new(CONFIG, SEED)
	simulation.goals.completed.connect(_on_completed)
	check_equal(simulation.goals.current().id, &"go_outside", "first")
	simulation.space.go_outside()
	check_equal(simulation.goals.current().id, &"mine_quarks", "second")
	for meteorite: Meteorite in simulation.space.field.meteorites:
		if simulation.space.mine(meteorite):
			break
	while _completed.size() < 2 and simulation.tick_count < 1000:
		simulation.step()
	check_equal(simulation.inventory.total(), 3, "three quarks")
	check_equal(simulation.goals.current().id, &"craft_proton", "third")
	check_equal(simulation.hand.add(&"proton"), HandCrafter.Result.OK, "they make a proton")
	run_seconds(simulation, 5.0)
	check_equal(simulation.goals.current().id, &"load_proton", "fourth")
	var bay: LoadingBaySim = bay_of(simulation)
	dock_trader(simulation)
	simulation.inventory.add(&"neutron", 1)
	simulation.deposit(bay, &"neutron")
	check_equal(simulation.goals.current().id, &"load_proton", "a neutron is no proton")
	simulation.deposit(bay, &"proton")
	check_equal(simulation.goals.current().id, &"sell_proton", "fifth, which needs his visit")
	run_seconds(simulation, 30.0)
	check_equal(simulation.goals.current().id, &"place_generator", "then the old goals")


func _find(goal_id: StringName) -> GoalDef:
	for goal: GoalDef in CONFIG.goals:
		if goal.id == goal_id:
			return goal
	return null


func _on_completed(goal: GoalDef) -> void:
	_completed.append(goal.id)
