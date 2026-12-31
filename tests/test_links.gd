extends TestCase

const Result := LinkNetwork.Result
const UP: StringName = &"quark_up"
const DOWN: StringName = &"quark_down"
const PROTON: StringName = &"proton"
const NEUTRON: StringName = &"neutron"
const ELECTRON: StringName = &"electron"

var _refused: int = 0
var _returned: Dictionary[StringName, int] = {}


func test_new_games_have_no_tubes() -> void:
	var simulation: Simulation = new_simulation()
	check(not simulation.tubes_unlocked, "tubes are locked")
	check(simulation.network.links().is_empty(), "no tubes")
	check_equal(simulation.network.check_port(generator_of(simulation), &"up_out"), Result.LOCKED,
			"cannot start one")
	check(_connect_up(simulation) == null, "cannot connect while locked")
	run_seconds(simulation, 60.0)
	check_equal(assembler_of(simulation).inputs.total(), 0, "nothing arrives by itself")


func test_logistics_unlocks_tubes() -> void:
	var simulation: Simulation = new_simulation()
	check(not simulation.is_category_unlocked(&"logistics"), "no category yet")
	check(simulation.is_category_unlocked(&"facilities"), "facilities are always there")
	learn(simulation, &"quark_tubes", 1)
	check(simulation.tubes_unlocked and simulation.is_category_unlocked(&"logistics"), "unlocked")
	simulation.seen_categories.append(&"logistics")
	_connect_up(simulation)
	var restored: Simulation = _reload(simulation)
	check(restored.tubes_unlocked, "still unlocked after loading")
	check_equal(restored.seen_categories, [&"logistics"] as Array[StringName], "not new again")
	check_equal(restored.network.links().size(), 1, "with its tube")


## Logistics is a main node: it needs nothing else. Whoever has it keeps it.
func test_logistics_from_older_saves() -> void:
	var simulation: Simulation = new_simulation()
	simulation.wallet.earn(BigNumber.from_float(5000.0))
	var coins: BigNumber = simulation.wallet.coins
	simulation.research.load_state({"levels": {"quark_tubes": 1}})
	check(simulation.tubes_unlocked, "tubes stay unlocked")
	check_equal(simulation.research.start(&"quark_tubes"), ResearchSim.Result.MAX_LEVEL,
			"it cannot be bought again")
	var restored: Simulation = _reload(simulation)
	check(restored.tubes_unlocked, "also after saving again")
	check(restored.wallet.coins.is_equal(coins), "nothing was charged")
	restored.research.load_state({"active": "quark_tubes", "ticks_left": 20})
	check_equal(restored.research.active.id, &"quark_tubes", "one in progress goes on")
	run_seconds(restored, 1.0)
	check_equal(restored.research.level_of(&"quark_tubes"), 1, "and finishes")
	check(restored.wallet.coins.is_equal(coins), "without paying again")
	var fresh: Simulation = new_simulation()
	fresh.wallet.earn(BigNumber.from_float(5000.0))
	fresh.research.load_state({})
	check_equal(fresh.research.start(&"quark_tubes"), ResearchSim.Result.OK,
			"a new game only needs the coins")


