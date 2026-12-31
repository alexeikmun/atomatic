extends TestCase

const Phase = TraderSim.Phase
const BAY: StringName = &"bigger_bay"
const ROUTE: StringName = &"frequent_route"

var _sales: Array[TraderSale] = []


func test_he_pays_for_everything_in_the_bay() -> void:
	var simulation: Simulation = _new_trade()
	var bay: LoadingBaySim = bay_of(simulation)
	simulation.inventory.add(&"proton", 7)
	simulation.inventory.add(&"neutron", 4)
	dock_trader(simulation)
	check_equal(simulation.deposit(bay, &"proton"), 7, "protons go in")
	check_equal(simulation.deposit(bay, &"neutron", -1, 3), 3, "and three neutrons")
	check_number(simulation.trader.load_value(), "1e2", "what the panel says")
	check(simulation.wallet.coins.is_zero(), "no coins yet")
	run_seconds(simulation, 29.95)
	check(simulation.wallet.coins.is_zero() and bay.storage.total() == 10, "not before he leaves")
	run_steps(simulation, 1)
	check_number(simulation.wallet.coins, "1e2", "10 coins each")
	check_equal(bay.storage.total(), 0, "he took everything")
	check_equal(simulation.inventory.count(&"neutron"), 1, "but nothing from the inventory")
	check_equal(_sales.size(), 1, "one sale")
	check_equal(_sales[0].total(), 10, "of ten items")
	run_seconds(simulation, 300.0)
	check_number(simulation.wallet.coins, "1e2", "and never pays twice")


func test_he_buys_no_crumbs() -> void:
	var simulation: Simulation = _new_trade()
	var bay: LoadingBaySim = bay_of(simulation)
	dock_trader(simulation)
	for item: ItemDef in CONFIG.items:
		simulation.inventory.add(item.id, 5)
		check_equal(item.is_sellable, item.id in [&"proton", &"neutron"], "%s" % item.id)
	for item_id: StringName in [&"quark_up", &"quark_down", &"electron", &"gold"]:
		check_equal(simulation.deposit(bay, item_id), 0, "%s stays out" % item_id)
		check_equal(bay.storage.add(item_id, 1), 0, "%s by any way" % item_id)
	check_equal(simulation.deposit_all(bay), 10, "deposit all skips them")
	check_equal(simulation.inventory.total(), 15, "they are still in the inventory")


func test_the_first_visit() -> void:
	var simulation: Simulation = _new_trade()
	simulation.inventory.add(&"quark_up", 9)
	run_seconds(simulation, 200.0)
	check_equal(simulation.trader.phase, Phase.NOT_STARTED, "nobody comes for quarks")
	simulation.inventory.add(&"proton", 1)
	run_steps(simulation, 1)
	check_equal(simulation.trader.seconds_left(), 10.0, "ten seconds after the first nucleon")
	check(simulation.trader.is_near(), "which is a warning")
	run_seconds(simulation, 9.95)
	check_equal(simulation.trader.phase, Phase.AWAY, "not earlier")
	run_steps(simulation, 1)
	check_equal(simulation.trader.phase, Phase.DOCKED, "docked")
	check(simulation.trader.current_offer == null, "without an offer")


func test_he_takes_nothing_while_away() -> void:
	var simulation: Simulation = _new_trade()
	var bay: LoadingBaySim = bay_of(simulation)
	simulation.deposit_did_not_fit.connect(func(_machine: SimMachine, _count: int) -> void:
		check(false, "nothing to say about space"))
	simulation.inventory.add(&"proton", 5)
	for seconds: float in [0.0, 5.0, 40.0]:
		run_seconds(simulation, seconds)
		check(not simulation.trader.is_docked(), "away")
		check_equal(simulation.deposit(bay, &"proton") + simulation.deposit_all(bay), 0, "closed")
	check_equal(simulation.inventory.count(&"proton"), 5, "all still there")
	check(simulation.wallet.total_earned.is_zero(), "nothing sold by itself")


func test_every_90_seconds_for_30() -> void:
	var simulation: Simulation = _new_trade()
	var times: Array[int] = []
	simulation.trader.arrived.connect(func() -> void: times.append(simulation.tick_count))
	simulation.trader.left.connect(func(_sale: TraderSale) -> void: times.append(simulation.tick_count))
	simulation.inventory.add(&"proton", 1)
	run_seconds(simulation, 225.0)
	check_equal(times, [201, 801, 2001, 2601, 3801, 4401] as Array[int], "in steps of 1/20 s")


