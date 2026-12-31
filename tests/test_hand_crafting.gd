extends TestCase

const Result = HandCrafter.Result

var _stops: Array[Dictionary] = []


func test_five_seconds_per_nucleon() -> void:
	var simulation: Simulation = _with_quarks(4, 2)
	check_equal(simulation.hand.add(&"proton", 2), Result.OK, "queue two")
	check_equal(_count(simulation, &"quark_up"), 2, "only the first unit took quarks")
	check_equal(_count(simulation, &"quark_down"), 1, "of both types")
	run_seconds(simulation, 4.95)
	check_equal(_count(simulation, &"proton"), 0, "not before 5 seconds")
	run_steps(simulation, 1)
	check_equal(_count(simulation, &"proton"), 1, "one at 5 seconds")
	check_equal(_count(simulation, &"quark_up"), 0, "the second one started")
	run_seconds(simulation, 5.0)
	check_equal(_count(simulation, &"proton"), 2, "two at 10 seconds")
	check(simulation.hand.is_idle(), "done")


func test_missing_ingredients() -> void:
	var simulation: Simulation = _with_quarks(1, 5)
	var recipe: RecipeDef = CONFIG.find_recipe(&"proton")
	check_equal(simulation.hand.add(&"proton"), Result.MISSING_INPUTS, "not enough up quarks")
	check_equal(simulation.hand.missing_inputs(recipe), {&"quark_up": 1}
			as Dictionary[StringName, int], "says what is missing")
	check_equal(simulation.hand.max_count(recipe), 0, "none")
	check_equal(simulation.inventory.total(), 6, "nothing was taken")
	check_equal(simulation.hand.add(&"gold"), Result.UNKNOWN, "unknown recipe")
	for count: int in [0, -3]:
		check_equal(simulation.hand.add(&"neutron", count), Result.UNKNOWN, "%d units" % count)


func test_waiting_units_reserve_their_ingredients() -> void:
	var simulation: Simulation = _with_quarks(10, 10)
	var proton: RecipeDef = CONFIG.find_recipe(&"proton")
	check_equal(simulation.hand.max_count(proton), 5, "five protons at first")
	simulation.hand.add(&"proton", 3)
	check_equal(_count(simulation, &"quark_up"), 8, "still in the inventory")
	check_equal(simulation.hand.max_count(proton), 2, "two more")
	check_equal(simulation.hand.add(&"proton", 3), Result.RESERVED, "not three")
	check_equal(simulation.hand.add(&"proton", 2), Result.OK, "two")
	check_equal(simulation.hand.add(&"neutron"), Result.RESERVED, "no up quarks left for this")
	run_seconds(simulation, 25.0)
	check_equal(_count(simulation, &"proton"), 5, "all are made")


func test_running_out_stops_the_queue() -> void:
	var simulation: Simulation = _with_quarks(6, 3)
	_stops.clear()
	simulation.hand.ran_out.connect(_on_ran_out)
	simulation.hand.add(&"proton", 3)
	simulation.inventory.remove(&"quark_up", 3)
	run_seconds(simulation, 5.0)
	check_equal(_count(simulation, &"proton"), 1, "the first one is made")
	check(simulation.hand.is_idle(), "the rest is forgotten")
	check_equal(_stops, [{&"quark_up": 1}] as Array[Dictionary], "said once, with the reason")
	check_equal(_count(simulation, &"quark_down"), 2, "nothing else was taken")
	run_seconds(simulation, 10.0)
	check_equal(_stops.size(), 1, "not said again")


func test_full_inventory_pauses_and_resumes() -> void:
	var simulation: Simulation = _full_of_quarks(5)
	simulation.hand.add(&"proton", 3)
	run_seconds(simulation, 30.0)
	check(simulation.hand.is_blocked(), "waits for space")
	check_equal(simulation.hand.progress(), 1.0, "at 100%")
	check_equal(simulation.hand.waiting_count(), 2, "the queue is kept")
	check_equal(_matter(simulation), 990, "nothing is lost")
	check_equal(simulation.goals.progress(_goal(&"craft_proton")), 1, "counted once")
	var restored: Simulation = _reload(simulation)
	check(restored.hand.is_blocked() and restored.hand.waiting_count() == 2, "also after loading")
	check_equal(_matter(restored), 990, "still nothing lost")
	# Discarding lets it in at once, without waiting for a tick.
	check_equal(simulation.discard(0), 99, "a whole stack")
	check_equal(_count(simulation, &"proton"), 1, "the nucleon entered")
	check_equal(_matter(simulation), 891, "only the stack is gone")
	run_steps(simulation, 1)
	check(simulation.hand.active != null and not simulation.hand.is_blocked(), "the queue goes on")
	run_seconds(simulation, 10.0)
	check_equal(_count(simulation, &"proton"), 3, "and finishes")
	check_equal(simulation.goals.progress(_goal(&"craft_proton")), 1, "the goal is done")