func test_every_refusal() -> void:
	var simulation: Simulation = _simulation_with_boxes(1)
	var network: LinkNetwork = simulation.network
	var generator: GeneratorSim = generator_of(simulation)
	var assembler: AssemblerSim = assembler_of(simulation)
	var box: StorageSim = _box(simulation, 1)
	for refused: Array in [
			[generator, &"up_out", generator, &"down_out", Result.SAME_MACHINE],
			[box, &"in", box, &"out", Result.SAME_MACHINE],
			[generator, &"up_out", generator, &"up_out", Result.SAME_MACHINE],
			[assembler, &"up_in", box, &"in", Result.BOTH_INPUTS],
			[generator, &"up_out", assembler, &"out", Result.BOTH_OUTPUTS],
			[generator, &"up_out", assembler, &"down_in", Result.WRONG_ITEM],
			[assembler, &"down_in", generator, &"up_out", Result.WRONG_ITEM],
			[generator, &"side", assembler, &"up_in", Result.NO_PORT],
			[generator, &"up_out", null, &"up_in", Result.NO_PORT]]:
		var label: String = "%s to %s" % [refused[1], refused[3]]
		check_equal(network.check(refused[0], refused[1], refused[2], refused[3]), refused[4], label)
		check(network.add(refused[0], refused[1], refused[2], refused[3]) == null, "%s: none" % label)
	check(network.links().is_empty(), "nothing was connected")
	check(network.add(generator, &"up_out", assembler, &"up_in") != null, "output to input")
	check_equal(network.check(generator, &"up_out", box, &"in"), Result.OUTPUT_FULL, "output taken")
	check_equal(network.check_port(generator, &"up_out"), Result.OUTPUT_FULL, "cannot start there")
	simulation.tubes_unlocked = false
	check_equal(network.check(generator, &"down_out", assembler, &"down_in"), Result.LOCKED, "locked")


func test_either_end_can_be_first() -> void:
	var simulation: Simulation = _unlocked_simulation()
	var link: LinkSim = simulation.network.add(
			assembler_of(simulation), &"up_in", generator_of(simulation), &"up_out")
	check(link.from == generator_of(simulation) and link.to == assembler_of(simulation),
			"items go from the output to the input")
	check(simulation.goals.is_complete(CONFIG.goals.filter(func(goal: GoalDef) -> bool:
		return goal.id == &"connect_tube")[0]), "and the goal is done")


func test_port_limits() -> void:
	var simulation: Simulation = _simulation_with_boxes(4)
	var network: LinkNetwork = simulation.network
	var box: StorageSim = _box(simulation, 1)
	for i: int in 3:
		check(network.add(_box(simulation, i + 2), &"out", box, &"in") != null, "input: %d" % (i + 1))
	check_equal(network.check(assembler_of(simulation), &"out", box, &"in"), Result.INPUT_FULL,
			"an input takes three")
	check_equal(network.check_port(box, &"in"), Result.INPUT_FULL, "it cannot start there either")
	for i: int in 3:
		check(network.add(box, &"out", _box(simulation, i + 2), &"in") != null, "output: %d" % (i + 1))
	check_equal(network.check_port(box, &"out"), Result.OUTPUT_FULL, "a storage sends to three")


func test_connected_output_cannot_be_taken() -> void:
	var simulation: Simulation = _unlocked_simulation()
	var generator: GeneratorSim = generator_of(simulation)
	generator.storage.add(UP, 5)
	generator.storage.add(DOWN, 5)
	var link: LinkSim = _connect_up(simulation)
	check_equal(simulation.take(generator, UP), 0, "up belongs to the tube")
	check_equal(simulation.take(generator, UP, 2), 0, "dragging is refused too")
	check_equal(simulation.take_all(generator), 5, "only the down quarks")
	check_equal(generator.storage.count(UP), 5, "up stays")
	check(simulation.network.remove(link), "removed")
	check_equal(simulation.take(generator, UP), 5, "free again without the tube")


