extends TestCase
## What the clicks, the main buttons and the padlocks of the trade window do.

const Choice := MoveAmount.Choice


func test_one_half_and_all() -> void:
	var expected: Dictionary[int, Array] = {
		0: [0, 0, 0], 1: [1, 1, 1], 2: [1, 1, 2], 3: [1, 2, 3], 7: [1, 4, 7], 50: [1, 25, 50],
		99: [1, 50, 99], -4: [0, 0, 0]}
	for available: int in expected:
		for i: int in 3:
			var choice: Choice = [Choice.ONE, Choice.HALF, Choice.ALL][i]
			check_equal(MoveAmount.of(choice, available), expected[available][i],
					"choice %d of %d" % [choice, available])
		check_equal(MoveAmount.of(Choice.NONE, available), 0, "nothing chosen")


func test_moving_there_and_back() -> void:
	var simulation: Simulation = _docked()
	var bay: LoadingBaySim = bay_of(simulation)
	simulation.inventory.slot(2).add(&"proton", 7)
	simulation.inventory.slot(5).add(&"proton", 20)
	check_equal(_sell(simulation, 2, Choice.HALF), 4, "half of 7")
	check_equal(_sell(simulation, 2, Choice.HALF), 2, "half of 3")
	check_equal(_sell(simulation, 2, Choice.ONE), 1, "the last one")
	check_equal(_sell(simulation, 2, Choice.HALF), 0, "an empty slot")
	check_equal(simulation.inventory.slot(5).amount, 20, "only the chosen slot")
	check_equal(_return(simulation, &"proton", Choice.HALF), 4, "half of 7 back")
	check_equal(_return(simulation, &"proton", Choice.ALL), 3, "and the rest")
	check_equal(bay.storage.total(), 0, "the bay is empty")
	check_equal(simulation.inventory.count(&"proton"), 27, "none lost")


func test_a_full_bay_takes_what_fits() -> void:
	var simulation: Simulation = _docked()
	var bay: LoadingBaySim = bay_of(simulation)
	var stayed: Array[int] = []
	simulation.deposit_did_not_fit.connect(
			func(_machine: SimMachine, count: int) -> void: stayed.append(count))
	simulation.inventory.slot(0).add(&"proton", 99)
	simulation.inventory.slot(1).add(&"neutron", 9)
	check_equal(_sell(simulation, 0, Choice.HALF), 50, "half of 99 is all that fits")
	check_equal(_sell(simulation, 1, Choice.ONE), 0, "not even one more")
	check_equal(_sell(simulation, 1, Choice.HALF), 0, "nor half")
	check_equal(stayed, [1, 5] as Array[int], "it says how many stayed")
	_return(simulation, &"proton", Choice.ONE)
	_return(simulation, &"proton", Choice.ONE)
	check_equal(_sell(simulation, 1, Choice.ALL), 2, "two fit now")
	check_equal(stayed.back(), 7, "seven stayed")
	check_equal(bay.storage.total() + simulation.inventory.total(), 108, "none lost")


func test_a_full_inventory_leaves_the_rest_in_the_bay() -> void:
	var simulation: Simulation = _docked()
	var bay: LoadingBaySim = bay_of(simulation)
	bay.storage.add(&"proton", 9)
	simulation.inventory.add(&"quark_up", 9 * 99)
	simulation.inventory.add(&"proton", 97)
	check_equal(_return(simulation, &"proton", Choice.HALF), 2, "two of five fit")
	check_equal(_return(simulation, &"proton", Choice.ALL), 0, "full")
	check_equal(bay.storage.count(&"proton"), 7, "seven stay in the bay")
	check_equal(simulation.inventory.count(&"proton"), 99, "a full stack")


func test_load_all_skips_what_is_locked() -> void:
	var simulation: Simulation = _docked()
	var trader: TraderSim = simulation.trader
	var changes: Array[int] = [0]
	trader.locks_changed.connect(func() -> void: changes[0] += 1)
	simulation.deposit_did_not_fit.connect(func(_machine: SimMachine, _count: int) -> void:
		check(false, "what is locked did not try to fit"))
	simulation.inventory.add(&"proton", 6)
	simulation.inventory.add(&"neutron", 5)
	simulation.inventory.add(&"quark_up", 4)
	trader.set_locked(&"proton", true)
	trader.set_locked(&"proton", true)
	trader.set_locked(&"quark_up", true)
	check_equal(changes[0], 1, "told once, and not for what he does not buy")
	check_equal(simulation.deposit_all(trader.bay), 5, "only the neutrons")
	check_equal(simulation.inventory.count(&"proton"), 6, "the protons stay")
	check_equal(simulation.deposit(trader.bay, &"proton", -1, 2), 2, "but can go by hand")
	check(_reload(simulation).trader.is_locked(&"proton"), "saved")
	check(not _reload(simulation).trader.is_locked(&"neutron"), "only that one")
	run_seconds(simulation, 200.0)
	check(trader.is_locked(&"proton"), "it stays locked after a visit")
	trader.set_locked(&"proton", false)
	dock_trader(simulation)
	check_equal(simulation.deposit_all(trader.bay), 4, "unlocked again")


