extends TestCase

var _totals_seen: Array[int] = []


func test_take_one_item_or_all() -> void:
	var simulation: Simulation = new_simulation()
	var generator: GeneratorSim = generator_of(simulation)
	generator.storage.add(&"quark_up", 4)
	generator.storage.add(&"quark_down", 6)
	check_equal(simulation.take(generator, &"quark_up"), 4, "takes the whole type")
	check_equal(generator.storage.count(&"quark_down"), 6, "the other type stays")
	check_equal(simulation.take(generator, &"proton"), 0, "not made here")
	generator.storage.add(&"quark_up", 3)
	check_equal(simulation.take_all(generator), 9, "takes both types")
	check_equal(generator.storage.total(), 0, "storage is empty")
	check_equal(simulation.inventory.total(), 13, "all in the inventory")


func test_partial_take_leaves_the_rest() -> void:
	var simulation: Simulation = new_simulation()
	var tray: ItemBuffer = assembler_of(simulation).tray
	tray.add(&"proton", 6)
	tray.add(&"neutron", 4)
	simulation.inventory.add(&"proton", 990 - 5)
	check_equal(simulation.take_all(assembler_of(simulation)), 5, "5 protons fit")
	check_equal(tray.count(&"proton"), 1, "1 proton waits")
	check_equal(tray.count(&"neutron"), 4, "neutrons wait")
	check_equal(simulation.take_all(assembler_of(simulation)), 0, "inventory is full")


func test_partial_deposit_keeps_the_rest() -> void:
	var simulation: Simulation = new_simulation()
	var assembler: AssemblerSim = assembler_of(simulation)
	simulation.inventory.add(&"quark_up", 30)
	simulation.inventory.add(&"quark_down", 8)
	simulation.inventory.add(&"proton", 2)
	check_equal(simulation.deposit(assembler, &"quark_up"), 20, "20 up fit")
	check_equal(simulation.deposit(assembler, &"proton"), 0, "protons are not an input")
	check_equal(simulation.deposit_all(assembler), 8, "the down quarks")
	check_equal(simulation.inventory.count(&"quark_up"), 10, "10 up stay")
	check_equal(simulation.inventory.count(&"proton"), 2, "protons stay")
	check_equal(simulation.deposit(generator_of(simulation), &"quark_up"), 0, "no input there")
	check_equal(simulation.take_back(assembler, &"quark_up"), 20, "inputs can be taken back")


func test_moving_only_some() -> void:
	var simulation: Simulation = new_simulation()
	var generator: GeneratorSim = generator_of(simulation)
	var assembler: AssemblerSim = assembler_of(simulation)
	generator.storage.extra_capacity = 20
	generator.storage.add(&"quark_up", 24)
	check_equal(simulation.take(generator, &"quark_up", -1, 10), 10, "ten")
	check_equal(simulation.take(generator, &"quark_up", -1, 1), 1, "one")
	check_equal(simulation.take(generator, &"quark_up", 5, 10), 10, "ten to a slot")
	check_equal(simulation.take(generator, &"quark_up", -1, 10), 3, "or as many as there are")
	check_equal(simulation.inventory.total(), 24, "all in the inventory")
	check_equal(simulation.deposit(assembler, &"quark_up", -1, 1), 1, "one in")
	check_equal(simulation.deposit(assembler, &"quark_up", -1, 10), 10, "ten in")
	check_equal(simulation.deposit(assembler, &"quark_up", -1, 10), 9, "as many as fit")
	check_equal(simulation.take_back(assembler, &"quark_up", -1, 10), 10, "ten back")
	check_equal(simulation.take_back(assembler, &"quark_up", -1, 1), 1, "one back")
	for amount: int in [0, -5]:
		check_equal(simulation.take_back(assembler, &"quark_up", -1, amount), 0, "%d" % amount)
	check_equal(assembler.inputs.total() + simulation.inventory.total(), 24, "none lost")