func test_throughput_and_travel_time_come_from_data() -> void:
	for rate: float in [0.5, 2.0, 3.0, 40.0]:
		for travel_time: float in [0.1, 1.5]:
			var simulation: Simulation = _unlocked_simulation(rate, travel_time)
			var generator: GeneratorSim = generator_of(simulation)
			var assembler: AssemblerSim = assembler_of(simulation)
			var link: LinkSim = _connect_up(simulation)
			var arrived: int = 0
			for step: int in 400:
				generator.storage.add(UP, 10)
				simulation.network.tick()
				arrived += assembler.inputs.count(UP)
				assembler.inputs.remove(UP, assembler.inputs.count(UP))
			var expected: float = rate * (20.0 - travel_time)
			check(absf(arrived - expected) <= maxf(2.0, expected * 0.12),
					"%s/s, %s s: %d of %s" % [rate, travel_time, arrived, expected])
			check(absf(link.rate() - rate) <= rate * 0.2, "shows %s for %s" % [link.rate(), rate])
	var single: Simulation = _unlocked_simulation(1.0, 0.5)
	generator_of(single).storage.add(UP, 1)
	_connect_up(single)
	_tick(single, 10)
	check_equal(assembler_of(single).inputs.count(UP), 0, "still travelling at 0.45 s")
	_tick(single, 1)
	check_equal(assembler_of(single).inputs.count(UP), 1, "arrived after 0.5 s")


func test_instant_travel() -> void:
	var simulation: Simulation = _unlocked_simulation(20.0, 0.0)
	generator_of(simulation).storage.add(UP, 2)
	var link: LinkSim = _connect_up(simulation)
	_tick(simulation, 1)
	check_equal(assembler_of(simulation).inputs.count(UP), 1, "there at once")
	check(link.item_ids().is_empty(), "never inside the tube")


func test_blocked_tubes_wait() -> void:
	var simulation: Simulation = _unlocked_simulation()
	var generator: GeneratorSim = generator_of(simulation)
	var assembler: AssemblerSim = assembler_of(simulation)
	assembler.inputs.add(UP, 19)
	generator.storage.add(UP, 10)
	check(not simulation.network.takes_from(generator, UP), "no tube takes them")
	var link: LinkSim = _connect_up(simulation)
	_tick(simulation, 20)
	check(not link.is_blocked, "not while they travel")
	check(simulation.network.takes_from(generator, UP), "new ones go into the tube")
	check(not simulation.network.takes_from(generator, DOWN), "only that kind")
	_tick(simulation, 180)
	check(link.is_blocked, "blocked")
	check(not simulation.network.takes_from(generator, UP), "new ones stay in the machine")
	check_equal(assembler.inputs.count(UP), 20, "exactly full")
	var inside: int = link.item_ids().size()
	check_equal(inside, 3, "the tube is full")
	check_equal(generator.storage.count(UP), 10 - 1 - inside, "the rest waits at the source")
	var places: Array[int] = []
	for parcel: LinkSim.Parcel in link.parcels():
		places.append(parcel.ticks_left)
	check_equal(places, [0, 10, 20] as Array[int], "in a queue")
	assembler.inputs.remove(UP, 1)
	_tick(simulation, 1)
	check_equal(assembler.inputs.count(UP), 20, "the first goes in at once")
	check(not link.is_blocked, "and it moves again")


func test_tubes_share_an_input_fairly() -> void:
	var simulation: Simulation = _simulation_with_boxes(3)
	var assembler: AssemblerSim = assembler_of(simulation)
	var given: Array[int] = [0, 0, 0]
	for i: int in 3:
		_box(simulation, i + 1).contents.add(UP, 500)
		simulation.network.add(_box(simulation, i + 1), &"out", assembler, &"up_in")
	var most: int = 0
	for turn: int in 900:
		_tick(simulation, 1)
		most = maxi(most, assembler.inputs.count(UP))
		# The same rhythm as the tubes, which would favor one of them.
		if turn % 6 == 0:
			assembler.inputs.remove(UP, 1)
	for i: int in 3:
		given[i] = 500 - _box(simulation, i + 1).contents.count(UP)
	check(given.min() >= 40 and given.max() - given.min() <= 2, "the same from each: %s" % [given])
	check_equal(most, 20, "never more than fits")