func test_an_empty_visit() -> void:
	var simulation: Simulation = _new_trade()
	var bay: LoadingBaySim = bay_of(simulation)
	dock_trader(simulation)
	bay.storage.add(&"proton", 1)
	simulation.take_back(bay, &"proton")
	run_seconds(simulation, 30.0)
	check_equal(_sales.size(), 1, "he came anyway")
	check(_sales[0].total() == 0 and _sales[0].earned.is_zero(), "and paid nothing")
	check(simulation.wallet.total_earned.is_zero(), "no coins")
	check_equal(simulation.trader.seconds_left(), 60.0, "he comes back")


func test_deposits_while_docked() -> void:
	var simulation: Simulation = _new_trade()
	var bay: LoadingBaySim = bay_of(simulation)
	simulation.inventory.add(&"proton", 9)
	dock_trader(simulation)
	simulation.deposit(bay, &"proton", -1, 1)
	run_seconds(simulation, 5.0)
	check_equal(simulation.trader.phase, Phase.DOCKED, "he is here")
	check_equal(simulation.deposit_all(bay), 8, "still time")
	check_equal(simulation.take_back(bay, &"proton", -1, 2), 2, "also to change your mind")
	run_seconds(simulation, 25.0)
	check_number(simulation.wallet.coins, "7e1", "he pays for what is there when he leaves")


func test_he_waits_while_the_player_trades() -> void:
	var simulation: Simulation = _new_trade()
	var trader: TraderSim = simulation.trader
	trader.is_waiting = true
	simulation.inventory.add(&"proton", 6)
	run_seconds(simulation, 10.1)
	check(trader.is_docked(), "only his departure waits, not his arrival")
	run_seconds(simulation, 3.0)
	var left: float = trader.seconds_left()
	run_seconds(simulation, 300.0)
	check(trader.is_docked() and trader.seconds_left() == left, "he waits for minutes")
	check_equal(simulation.deposit_all(bay_of(simulation)), 6, "and still trades")
	check(not _reload(simulation).trader.is_waiting, "a loaded game has no panel open")
	trader.is_waiting = false
	run_seconds(simulation, left - 0.05)
	check(trader.is_docked(), "the rest of his time is left")
	run_steps(simulation, 1)
	check(not trader.is_docked(), "then he leaves")
	check_number(simulation.wallet.coins, "6e1", "and pays")


func test_offers_are_known_one_visit_ahead() -> void:
	var offers: int = 0
	var visits: int = 0
	var seen: Dictionary[StringName, int] = {}
	for random_seed: int in 8:
		var simulation: Simulation = _new_trade(random_seed)
		var trader: TraderSim = simulation.trader
		simulation.inventory.add(&"proton", 1)
		run_steps(simulation, 1)
		var promised: ItemDef = null
		for visit: int in 60:
			run_seconds(simulation, trader.seconds_left())
			check(trader.phase == Phase.DOCKED and trader.current_offer == promised,
					"seed %d, visit %d: as promised" % [random_seed, visit])
			promised = trader.next_offer
			visits += 1
			if promised != null:
				offers += 1
				seen[promised.id] = seen.get(promised.id, 0) + 1
			run_seconds(simulation, trader.seconds_left())
			check(trader.current_offer == null and trader.next_offer == promised, "until then")
	check(absi(offers * 4 - visits) < visits / 4.0, "%d offers in %d visits" % [offers, visits])
	check(seen.get(&"proton", 0) > 20 and seen.get(&"neutron", 0) > 20, "for both: %s" % seen)