func test_damaged_locks() -> void:
	var state: Dictionary = _docked().save_state()
	for saved: Variant in [null, 3, "proton", ["gold", 5, "quark_up"], {"proton": true}]:
		state["trader"]["locked"] = saved
		var restored: Simulation = Simulation.new(CONFIG, SEED)
		restored.load_state(JSON.parse_string(JSON.stringify(state)))
		check_equal(restored.trader.items_to_sell().size(), 2, "%s locks nothing" % [saved])
	state["trader"]["locked"] = ["neutron", "neutron", "gold"]
	var kept: Simulation = Simulation.new(CONFIG, SEED)
	kept.load_state(JSON.parse_string(JSON.stringify(state)))
	kept.trader.set_locked(&"neutron", false)
	check(not kept.trader.is_locked(&"neutron"), "a repeated one unlocks at once")


func test_load_all_loads_the_best_paid_first() -> void:
	for item_id: StringName in [&"proton", &"neutron"]:
		var simulation: Simulation = _docked()
		simulation.trader.current_offer = CONFIG.find_item(item_id)
		simulation.inventory.add(&"proton", 40)
		simulation.inventory.add(&"neutron", 40)
		check_equal(simulation.deposit_all(bay_of(simulation)), 50, "as many as fit")
		check_equal(bay_of(simulation).storage.count(item_id), 40, "%s pays double" % item_id)


## The drag still knows where it came from, but nobody is there any more.
func test_he_leaves_during_a_drag() -> void:
	var simulation: Simulation = _docked()
	var bay: LoadingBaySim = bay_of(simulation)
	simulation.inventory.slot(3).add(&"proton", 8)
	simulation.deposit(bay, &"proton", 3, 5)
	var to_bay: StackDrag = StackDrag.from_slot(&"proton", 3)
	var from_bay: StackDrag = StackDrag.from_machine(&"proton", bay, true)
	run_seconds(simulation, 30.0)
	check(not simulation.trader.is_docked(), "gone")
	check_equal(simulation.deposit(bay, to_bay.item_id, to_bay.slot_index), 0, "nothing goes in")
	check_equal(simulation.take_back(from_bay.machine, from_bay.item_id), 0, "nothing comes back")
	check_equal(simulation.inventory.count(&"proton"), 3, "the rest is still there")
	check_number(simulation.wallet.total_earned, "5e1", "and he paid for five")


## Selling at once pays the same, and his next visit comes when it always would.
func test_sending_him_off() -> void:
	for seconds: float in [0.0, 12.35, 29.95]:
		var simulation: Simulation = _docked()
		var patient: Simulation = _docked()
		for game: Simulation in [simulation, patient]:
			game.inventory.add(&"proton", 6)
			run_seconds(game, seconds)
			game.deposit_all(bay_of(game))
		simulation.trader.send_off()
		check(not simulation.trader.is_docked(), "%s s: gone" % seconds)
		check_number(simulation.wallet.coins, "6e1", "%s s: paid at once" % seconds)
		check_equal(bay_of(simulation).storage.total(), 0, "%s s: and took it all" % seconds)
		simulation.trader.send_off()
		check_number(simulation.wallet.coins, "6e1", "%s s: only once" % seconds)
		check_equal(_reload(simulation).trader.seconds_left(), simulation.trader.seconds_left(),
				"%s s: saved" % seconds)
		run_seconds(simulation, 90.0 - seconds - 0.05)
		run_seconds(patient, 90.0 - seconds - 0.05)
		check(not simulation.trader.is_docked() and not patient.trader.is_docked(), "not sooner")
		run_steps(simulation, 1)
		run_steps(patient, 1)
		check(simulation.trader.is_docked() and patient.trader.is_docked(), "nor later")


func test_the_receipt_adds_up() -> void:
	var simulation: Simulation = _docked()
	var sales: Array[TraderSale] = []
	simulation.trader.left.connect(func(sale: TraderSale) -> void: sales.append(sale))
	simulation.trader.current_offer = CONFIG.find_item(&"neutron")
	bay_of(simulation).storage.add(&"proton", 3)
	bay_of(simulation).storage.add(&"neutron", 4)
	run_seconds(simulation, 30.0)
	check_number(sales[0].earned, "1.1e2", "3 x 10 + 4 x 20")
	check_number(sales[0].bonus, "4e1", "of which the offer gave 40")
	dock_trader(simulation)
	simulation.trader.current_offer = null
	bay_of(simulation).storage.add(&"proton", 1)
	run_seconds(simulation, 30.0)
	check(sales[1].bonus.is_zero(), "no offer, no bonus")


func _docked() -> Simulation:
	var simulation: Simulation = Simulation.new(CONFIG, SEED)
	dock_trader(simulation)
	return simulation


func _sell(simulation: Simulation, slot: int, choice: Choice) -> int:
	var stack: InventorySlot = simulation.inventory.slot(slot)
	return simulation.deposit(
			bay_of(simulation), stack.item_id, slot, MoveAmount.of(choice, stack.amount))


func _return(simulation: Simulation, item_id: StringName, choice: Choice) -> int:
	var bay: LoadingBaySim = bay_of(simulation)
	return simulation.take_back(
			bay, item_id, -1, MoveAmount.of(choice, bay.storage.count(item_id)))


func _reload(simulation: Simulation) -> Simulation:
	var restored: Simulation = Simulation.new(CONFIG, SEED + 1)
	restored.load_state(JSON.parse_string(JSON.stringify(simulation.save_state())))
	return restored