func test_a_storage_feeds_both_inputs() -> void:
	var simulation: Simulation = _simulation_with_boxes(1)
	var box: StorageSim = _box(simulation, 1)
	var assembler: AssemblerSim = assembler_of(simulation)
	box.contents.add(DOWN, 30)
	box.contents.add(ELECTRON, 9)
	box.contents.add(UP, 30)
	var up: LinkSim = simulation.network.add(box, &"out", assembler, &"up_in")
	var down: LinkSim = simulation.network.add(assembler, &"down_in", box, &"out")
	check(up != null and down != null, "two tubes from one output")
	_tick(simulation, 100)
	check_equal(assembler.inputs.count(UP), assembler.inputs.count(DOWN), "both at the same pace")
	check(assembler.inputs.count(UP) > 5, "and they arrive")
	_tick(simulation, 600)
	check_equal(assembler.inputs.count(UP), 20, "up is full")
	check_equal(assembler.inputs.count(DOWN), 20, "down is full")
	check_equal(box.contents.count(ELECTRON), 9, "nothing the other end does not take")
	for link: LinkSim in [up, down]:
		check(not link.item_ids().has(ELECTRON), "nor inside a tube")
	check_equal(simulation.move_between(box.contents, 0, simulation.inventory, 2), 2,
			"still usable by hand")


func test_a_storage_shares_its_last_items() -> void:
	var simulation: Simulation = _simulation_with_boxes(4)
	for i: int in 3:
		simulation.network.add(_box(simulation, 1), &"out", _box(simulation, i + 2), &"in")
	for i: int in 30:
		_box(simulation, 1).contents.add(PROTON)
		_tick(simulation, 20)
	_tick(simulation, 60)
	for i: int in 3:
		check_equal(_box(simulation, i + 2).contents.count(PROTON), 10, "tube %d" % (i + 1))


## What does not fit must not stop what does.
func test_a_mixed_tube_skips_what_does_not_fit() -> void:
	var simulation: Simulation = _simulation_with_boxes(2)
	var target: Inventory = _box(simulation, 2).contents
	for i: int in 9:
		target.slot(i).add(ELECTRON, 9999)
	target.slot(9).add(PROTON, 5)
	_box(simulation, 1).contents.add(UP, 10)
	var link: LinkSim = simulation.network.add(_box(simulation, 1), &"out", _box(simulation, 2), &"in")
	_tick(simulation, 60)
	check(link.is_blocked and link.item_ids().is_empty(), "no quark enters")
	_box(simulation, 1).contents.add(PROTON, 5)
	_tick(simulation, 120)
	check_equal(target.count(PROTON), 10, "protons still pass")


func test_two_storages_in_a_loop() -> void:
	var simulation: Simulation = _simulation_with_boxes(2, 20.0, 0.5)
	var first: StorageSim = _box(simulation, 1)
	var second: StorageSim = _box(simulation, 2)
	first.contents.add(UP, 200)
	first.contents.add(PROTON, 50)
	second.contents.add(ELECTRON, 80)
	simulation.network.add(first, &"out", second, &"in")
	simulation.network.add(second, &"out", first, &"in")
	var expected: Dictionary[StringName, int] = {UP: 200, PROTON: 50, ELECTRON: 80}
	var mistakes: int = 0
	var started: int = Time.get_ticks_usec()
	for turn: int in 12000:
		simulation.network.tick()
		if turn % 50 == 0:
			var counts: Dictionary[StringName, int] = _count_all(simulation)
			if counts != expected:
				mistakes += 1
	var each: float = (Time.get_ticks_usec() - started) / 12000.0
	check_equal(mistakes, 0, "times something was lost or doubled")
	check(each < 1000.0, "a tick takes %d microseconds" % each)
	for link: LinkSim in simulation.network.links():
		check(link.item_ids().size() <= 10, "the tubes hold no more than they can")