func test_discard_takes_one_stack() -> void:
	var simulation: Simulation = empty_simulation()
	simulation.inventory.slot(1).add(&"quark_up", 99)
	simulation.inventory.slot(4).add(&"quark_up", 20)
	check_equal(simulation.discard(4), 20, "the chosen stack")
	check_equal(simulation.inventory.slot(1).amount, 99, "the other one stays")
	for index: int in [4, -1, 500]:
		check_equal(simulation.discard(index), 0, "nothing in slot %d" % index)


func test_cancelling() -> void:
	var simulation: Simulation = _with_quarks(20, 20)
	simulation.hand.add(&"proton", 4)
	simulation.hand.add(&"neutron", 2)
	run_seconds(simulation, 2.0)
	simulation.hand.cancel_waiting()
	check_equal(simulation.hand.waiting_count(), 0, "nothing waits")
	check(simulation.hand.active != null, "the current one goes on")
	run_seconds(simulation, 20.0)
	check_equal(_count(simulation, &"proton"), 1, "and is made")
	check_equal(_count(simulation, &"quark_up"), 18, "the rest was never taken")
	check_equal(_matter(simulation), 40, "nothing is lost")


func test_queue_limit() -> void:
	var simulation: Simulation = _with_quarks(400, 300)
	check_equal(simulation.hand.add(&"proton", 100), Result.QUEUE_FULL, "not 100")
	check_equal(simulation.hand.add(&"proton", 60), Result.OK, "60")
	check_equal(simulation.hand.max_count(CONFIG.find_recipe(&"neutron")), 39, "39 more")
	check_equal(simulation.hand.add(&"neutron", 39), Result.OK, "99 with the current one")
	check_equal(simulation.hand.add(&"neutron"), Result.QUEUE_FULL, "no more")
	run_seconds(simulation, 5.0)
	check_equal(simulation.hand.free_places(), 1, "one place after the first")


func test_only_known_recipes_for_hands() -> void:
	var config: GameConfig = editable_config()
	config.find_recipe(&"proton").hand_craftable = false
	config.find_recipe(&"neutron").is_known = false
	var simulation: Simulation = empty_simulation(config)
	simulation.inventory.add(&"quark_up", 9)
	simulation.inventory.add(&"quark_down", 9)
	check_equal(simulation.hand.add(&"proton"), Result.NOT_BY_HAND, "needs a machine")
	check_equal(simulation.hand.add(&"neutron"), Result.UNKNOWN, "not known yet")
	var using: Array[RecipeDef] = config.recipes_using(&"quark_up")
	check_equal(using.size(), 2, "both use up quarks")
	check(using[0].is_known and not using[1].is_known, "unknown ones come last")
	check(config.recipes_using(&"proton").is_empty(), "nothing uses protons yet")


func test_hand_made_nucleons_count_for_goals() -> void:
	var simulation: Simulation = _with_quarks(3, 3)
	simulation.hand.add(&"proton")
	simulation.hand.add(&"neutron")
	run_seconds(simulation, 5.0)
	check(simulation.goals.is_complete(_goal(&"craft_proton")), "proton")
	check(not simulation.goals.is_complete(_goal(&"craft_neutron")), "neutron is not ready")
	run_seconds(simulation, 5.0)
	check(simulation.goals.is_complete(_goal(&"craft_neutron")), "neutron")


func test_saving_in_the_middle() -> void:
	var original: Simulation = _with_quarks(20, 20)
	original.hand.add(&"proton", 3)
	original.hand.add(&"neutron", 2)
	run_seconds(original, 7.35)
	var restored: Simulation = _reload(original)
	check_equal(restored.hand.progress(), original.hand.progress(), "progress")
	check_equal(restored.hand.waiting_count(), 3, "queue")
	check_equal(_matter(restored), 40, "nothing is lost")
	for step: int in 6:
		run_seconds(original, 3.3)
		run_seconds(restored, 3.3)
		check_equal(JSON.stringify(restored.save_state()), JSON.stringify(original.save_state()),
				"same after %d" % step)
	check_equal(_count(restored, &"proton"), 3, "protons")
	check_equal(_count(restored, &"neutron"), 2, "neutrons in order")


