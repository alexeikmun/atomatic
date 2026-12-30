extends TestCase

var _completed: Array[StringName] = []


func test_goals_complete_through_play() -> void:
	var simulation: Simulation = new_simulation()
	simulation.goals.completed.connect(_on_completed)
	check_equal(simulation.goals.main_goal().id, &"buy_electron_generator", "main goal")
	check_equal(simulation.goals.small_goals().size(), 3, "three small goals")
	var assembler: AssemblerSim = assembler_of(simulation)
	assembler.inputs.add(&"quark_up", 20)
	assembler.inputs.add(&"quark_down", 20)
	assembler.craft()
	check_equal(_completed, [&"craft_proton"] as Array[StringName], "proton goal only")
	assembler.select_recipe(&"neutron")
	assembler.craft()
	simulation.take_all(assembler)
	simulation.sell_all()
	check_equal(simulation.goals.small_goals().size(), 1, "selling goal is left")
	check_equal(simulation.goals.progress(simulation.goals.small_goals()[0]), 2, "2 of 5 sold")
	simulation.inventory.add(&"proton", 5)
	simulation.sell_all()
	check(simulation.goals.small_goals().is_empty(), "small goals are done")
	simulation.wallet.earn(BigNumber.from_float(100.0))
	simulation.buy(&"electron_generator")
	simulation.buy(&"electron_generator")
	check(simulation.goals.main_goal() == null, "main goal is done")
	check_equal(_completed, [&"craft_proton", &"craft_neutron", &"sell_particles",
			&"buy_electron_generator"] as Array[StringName], "each completes once, in order")


func test_small_goal_limit() -> void:
	var config: GameConfig = editable_config()
	config.max_small_goals = 2
	check_equal(new_simulation(config).goals.small_goals().size(), 2, "limit applies")


func _on_completed(goal: GoalDef) -> void:
	_completed.append(goal.id)