func test_removing_delivers_what_fits() -> void:
	var simulation: Simulation = _busy_simulation()
	var link: LinkSim = simulation.network.links()[0]
	var inside: int = link.item_ids().size()
	var arrived: int = assembler_of(simulation).inputs.count(UP)
	check(inside >= 2, "items are travelling")
	check(simulation.network.remove(link), "removed")
	check(simulation.network.links().is_empty(), "gone at once")
	check_equal(assembler_of(simulation).inputs.count(UP), arrived + inside, "all of them arrived")
	check(not simulation.network.remove(link), "only once")
	check(_connect_up(simulation) != null, "the output can be connected again")


func test_removing_gives_back_what_does_not_fit() -> void:
	var simulation: Simulation = _unlocked_simulation()
	var generator: GeneratorSim = generator_of(simulation)
	var assembler: AssemblerSim = assembler_of(simulation)
	simulation.network.items_returned.connect(_on_returned)
	simulation.network.removal_refused.connect(func(_link: LinkSim) -> void: _refused += 1)
	assembler.inputs.add(UP, 20)
	generator.storage.add(UP, 10)
	var link: LinkSim = _connect_up(simulation)
	_tick(simulation, 100)
	check_equal(link.item_ids().size(), 3, "three wait inside")
	# One place at each: the target, the source and the inventory.
	assembler.inputs.remove(UP, 1)
	generator.storage.add(UP, 2)
	for i: int in simulation.inventory.slot_count():
		simulation.inventory.slot(i).add(ELECTRON, 9999)
	var before: Dictionary = simulation.save_state()
	check(not simulation.network.can_remove(link), "the third has no place")
	check(not simulation.network.remove(link), "so it is refused")
	check_equal(_refused, 1, "and said")
	check_equal(simulation.save_state(), before, "nothing changed")
	simulation.inventory.slot(4).remove(ELECTRON, simulation.inventory.slot(4).amount)
	check(simulation.network.remove(link), "with room it works")
	check_equal(assembler.inputs.count(UP), 20, "one arrived")
	check_equal(generator.storage.count(UP), 10, "one went back")
	check_equal(simulation.inventory.count(UP), 1, "one is in the inventory")
	check_equal(_returned, {UP: 1} as Dictionary[StringName, int], "and said")


func test_changing_the_recipe_while_connected() -> void:
	var simulation: Simulation = _simulation_with_boxes(1)
	var assembler: AssemblerSim = assembler_of(simulation)
	var box: StorageSim = _box(simulation, 1)
	assembler.inputs.add(UP, 20)
	assembler.inputs.add(DOWN, 20)
	assembler.tray.add(PROTON, 6)
	var link: LinkSim = simulation.network.add(assembler, &"out", box, &"in")
	_tick(simulation, 25)
	check(link.item_ids().has(PROTON), "protons are inside")
	assembler.select_recipe(NEUTRON)
	check_equal(simulation.inventory.total(), 0, "nothing jumps to the inventory")
	check_equal(simulation.network.links(), [link] as Array[LinkSim], "the tube stays")
	assembler.craft()
	run_seconds(simulation, 12.0)
	check_equal(box.contents.count(PROTON) + link.item_ids().count(PROTON), 6, "every proton moves on")
	check(box.contents.count(NEUTRON) >= 1, "and the neutrons follow")
	assembler.select_recipe(PROTON)
	run_seconds(simulation, 8.0)
	check_equal(assembler.tray.count(NEUTRON), 0, "also when changing back")