func test_dragging_uses_the_chosen_slot() -> void:
	var simulation: Simulation = new_simulation()
	var assembler: AssemblerSim = assembler_of(simulation)
	var inventory: Inventory = simulation.inventory
	assembler.tray.add(&"proton", 5)
	simulation.take(assembler, &"proton", 7)
	check_equal(inventory.slot(7).count(&"proton"), 5, "lands in slot 7")
	assembler.tray.add(&"neutron", 5)
	simulation.take(assembler, &"neutron", 7)
	check_equal(inventory.slot(0).count(&"neutron"), 5, "slot 7 is taken, so the first empty one")
	inventory.slot(8).add(&"quark_up", 5)
	inventory.slot(9).add(&"quark_up", 6)
	check_equal(simulation.deposit(assembler, &"quark_up", 9), 6, "only the stack in slot 9")
	check_equal(inventory.slot(8).amount, 5, "slot 8 is untouched")
	check_equal(simulation.deposit(assembler, &"quark_up", 99), 0, "no such slot")


func test_listeners_never_see_a_half_done_transfer() -> void:
	var simulation: Simulation = new_simulation()
	var tray: ItemBuffer = assembler_of(simulation).tray
	tray.add(&"proton", 10)
	var watch: Callable = func() -> void:
		_totals_seen.append(tray.total() + simulation.inventory.total())
	tray.changed.connect(watch)
	simulation.inventory.changed.connect(watch)
	simulation.take_all(assembler_of(simulation))
	tray.changed.disconnect(watch)
	simulation.inventory.changed.disconnect(watch)
	check_equal(_totals_seen, [10, 10] as Array[int], "one signal per side, always 10 items")


func test_changing_the_recipe_collects_the_old_output() -> void:
	var simulation: Simulation = new_simulation()
	var assembler: AssemblerSim = assembler_of(simulation)
	var collected: Array[String] = []
	simulation.leftovers_collected.connect(
			func(machine: SimMachine, item_id: StringName, count: int) -> void:
				collected.append("%s %s %d" % [machine.instance_id, item_id, count]))
	assembler.tray.add(&"proton", 6)
	assembler.select_recipe(&"proton")
	check_equal(assembler.tray.count(&"proton"), 6, "the same recipe collects nothing")
	assembler.select_recipe(&"neutron")
	check_equal(assembler.tray.total(), 0, "the output is empty")
	check_equal(simulation.inventory.count(&"proton"), 6, "protons are in the inventory")
	assembler.select_recipe(&"proton")
	check_equal(collected, ["nucleon_assembler_1 proton 6"] as Array[String],
			"reported once, and not when there is nothing")


func test_leftovers_that_do_not_fit_stay() -> void:
	var simulation: Simulation = new_simulation()
	var assembler: AssemblerSim = assembler_of(simulation)
	simulation.inventory.add(&"proton", 990 - 4)
	assembler.tray.add(&"proton", 6)
	assembler.select_recipe(&"neutron")
	check_equal(simulation.inventory.count(&"proton"), 990, "4 fit")
	check_equal(assembler.tray.count(&"proton"), 2, "2 stay")
	simulation.discard(0)
	check_equal(simulation.take(assembler, &"proton"), 2, "and can still be taken")


func test_a_craft_running_during_the_change_is_collected() -> void:
	var config: GameConfig = editable_config()
	for recipe: RecipeDef in (definition_of(config, ASSEMBLER) as AssemblerDef).recipes:
		recipe.craft_time = 1.0
	var simulation: Simulation = new_simulation(config)
	var assembler: AssemblerSim = assembler_of(simulation)
	assembler.inputs.add(&"quark_up", 5)
	assembler.inputs.add(&"quark_down", 5)
	assembler.craft()
	run_steps(simulation, 5)
	assembler.select_recipe(&"neutron")
	run_steps(simulation, 15)
	check_equal(simulation.inventory.count(&"proton"), 1, "the proton went to the inventory")
	check_equal(assembler.tray.total(), 0, "not to the output")
	assembler.craft()
	run_steps(simulation, 20)
	check_equal(assembler.tray.count(&"neutron"), 1, "the neutron waits as usual")