func test_an_offer_doubles_only_its_item() -> void:
	for item_id: StringName in [&"proton", &"neutron"]:
		var simulation: Simulation = _new_trade()
		var trader: TraderSim = simulation.trader
		var bay: LoadingBaySim = bay_of(simulation)
		dock_trader(simulation)
		run_seconds(simulation, 30.0)
		trader.next_offer = CONFIG.find_item(item_id)
		check_equal(trader.nearest_offer().id, item_id, "%s: announced" % item_id)
		run_seconds(simulation, 60.0)
		trader.next_offer = null
		check_equal(trader.nearest_offer().id, item_id, "%s: now" % item_id)
		bay.storage.add(&"proton", 4)
		bay.storage.add(&"neutron", 5)
		var expected: String = "1.3e2" if item_id == &"proton" else "1.4e2"
		check_number(trader.load_value(), expected, "%s: what the panel says" % item_id)
		run_seconds(simulation, 30.0)
		check_number(simulation.wallet.total_earned, expected, "%s: paid" % item_id)
		check_equal(_sales.back().offer.id, item_id, "and said so")


func test_the_bay_holds_50_in_total() -> void:
	var simulation: Simulation = _new_trade()
	var bay: LoadingBaySim = bay_of(simulation)
	var left_over: Array[int] = []
	simulation.deposit_did_not_fit.connect(func(machine: SimMachine, count: int) -> void:
		check(machine == bay, "of the bay")
		left_over.append(count))
	dock_trader(simulation)
	simulation.inventory.add(&"proton", 40)
	simulation.inventory.add(&"neutron", 30)
	check_equal(simulation.deposit(bay, &"proton"), 40, "all protons")
	check_equal(left_over.size(), 0, "everything fit")
	check_equal(simulation.deposit(bay, &"neutron", -1, 10), 10, "ten more")
	check_equal(simulation.deposit(bay, &"neutron", -1, 10), 0, "full")
	check_equal(simulation.deposit_all(bay), 0, "still full")
	check_equal(left_over, [10, 20] as Array[int], "says how many did not fit")
	check_equal(simulation.inventory.count(&"neutron"), 20, "which stay in the inventory")


func test_bigger_bay() -> void:
	for level: int in 6:
		var simulation: Simulation = _new_trade()
		dock_trader(simulation)
		learn(simulation, BAY, level)
		var bay: LoadingBaySim = bay_of(simulation)
		check_equal(bay.storage.capacity(), 50 + 50 * level, "level %d" % level)
		check_equal(bay.storage.add(&"proton", 999), 50 + 50 * level, "level %d holds it" % level)
		check_equal(bay_of(_reload(simulation)).storage.total(), 50 + 50 * level,
				"level %d after loading" % level)


func test_frequent_route() -> void:
	for level: int in 5:
		var simulation: Simulation = _new_trade()
		var trader: TraderSim = simulation.trader
		dock_trader(simulation)
		run_seconds(simulation, 30.0)
		learn(simulation, ROUTE, level)
		check_equal(trader.seconds_left(), 60.0, "level %d: this countdown stays" % level)
		run_seconds(simulation, 60.0)
		var arrival: int = simulation.tick_count
		run_seconds(simulation, 30.0)
		run_seconds(simulation, trader.seconds_left())
		check_equal(trader.phase, Phase.DOCKED, "level %d" % level)
		check_equal((simulation.tick_count - arrival) / 20.0, 90.0 - 10.0 * level,
				"level %d: from arrival to arrival" % level)


func test_upgrade_prices() -> void:
	var expected: Dictionary[StringName, Array] = {
		BAY: ["2e2", "4e2", "8e2", "1.6e3", "3.2e3"], ROUTE: ["3e2", "6e2", "1.2e3", "2.4e3"]}
	for node_id: StringName in expected:
		var simulation: Simulation = _new_trade()
		var node: ResearchNodeDef = CONFIG.research.find_node(node_id)
		check_equal(node.max_level, expected[node_id].size(), "%s levels" % node_id)
		for level: int in node.max_level:
			learn(simulation, node_id, level)
			check_number(simulation.research.next_cost(node), expected[node_id][level],
					"%s %d" % [node_id, level])


func test_saving_in_the_middle_of_a_visit() -> void:
	for seconds: float in [0.0, 4.0, 13.3, 19.9, 60.0, 102.7]:
		var simulation: Simulation = _new_trade()
		var bay: LoadingBaySim = bay_of(simulation)
		simulation.inventory.add(&"proton", 12)
		run_seconds(simulation, seconds)
		simulation.trader.next_offer = CONFIG.find_item(&"neutron")
		simulation.deposit_all(bay)
		var restored: Simulation = _reload(simulation)
		check_equal(_as_json(restored), _as_json(simulation), "%.1f s: same state" % seconds)
		check_equal(restored.trader.phase, simulation.trader.phase, "%.1f s: phase" % seconds)
		check_equal(bay_of(restored).storage.total(), bay.storage.total(), "%.1f s: load" % seconds)
		for game: Simulation in [simulation, restored]:
			run_seconds(game, 400.0)
		check_equal(_as_json(restored), _as_json(simulation), "%.1f s: same future" % seconds)