## 2 generators > assembler > storage for 10 minutes.
func test_a_full_chain_accounts_for_every_quark() -> void:
	var simulation: Simulation = _simulation_with_boxes(1)
	simulation.wallet.earn(BigNumber.from_float(5000.0))
	simulation.build(GENERATOR, Vector2i(1, 5), 0, ALIEN)
	var assembler: AssemblerSim = assembler_of(simulation)
	var made: Dictionary[StringName, int] = {UP: 0, DOWN: 0}
	var crafted: Array[int] = [0]
	for i: int in 2:
		var generator: GeneratorSim = simulation.find_machine(
				StringName("quark_generator_%d" % (i + 1))) as GeneratorSim
		generator.quark_spawned.connect(func(id: StringName, count: int) -> void: made[id] += count)
		simulation.network.add(generator, &"up_out", assembler, &"up_in")
		simulation.network.add(generator, &"down_out", assembler, &"down_in")
	simulation.network.add(assembler, &"out", _box(simulation, 1), &"in")
	assembler.craft_finished.connect(func(_id: StringName, count: int) -> void: crafted[0] += count)
	check_equal(simulation.network.links().size(), 5, "five tubes")
	var mistakes: int = 0
	for second: int in 600:
		run_steps(simulation, 20)
		# Both recipes, so that neither quark runs out for long.
		if second % 40 == 0:
			assembler.select_recipe(NEUTRON if second % 80 == 0 else PROTON)
		var counts: Dictionary[StringName, int] = _count_all(simulation)
		var protons: int = counts.get(PROTON, 0)
		var neutrons: int = counts.get(NEUTRON, 0)
		var ups: int = counts.get(UP, 0) + protons * 2 + neutrons
		var downs: int = counts.get(DOWN, 0) + protons + neutrons * 2
		if ups != made[UP] or downs != made[DOWN] or protons + neutrons != crafted[0]:
			mistakes += 1
	check_equal(mistakes, 0, "seconds in which a quark was missing or extra")
	check(crafted[0] >= 100, "the assembler never starves: %d nucleons" % crafted[0])
	check(_box(simulation, 1).contents.total() >= crafted[0] - 3, "and they reach the storage")


func test_saving_in_transit() -> void:
	var original: Simulation = _simulation_with_boxes(1)
	generator_of(original).storage.add(UP, 9)
	assembler_of(original).tray.add(PROTON, 3)
	assembler_of(original).tray.add(NEUTRON, 3)
	_connect_up(original)
	original.network.add(assembler_of(original), &"out", _box(original, 1), &"in")
	run_steps(original, 25)
	var restored: Simulation = _reload(original)
	check_equal(_as_json(restored), _as_json(original), "same state")
	check(restored.network.links()[0].item_ids().size() >= 2, "items inside")
	for i: int in 300:
		original.step()
		restored.step()
		if _as_json(restored) != _as_json(original):
			check(false, "differs after %d steps" % (i + 1))
			break
	check(restored.network.remove(restored.network.links()[0]), "it can be removed right away")


## From before tubes had ports: one kind of item each, and closed ones emptied.
func test_tubes_from_older_saves() -> void:
	var simulation: Simulation = _simulation_with_boxes(1)
	var up: Dictionary = {"from": "quark_generator_1", "item": "quark_up",
			"to": "nucleon_assembler_1", "allowance": 0.5, "travelling": [5, 15]}
	var protons: Dictionary = {"from": "nucleon_assembler_1", "item": "proton", "to": "box_1",
			"travelling": [7]}
	var neutrons: Dictionary = {"from": "nucleon_assembler_1", "item": "neutron", "to": "box_1",
			"travelling": []}
	var closed: Dictionary = {"from": "quark_generator_1", "item": "quark_down",
			"to": "nucleon_assembler_1", "closed": true, "travelling": [3, 9]}
	simulation.goals.load_state({})
	simulation.network.load_state([up, protons, neutrons, closed], simulation.machines())
	var links: Array[LinkSim] = simulation.network.links()
	check_equal(links.size(), 3, "the closed one is gone")
	check_equal(links[0].item_ids(), [UP, UP] as Array[StringName], "with its items")
	check_equal(links[1].from_port.id, &"out", "at the right port")
	check_equal(assembler_of(simulation).inputs.count(DOWN), 2, "what was in it arrived")
	run_seconds(simulation, 3.0)
	check_equal(_box(simulation, 1).contents.count(PROTON), 1, "they still work")