func test_damaged_saves() -> void:
	for bad: Variant in [null, 7, {"active": "gold", "ticks_left": 5}, {"waiting": "proton"},
			{"waiting": ["gold", 3, {}]}, {"ticks_left": 50}]:
		var simulation: Simulation = empty_simulation()
		simulation.load_state({"hand": bad})
		check(simulation.hand.is_idle(), "idle after %s" % bad)
	var many: Array = []
	many.resize(500)
	many.fill("proton")
	var crowded: Simulation = empty_simulation()
	crowded.load_state({"hand": {"active": "proton", "ticks_left": 9999, "waiting": many}})
	check_equal(crowded.hand.free_places(), 0, "the limit applies")
	check_equal(crowded.hand.progress(), 0.0, "never more than the full time")


## Random actions never create or destroy quarks, other than what is spawned,
## sold or discarded.
func test_items_are_conserved() -> void:
	var simulation: Simulation = new_simulation()
	simulation.inventory.add(&"quark_up", 400)
	simulation.inventory.add(&"quark_down", 400)
	generator_of(simulation).quark_spawned.connect(_on_spawned)
	simulation.matter_sold.connect(_on_sold)
	_expected = 800
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 4
	var assembler: AssemblerSim = assembler_of(simulation)
	for turn: int in 3000:
		match random.randi_range(0, 11):
			0, 1:
				simulation.hand.add([&"proton", &"neutron"].pick_random(), random.randi_range(1, 6))
			2:
				simulation.hand.cancel_waiting()
			3:
				simulation.take_all(generator_of(simulation))
			4:
				simulation.deposit(assembler, &"quark_up", random.randi_range(-1, 9))
			5:
				assembler.select_recipe([&"proton", &"neutron"].pick_random())
				assembler.craft()
			6:
				simulation.take_all(assembler)
			7:
				simulation.inventory.move_stack(random.randi_range(0, 9), random.randi_range(0, 9))
			8:
				if random.randf() < 0.1:
					sell_all(simulation)
			9:
				if random.randf() < 0.05:
					var stack: InventorySlot = simulation.inventory.slot(random.randi_range(0, 9))
					var size: int = _size_of(stack.item_id)
					_expected -= simulation.discard(simulation.inventory._slots.find(stack)) * size
			10:
				# Fills up, to reach the pause often.
				if random.randf() < 0.3:
					_expected += simulation.inventory.add(&"quark_up", 990)
			11:
				if random.randf() < 0.1:
					var before: int = _matter(simulation)
					check_equal(_matter(_reload(simulation)), before, "saved at turn %d" % turn)
		run_steps(simulation, random.randi_range(0, 30))
		if _matter(simulation) != _expected:
			check_equal(_matter(simulation), _expected, "quarks at turn %d" % turn)
			return
	check(simulation.goals.is_complete(_goal(&"craft_proton")), "it did craft")


## Tries every way of spending the starting coins, then earns some.
func test_no_purchase_order_gets_stuck() -> void:
	var seen: Dictionary[String, bool] = {}
	var start: Simulation = Simulation.new(CONFIG, SEED)
	start.wallet.earn(BigNumber.from_float(500.0))
	var endings: int = _spend_in_every_order(start, "", seen)
	check(endings >= 5, "%d endings" % endings)
	check(seen.has("QGF") and seen.has("QSS") and seen.has("QNA") and seen.has("QNF")
			and seen.has("HQHF"), "covers research: %s" % [seen.keys()])


## No coins, no machines and nothing in the inventory.
func test_a_new_game_can_always_earn() -> void:
	for random_seed: int in 30:
		var simulation: Simulation = Simulation.new(CONFIG, random_seed)
		check(simulation.wallet.coins.is_zero(), "no coins")
		_check_can_earn(simulation, "seed %d" % random_seed)


## No coins, no assembler, and quarks in every slot.
func test_a_full_inventory_is_solved_by_discarding() -> void:
	for up_stacks: int in [0, 5, 10]:
		var simulation: Simulation = _full_of_quarks(up_stacks)
		simulation.build(GENERATOR, Vector2i(1, 1), 0, ALIEN)
		simulation.wallet.try_spend(simulation.wallet.coins)
		run_seconds(simulation, 60.0)
		simulation.take_all(generator_of(simulation))
		sell_all(simulation)
		if simulation.hand.add(&"proton") == Result.OK:
			run_seconds(simulation, 60.0)
			check(simulation.hand.is_blocked(), "%d: the nucleon does not fit" % up_stacks)
			sell_all(simulation)
		check(simulation.wallet.coins.is_zero(), "%d: nothing can be sold" % up_stacks)
		simulation.discard(3)
		_check_can_earn(simulation, "%d stacks of up quarks" % up_stacks)