func test_old_and_damaged_saves() -> void:
	var simulation: Simulation = _new_trade()
	var old: Dictionary = simulation.save_state()
	old.erase("trader")
	old["machines"].append({"instance": "exchange_tube_1", "machine": "exchange_tube",
			"place": {"cell": [11, 1], "turns": 0}, "state": {}})
	old["goals"] = {"sell_proton": 1}
	var restored: Simulation = Simulation.new(CONFIG, SEED)
	restored.load_state(JSON.parse_string(JSON.stringify(old)))
	check_equal(restored.trader.phase, Phase.NOT_STARTED, "an old save waits for a nucleon")
	check(restored.machines().is_empty(), "the old Exchange Tube is gone")
	for goal: GoalDef in CONFIG.goals:
		if goal.id == &"load_proton":
			check(restored.goals.is_complete(goal), "who already sold one also loaded one")
	restored.inventory.add(&"proton", 1)
	run_seconds(restored, 12.0)
	restored.deposit_all(bay_of(restored))
	run_seconds(restored, 30.0)
	check_number(restored.wallet.total_earned, "1e1", "and then he comes")
	dock_trader(simulation)
	bay_of(simulation).storage.add(&"proton", 3)
	run_seconds(simulation, 2.0)
	for change: Dictionary in [{"ticks_left": -5},
			{"ticks_left": 1.0e12}, {"offer": "quark_up"}, {"next_offer": 4}, {"visits": -3},
			{"rng_state": "?"}, {"visits": "x"}]:
		var state: Dictionary = simulation.save_state()
		state["trader"].merge(change, true)
		var broken: Simulation = Simulation.new(CONFIG, SEED)
		broken.load_state(JSON.parse_string(JSON.stringify(state)))
		run_seconds(broken, 200.0)
		check_number(broken.wallet.total_earned, "3e1", "%s: still paid once" % change)


func test_a_damaged_phase_only_costs_the_visit() -> void:
	var simulation: Simulation = _new_trade()
	dock_trader(simulation)
	for phase: Variant in [7, -1, "x", null, 1]:
		var state: Dictionary = simulation.save_state()
		state["trader"]["phase"] = phase
		state["trader"]["bay"] = {"storage": {"proton": 9, "quark_up": 9}}
		var broken: Simulation = Simulation.new(CONFIG, SEED)
		broken.load_state(JSON.parse_string(JSON.stringify(state)))
		check(not broken.trader.is_docked(), "%s: not here" % phase)
		check_equal(bay_of(broken).storage.total(), 0, "%s: so his ship is empty" % phase)
		broken.inventory.add(&"proton", 1)
		run_seconds(broken, 200.0)
		check(broken.trader.visit_count > 0, "%s: he still comes" % phase)


func test_he_does_not_change_what_machines_make() -> void:
	var with_him: Simulation = new_simulation()
	var without: Simulation = new_simulation()
	dock_trader(with_him)
	for simulation: Simulation in [with_him, without]:
		run_seconds(simulation, 300.0)
	check_equal(generator_of(with_him).save_state(), generator_of(without).save_state(), "same quarks")


## Only the bay, no coins, and every sale is written down.
func _new_trade(random_seed: int = SEED) -> Simulation:
	var simulation: Simulation = Simulation.new(CONFIG, random_seed)
	_sales.clear()
	simulation.trader.left.connect(_on_left)
	return simulation


func _on_left(sale: TraderSale) -> void:
	_sales.append(sale)


func _as_json(simulation: Simulation) -> String:
	return JSON.stringify(simulation.save_state(), "", true, true)


func _reload(simulation: Simulation) -> Simulation:
	var restored: Simulation = Simulation.new(CONFIG, SEED + 1)
	restored.load_state(JSON.parse_string(_as_json(simulation)))
	return restored