func test_bad_amounts_move_nothing() -> void:
	var from: ItemBuffer = ItemBuffer.with_shared_limit(10)
	var to: ItemBuffer = ItemBuffer.with_shared_limit(10)
	from.add(&"proton", 5)
	for amount: int in [0, -3]:
		check_equal(ItemContainer.move(from, to, &"proton", amount), 0, "amount %d" % amount)
	check_equal(ItemContainer.move(from, from, &"proton"), 0, "onto itself")
	check_equal(ItemContainer.move(from, null, &"proton"), 0, "to nowhere")
	check_equal(from.total(), 5, "nothing was lost")


## Plays at random and follows every quark from its spawn to its sale.
func test_random_play_conserves_items() -> void:
	var config: GameConfig = editable_config()
	config.tubes_unlocked = true
	config.inventory_slots = 3
	config.find_item(&"quark_up").max_stack = 7
	config.find_item(&"proton").max_stack = 4
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var simulation: Simulation = new_simulation(config)
	var spawned: Array[int] = [0]
	var sold: Array[int] = [0]
	_count_flow(simulation, spawned, sold)
	var mistakes: int = 0
	var reloads: int = 0
	for turn: int in 4000:
		run_steps(simulation, rng.randi_range(0, 12))
		if rng.randf() < 0.02:
			var restored: Simulation = Simulation.new(config, turn)
			restored.load_state(JSON.parse_string(
					JSON.stringify(simulation.save_state(), "", true, true)))
			simulation = restored
			_count_flow(simulation, spawned, sold)
			reloads += 1
		_play_random_move(simulation, rng)
		if spawned[0] - sold[0] != _quarks_in(simulation):
			mistakes += 1
	check_equal(mistakes, 0, "turns where quarks were lost or duplicated")
	check(spawned[0] > 250 and sold[0] > 100 and reloads > 20,
			"covers enough: %d spawned, %d sold, %d reloads" % [spawned[0], sold[0], reloads])


func _count_flow(simulation: Simulation, spawned: Array[int], sold: Array[int]) -> void:
	generator_of(simulation).quark_spawned.connect(func(_id: StringName, _count: int) -> void:
		spawned[0] += 1)
	simulation.matter_sold.connect(
			func(_id: StringName, count: int) -> void: sold[0] += count * 3)


func _play_random_move(simulation: Simulation, rng: RandomNumberGenerator) -> void:
	var generator: GeneratorSim = generator_of(simulation)
	var assembler: AssemblerSim = assembler_of(simulation)
	var quark: StringName = [&"quark_up", &"quark_down"][rng.randi() % 2]
	var slot: int = rng.randi_range(-1, 3)
	match rng.randi() % 11:
		0: simulation.take(generator, quark, slot)
		1: simulation.take_all(generator)
		2: simulation.deposit(assembler, quark, slot)
		3: simulation.deposit_all(assembler)
		4: simulation.take_back(assembler, quark, slot)
		5:
			assembler.select_recipe([&"proton", &"neutron"][rng.randi() % 2])
			assembler.craft()
		6: simulation.take_all(assembler)
		7: simulation.inventory.move_stack(slot, rng.randi_range(0, 2))
		8:
			var nucleon: StringName = [&"proton", &"neutron"][rng.randi() % 2]
			dock_trader(simulation)
			if rng.randf() < 0.8:
				simulation.deposit(bay_of(simulation), nucleon, slot, rng.randi_range(-1, 12))
			else:
				simulation.take_back(bay_of(simulation), nucleon, slot, rng.randi_range(-1, 12))
		9:
			var end: String = quark.trim_prefix("quark_")
			simulation.network.add(generator, StringName(end + "_out"), assembler, StringName(end + "_in"))
		10:
			for link: LinkSim in simulation.network.links():
				simulation.network.remove(link)


## Every quark in the ship. A nucleon holds 3.
func _quarks_in(simulation: Simulation) -> int:
	var sum: int = 0
	for container: ItemContainer in [simulation.inventory, generator_of(simulation).storage,
			assembler_of(simulation).inputs, assembler_of(simulation).tray, bay_of(simulation).storage]:
		for item_id: StringName in container.item_ids():
			sum += container.count(item_id) * (1 if item_id.begins_with("quark") else 3)
	for link: LinkSim in simulation.network.links():
		sum += link.item_ids().size()
	return sum