var _expected: int = 0


func _on_spawned(_item_id: StringName, count: int) -> void:
	_expected += count


func _on_sold(item_id: StringName, count: int) -> void:
	_expected -= count * _size_of(item_id)


func _on_ran_out(_recipe: RecipeDef, missing: Dictionary[StringName, int]) -> void:
	_stops.append(missing)


## Returns how many different ways end with nothing left to buy.
func _spend_in_every_order(
		simulation: Simulation, path: String, seen: Dictionary[String, bool]
) -> int:
	seen[path] = true
	_check_can_earn(_reload(simulation), "after '%s'" % path)
	var endings: int = 0
	var is_end: bool = true
	for machine_id: StringName in [GENERATOR, ASSEMBLER]:
		var next: Simulation = _reload(simulation)
		var place: Footprint = BuildRules.find_place(
				definition_of(CONFIG, machine_id), next.footprints(), next.grid)
		if next.build(machine_id, place.cell, place.turns, BuildRules.NO_ALIEN) \
				== BuildRules.Result.OK:
			is_end = false
			endings += _spend_in_every_order(
					next, path + ("G" if machine_id == GENERATOR else "A"), seen)
	for node: ResearchNodeDef in CONFIG.research.nodes:
		var next: Simulation = _reload(simulation)
		if next.research.start(node.id) == ResearchSim.Result.OK:
			is_end = false
			run_seconds(next, node.seconds)
			var letter: String = {&"quark_generator": "Q", &"nucleon_assembler": "N", &"quark_flow": "F", &"quark_storage": "S",
					&"longer_hose": "H", &"better_drill": "D",
					&"bigger_bay": "B", &"frequent_route": "R"}.get(node.id, "x")
			endings += _spend_in_every_order(next, path + letter, seen)
	return endings + (1 if is_end else 0)


## Goes outside, mines, and makes and sells one proton by hand. Needs no coins
## and no machines. When the inventory is full, it discards a stack.
func _check_can_earn(simulation: Simulation, message: String) -> void:
	var earned: BigNumber = simulation.wallet.total_earned
	var space: SpaceSim = simulation.space
	space.go_outside()
	for second: int in 180:
		if space.target == null:
			if simulation.inventory.free_space(&"quark_up") == 0 \
					or simulation.inventory.free_space(&"quark_down") == 0:
				simulation.discard(9)
			for meteorite: Meteorite in space.field.meteorites:
				if space.mine(meteorite):
					break
		if simulation.hand.is_blocked():
			simulation.discard(9)
		if simulation.hand.is_idle():
			simulation.hand.add(&"proton")
		run_seconds(simulation, 1.0)
		simulation.deposit_all(bay_of(simulation))
		if not simulation.wallet.total_earned.is_equal(earned):
			check(true, message)
			return
	check(false, "%s: no coins after three minutes" % message)


func _with_quarks(up: int, down: int) -> Simulation:
	var simulation: Simulation = empty_simulation()
	simulation.inventory.add(&"quark_up", up)
	simulation.inventory.add(&"quark_down", down)
	return simulation


## Every slot holds a full stack.
func _full_of_quarks(up_stacks: int) -> Simulation:
	var slots: int = CONFIG.inventory_slots
	return _with_quarks(up_stacks * 99, (slots - up_stacks) * 99)


func _count(simulation: Simulation, item_id: StringName) -> int:
	return simulation.inventory.count(item_id)


func _goal(goal_id: StringName) -> GoalDef:
	for goal: GoalDef in CONFIG.goals:
		if goal.id == goal_id:
			return goal
	return null


## Quarks everywhere, with the ones inside nucleons.
func _matter(simulation: Simulation) -> int:
	var containers: Array[ItemContainer] = [simulation.inventory]
	for machine: SimMachine in simulation.machines():
		for storage: ItemContainer in [machine.input_storage(), machine.output_storage()]:
			if storage != null:
				containers.append(storage)
	var sum: int = 0 if simulation.hand.active == null else 3
	for container: ItemContainer in containers:
		for item_id: StringName in container.item_ids():
			sum += container.count(item_id) * _size_of(item_id)
	return sum


func _size_of(item_id: StringName) -> int:
	return 3 if item_id in [&"proton", &"neutron"] else 1


func _reload(simulation: Simulation) -> Simulation:
	var restored: Simulation = Simulation.new(simulation.config, SEED + 1)
	restored.load_state(JSON.parse_string(JSON.stringify(simulation.save_state(), "", true, true)))
	return restored