func test_damaged_tube_data() -> void:
	var simulation: Simulation = new_simulation()
	var good: Dictionary = {"from": "quark_generator_1", "from_port": "up_out",
			"to": "nucleon_assembler_1", "to_port": "up_in", "inside": [
				{"item": "quark_up", "ticks": 1e9}, 4, {}, {"item": "gold", "ticks": 2},
				{"item": "electron"}, {"item": "quark_up", "ticks": "x"}]}
	var bad: Array = [3, {}]
	for change: Dictionary in [{"from": "nowhere"}, {"from_port": "up_in"}, {"to_port": "down_in"},
			{"to_port": 7}, {"to": "quark_generator_1"}]:
		bad.append(good.merged(change, true))
	bad.append(good)
	simulation.load_state({"links": bad})
	check_equal(simulation.network.links().size(), 1, "only possible tubes")
	check_equal(simulation.network.links()[0].item_ids().size(), 2, "only what can be inside")
	run_seconds(simulation, 3.0)
	check(assembler_of(simulation).inputs.count(UP) >= 2, "still runs")


func _on_returned(_link: LinkSim, item_id: StringName, count: int) -> void:
	_returned[item_id] = _returned.get(item_id, 0) + count


func _connect_up(simulation: Simulation) -> LinkSim:
	return simulation.network.add(
			generator_of(simulation), &"up_out", assembler_of(simulation), &"up_in")


## Only the tubes, so nothing else is made or used.
func _tick(simulation: Simulation, count: int) -> void:
	for i: int in count:
		simulation.network.tick()


func _box(simulation: Simulation, number: int) -> StorageSim:
	return simulation.find_machine(StringName("box_%d" % number)) as StorageSim


## Everything in the ship, by item.
func _count_all(simulation: Simulation) -> Dictionary[StringName, int]:
	var counts: Dictionary[StringName, int] = {}
	var places: Array[ItemContainer] = [simulation.inventory]
	for machine: SimMachine in simulation.machines():
		for place: ItemContainer in [machine.tube_source(), machine.tube_target()]:
			if place != null and not places.has(place):
				places.append(place)
	for place: ItemContainer in places:
		for item_id: StringName in place.item_ids():
			counts[item_id] = counts.get(item_id, 0) + place.count(item_id)
	for link: LinkSim in simulation.network.links():
		for item_id: StringName in link.item_ids():
			counts[item_id] = counts.get(item_id, 0) + 1
	return counts


## Besides the generator and the assembler.
func _simulation_with_boxes(
		count: int, rate: float = 2.0, travel_time: float = 1.5
) -> Simulation:
	var simulation: Simulation = _unlocked_simulation(rate, travel_time)
	var boxes: Array[Dictionary] = []
	for i: int in count:
		boxes.append({"machine": "storage_tier_1", "instance": "box_%d" % (i + 1),
				"place": {}, "state": {}})
	simulation.load_state({"machines": boxes})
	learn(simulation, GENERATOR, 1)
	learn(simulation, ASSEMBLER, 1)
	return simulation


func _unlocked_simulation(rate: float = 2.0, travel_time: float = 1.5) -> Simulation:
	var config: GameConfig = editable_config()
	config.tubes_unlocked = true
	config.tube.items_per_second = rate
	config.tube.travel_time = travel_time
	return new_simulation(config)


## A tube with several up quarks inside and more waiting.
func _busy_simulation() -> Simulation:
	var simulation: Simulation = _unlocked_simulation(4.0, 1.5)
	generator_of(simulation).storage.add(UP, 9)
	_connect_up(simulation)
	run_steps(simulation, 13)
	return simulation


func _reload(simulation: Simulation) -> Simulation:
	var restored: Simulation = Simulation.new(simulation.config, SEED + 1)
	restored.load_state(JSON.parse_string(_as_json(simulation)))
	return restored


func _as_json(simulation: Simulation) -> String:
	return JSON.stringify(simulation.save_state(), "", true, true)
