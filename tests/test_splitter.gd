extends TestCase

const Result := LinkNetwork.Result
const SPLITTER: StringName = &"splitter"
const FILTERS: StringName = &"splitter_filters"
const UP: StringName = &"quark_up"
const DOWN: StringName = &"quark_down"
const PROTON: StringName = &"proton"
const NEUTRON: StringName = &"neutron"
const ELECTRON: StringName = &"electron"
const OUTPUTS: Array[StringName] = [&"out_left", &"out_front", &"out_right"]

var _strays: Array[Dictionary] = []


func test_research_unlocks_a_free_card() -> void:
	var simulation: Simulation = empty_simulation()
	learn(simulation, &"quark_tubes", 1)
	var is_shown: Callable = func() -> bool:
		return simulation.visible_offers(&"logistics").any(func(offer: ShopOfferDef) -> bool:
			return offer.machine.id == SPLITTER)
	check(not is_shown.call(), "a surprise at first")
	check_equal(simulation.check_build(SPLITTER, Vector2i(3, 3), 0, ALIEN), BuildRules.Result.LOCKED,
			"locked")
	learn(simulation, SPLITTER, 1)
	check(is_shown.call(), "there with its research")
	var coins: BigNumber = simulation.wallet.coins
	for x: int in 5:
		check_equal(simulation.build(SPLITTER, Vector2i(x * 2, 3), 0, ALIEN), BuildRules.Result.OK,
				"number %d" % (x + 1))
	check(simulation.wallet.coins.is_equal(coins), "all free")
	check(not _splitter(simulation, 1).has_filters, "without filters")
	check(not _splitter(simulation, 1).set_filter(&"out_left", [UP]), "which are refused")
	learn(simulation, FILTERS, 1)
	check(_splitter(simulation, 1).has_filters, "until they are researched")
	check(_splitter(simulation, 1).set_filter(&"out_left", [UP]), "then they work")
	check(not _splitter(simulation, 1).set_filter(&"in", [UP]), "but only for outputs")


## It needs no free cell in front, but others keep theirs.
func test_placing() -> void:
	var simulation: Simulation = _simulation(0, 0)
	learn(simulation, SPLITTER, 1)
	var wanted: BuildRules.Result = BuildRules.Result.BLOCKS_ACCESS
	check_equal(simulation.check_build(SPLITTER, Vector2i(1, 3), 0, ALIEN), wanted,
			"not where a machine is used")
	check_equal(simulation.check_build(SPLITTER, Vector2i(3, 1), 0, ALIEN), BuildRules.Result.OK,
			"right beside one")
	for cell: Vector2i in [Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4),
			Vector2i(3, 0), Vector2i(3, 1), Vector2i(3, 2)]:
		check_equal(simulation.build(SPLITTER, cell, 0, ALIEN), BuildRules.Result.OK, str(cell))
	check_equal(simulation.check_build(SPLITTER, Vector2i(3, 3), 0, ALIEN),
			BuildRules.Result.UNREACHABLE, "the last gap to the generator stays")


func test_without_outputs_nothing_enters() -> void:
	var simulation: Simulation = _simulation(1, 1)
	generator_of(simulation).storage.add(UP, 10)
	var link: LinkSim = simulation.network.add(
			generator_of(simulation), &"up_out", _splitter(simulation, 1), &"in")
	_tick(simulation, 100)
	check(link.item_ids().is_empty(), "not even into the tube")
	check(link.is_blocked, "which says it is blocked")
	check(not simulation.network.takes_from(generator_of(simulation), UP), "new ones stay visible")
	check_equal(simulation.inventory.total(), 0, "and nothing leaks away")
	_connect(simulation, _splitter(simulation, 1), &"out_left", _box(simulation, 1))
	_tick(simulation, 200)
	check_equal(_box(simulation, 1).contents.count(UP), 10, "with an output all arrive")


func test_even_sharing() -> void:
	var simulation: Simulation = _simulation(4, 1)
	_box(simulation, 1).contents.add(UP, 90)
	_feed(simulation, 1, [2, 3, 4])
	_tick(simulation, 90 * 10 + 80)
	for i: int in 3:
		check_equal(_box(simulation, i + 2).contents.count(UP), 30, "output %d" % (i + 1))


func test_as_fast_as_one_tube() -> void:
	for rate: float in [0.5, 2.0, 7.0, 20.0]:
		for used: int in [1, 3]:
			var simulation: Simulation = _simulation(5, 1, rate)
			_box(simulation, 1).contents.add(UP, 9000)
			_feed(simulation, 1, [2, 3, 4].slice(0, used))
			var alone: LinkSim = null
			_box(simulation, 5).contents.add(UP, 9000)
			alone = simulation.network.add(
					_box(simulation, 5), &"out", assembler_of(simulation), &"up_in")
			var reached: int = 0
			for turn: int in 1200:
				_tick(simulation, 1)
				reached += assembler_of(simulation).inputs.count(UP)
				assembler_of(simulation).inputs.remove(UP, assembler_of(simulation).inputs.count(UP))
			var sent: int = 9000 - _box(simulation, 1).contents.count(UP)
			check(sent >= 9000 - _box(simulation, 5).contents.count(UP) - 1,
					"%s/s with %d outputs: %d" % [rate, used, sent])
			check(alone.rate() > 0.0 and reached > 0, "the other tube works too")


func test_a_blocked_output_is_skipped() -> void:
	var simulation: Simulation = _simulation(3, 1)
	_box(simulation, 1).contents.add(UP, 200)
	_fill(_box(simulation, 2))
	var splitter: SplitterSim = _feed(simulation, 1, [2, 3])
	_tick(simulation, 600)
	check(_box(simulation, 3).contents.count(UP) >= 50, "the other gets everything")
	check_equal(_box(simulation, 2).contents.count(UP), 0, "none for the full one")
	check(splitter.contents.total() <= 5, "never more than it holds")


## An output that opens again takes its turns, without catching up.
func test_no_catching_up() -> void:
	var simulation: Simulation = _simulation(4, 1)
	_box(simulation, 1).contents.add(UP, 900)
	_fill(_box(simulation, 2))
	var splitter: SplitterSim = _feed(simulation, 1, [2, 3, 4])
	var order: Array[StringName] = []
	splitter.item_sent.connect(func(port_id: StringName) -> void: order.append(port_id))
	_tick(simulation, 1000)
	check(not order.has(OUTPUTS[0]), "blocked for a while")
	order.clear()
	_empty_slot(_box(simulation, 2).contents, 0)
	_tick(simulation, 600)
	check(order.size() >= 57, "%d went on" % order.size())
	for i: int in range(3, order.size()):
		if order[i] != order[i - 3] or order[i] == order[i - 1]:
			check(false, "turn %d is uneven: %s" % [i, order])
			return
	for port_id: StringName in OUTPUTS:
		check(absi(order.count(port_id) * 3 - order.size()) <= 3, "%s: %d" % [
				port_id, order.count(port_id)])


## The same after both the machine and its tube were full of one item.
func test_no_catching_up_behind_a_full_tube() -> void:
	var simulation: Simulation = _simulation(3, 1)
	var assembler: AssemblerSim = assembler_of(simulation)
	_box(simulation, 1).contents.add(UP, 900)
	assembler.inputs.add(UP, 20)
	var splitter: SplitterSim = _splitter(simulation, 1)
	simulation.network.add(_box(simulation, 1), &"out", splitter, &"in")
	simulation.network.add(splitter, &"out_left", assembler, &"up_in")
	_connect(simulation, splitter, &"out_front", _box(simulation, 2))
	_tick(simulation, 1000)
	var order: Array[StringName] = []
	splitter.item_sent.connect(func(port_id: StringName) -> void: order.append(port_id))
	assembler.inputs.remove(UP, 20)
	_tick(simulation, 300)
	check(order.size() >= 28, "%d went on" % order.size())
	for i: int in range(1, order.size()):
		if order[i] == order[i - 1]:
			check(false, "twice in a row at %d: %s" % [i, order])
			return
	check(true, "they take turns")


func test_mixed_items_feed_an_assembler() -> void:
	var simulation: Simulation = _simulation(2, 1)
	var assembler: AssemblerSim = assembler_of(simulation)
	_box(simulation, 1).contents.add(UP, 100)
	_box(simulation, 1).contents.add(DOWN, 50)
	var splitter: SplitterSim = _splitter(simulation, 1)
	simulation.network.add(_box(simulation, 1), &"out", splitter, &"in")
	simulation.network.add(splitter, &"out_left", assembler, &"up_in")
	simulation.network.add(splitter, &"out_right", assembler, &"down_in")
	_connect(simulation, assembler, &"out", _box(simulation, 2))
	run_seconds(simulation, 600.0)
	check_equal(_box(simulation, 2).contents.count(PROTON), 50, "every quark became a proton")


## One full kind, with eight kinds and five places.
func test_more_kinds_than_places() -> void:
	var simulation: Simulation = _simulation(3, 2, 2.0, 8)
	var ids: Array[StringName] = []
	for item: ItemDef in simulation.config.items:
		ids.append(item.id)
	check_equal(ids.size(), 8, "eight kinds")
	learn(simulation, FILTERS, 1)
	var source: Inventory = _box(simulation, 1).contents
	var target: Inventory = _box(simulation, 2).contents
	# Seven kinds have a slot with room for a few. The last one has none.
	for i: int in 10:
		target.slot(i).add(ids[i % 7], 9999)
	_feed(simulation, 1, [2])
	var splitter: SplitterSim = _splitter(simulation, 1)
	for item_id: StringName in ids:
		check(splitter.contents.free_space(item_id) == 1, "a place for %s" % item_id)
	for blocked: StringName in ids:
		source.add(blocked, 90)
	_tick(simulation, 600)
	for i: int in 7:
		var before: int = target.count(ids[i])
		target.remove(ids[i], 30)
		_tick(simulation, 500)
		check_equal(target.count(ids[i]), before, "%s still passes" % ids[i])
	check(splitter.contents.total() <= 8, "never more than one of each when all are stuck")


## Items already on the way when their place is taken let the others pass.
func test_a_surprise_never_jams() -> void:
	var simulation: Simulation = _simulation(3, 2)
	var assembler: AssemblerSim = assembler_of(simulation)
	var source: Inventory = _box(simulation, 1).contents
	var first: SplitterSim = _splitter(simulation, 1)
	var second: SplitterSim = _splitter(simulation, 2)
	simulation.network.add(_box(simulation, 1), &"out", first, &"in")
	simulation.network.add(first, &"out_front", second, &"in")
	simulation.network.add(second, &"out_left", assembler, &"up_in")
	simulation.network.add(second, &"out_right", assembler, &"down_in")
	source.add(UP, 200)
	for turn: int in 40:
		# Filled by hand, while quarks for that room are on the way.
		_tick(simulation, 7)
		assembler.inputs.add(UP, 20)
	source.add(DOWN, 40)
	_tick(simulation, 400)
	check(assembler.inputs.count(DOWN) == 20, "down passes: %d" % assembler.inputs.count(DOWN))


func test_filters() -> void:
	var simulation: Simulation = _simulation(4, 1)
	learn(simulation, FILTERS, 1)
	for item_id: StringName in [UP, DOWN, ELECTRON]:
		_box(simulation, 1).contents.add(item_id, 30)
	var splitter: SplitterSim = _feed(simulation, 1, [2, 3, 4])
	splitter.set_filter(&"out_left", [UP])
	splitter.set_filter(&"out_front", [DOWN, UP])
	splitter.set_filter(&"out_right", [ELECTRON])
	_tick(simulation, 1200)
	check_equal(_box(simulation, 2).contents.item_ids(), [UP] as Array[StringName], "only up")
	check(not _box(simulation, 3).contents.item_ids().has(ELECTRON), "two kinds")
	check_equal(_box(simulation, 3).contents.count(DOWN), 30, "all of the down quarks")
	check_equal(_box(simulation, 4).contents.count(ELECTRON), 30, "only electrons")
	check_equal(simulation.inventory.total(), 0, "nothing was left over")
	splitter.set_filter(&"out_right", [] as Array[StringName])
	check(splitter.is_allowed(&"out_right", PROTON), "no items means any")


func test_a_filter_change_empties_what_has_no_way_out() -> void:
	var simulation: Simulation = _filtered_chain()
	var expected: Dictionary[StringName, int] = _count_all(simulation)
	var first: SplitterSim = _splitter(simulation, 1)
	check(simulation.network.input_of(first).item_ids().has(UP), "up quarks are on the way")
	check(simulation.network.input_of(_splitter(simulation, 2)).item_ids().has(UP), "at both tubes")
	_splitter(simulation, 2).set_filter(&"out_left", [DOWN])
	_tick(simulation, 1)
	check(simulation.inventory.count(UP) >= 3, "they are in the inventory")
	check_equal(_strays.size(), 1, "one message for all")
	check_equal(_strays[0], {UP: simulation.inventory.count(UP)}, "with the total")
	for link: LinkSim in simulation.network.links():
		check(not link.to is SplitterSim or not link.item_ids().has(UP), "none in the tubes")
	_tick(simulation, 400)
	check_equal(_strays.size(), 1, "no more come")
	check(_box(simulation, 2).contents.count(DOWN) >= 20, "the rest goes on")
	check_equal(_count_all(simulation), expected, "nothing is lost")


func test_strays_wait_for_a_full_inventory() -> void:
	var simulation: Simulation = _filtered_chain()
	for i: int in simulation.inventory.slot_count():
		simulation.inventory.slot(i).add(ELECTRON, 9999)
	var expected: Dictionary[StringName, int] = _count_all(simulation)
	_splitter(simulation, 2).set_filter(&"out_left", [DOWN])
	_tick(simulation, 400)
	check(_strays.is_empty(), "nothing fits yet")
	check(_box(simulation, 2).contents.count(DOWN) >= 20, "the rest keeps moving")
	check_equal(_count_all(simulation), expected, "nothing is lost")
	var restored: Simulation = _reload(simulation)
	check_equal(_count_all(restored), expected, "nor by saving")
	_empty_slot(simulation.inventory, 3)
	_tick(simulation, 1)
	check(simulation.inventory.count(UP) >= 3, "with room they come")
	check_equal(_strays.size(), 1, "with one message")


func test_disconnecting_the_only_output() -> void:
	var simulation: Simulation = _simulation(2, 1)
	_strays.clear()
	simulation.network.strays_returned.connect(_on_strays)
	_box(simulation, 1).contents.add(UP, 50)
	_feed(simulation, 1, [2])
	_tick(simulation, 100)
	simulation.network.remove(_link_from(simulation, _splitter(simulation, 1)))
	_tick(simulation, 1)
	check(simulation.network.input_of(_splitter(simulation, 1)).item_ids().is_empty(), "empty tube")
	check(simulation.inventory.count(UP) >= 2, "the items are in the inventory")
	check_equal(_strays.size(), 1, "one message")
	check_equal(_count_all(simulation), {UP: 50} as Dictionary[StringName, int], "all of them")


func test_chained_splitters_share_evenly() -> void:
	var simulation: Simulation = _simulation(5, 2)
	_box(simulation, 1).contents.add(UP, 120)
	var first: SplitterSim = _splitter(simulation, 1)
	var second: SplitterSim = _splitter(simulation, 2)
	simulation.network.add(_box(simulation, 1), &"out", first, &"in")
	simulation.network.add(first, &"out_left", second, &"in")
	_connect(simulation, first, &"out_front", _box(simulation, 2))
	_connect(simulation, second, &"out_left", _box(simulation, 3))
	_connect(simulation, second, &"out_right", _box(simulation, 4))
	_tick(simulation, 1400)
	check_equal(_box(simulation, 2).contents.count(UP), 60, "half")
	check_equal(_box(simulation, 3).contents.count(UP), 30, "a quarter")
	check_equal(_box(simulation, 4).contents.count(UP), 30, "a quarter")


## What only the last one could take is not accepted by the first.
func test_acceptance_goes_through_a_chain() -> void:
	var simulation: Simulation = _simulation(1, 2)
	var assembler: AssemblerSim = assembler_of(simulation)
	for item_id: StringName in [ELECTRON, DOWN, UP]:
		_box(simulation, 1).contents.add(item_id, 10)
	simulation.network.add(_box(simulation, 1), &"out", _splitter(simulation, 1), &"in")
	simulation.network.add(_splitter(simulation, 1), &"out_left", _splitter(simulation, 2), &"in")
	simulation.network.add(_splitter(simulation, 2), &"out_left", assembler, &"up_in")
	check(_splitter(simulation, 1).contents.accepts(UP), "up can go through")
	check(not _splitter(simulation, 1).contents.accepts(DOWN), "down cannot")
	_tick(simulation, 400)
	check_equal(assembler.inputs.count(UP), 10, "up arrives")
	check_equal(_box(simulation, 1).contents.count(DOWN), 10, "down never leaves")
	check_equal(_box(simulation, 1).contents.count(ELECTRON), 10, "nor electrons")


func test_loops_are_refused() -> void:
	var simulation: Simulation = _simulation(1, 3)
	var network: LinkNetwork = simulation.network
	network.add(_splitter(simulation, 1), &"out_left", _splitter(simulation, 2), &"in")
	network.add(_splitter(simulation, 2), &"out_left", _splitter(simulation, 3), &"in")
	check_equal(network.check(_splitter(simulation, 3), &"out_left", _splitter(simulation, 1), &"in"),
			Result.LOOP, "three in a circle")
	check_equal(network.check(_splitter(simulation, 1), &"in", _splitter(simulation, 2), &"out_right"),
			Result.LOOP, "two, from the other end")
	check_equal(network.check(_splitter(simulation, 1), &"in", _splitter(simulation, 1), &"out_right"),
			Result.SAME_MACHINE, "itself")
	check_equal(network.check(_splitter(simulation, 1), &"out_front", _splitter(simulation, 2), &"in"),
			Result.INPUT_FULL, "one tube for each port")
	_connect(simulation, _splitter(simulation, 3), &"out_left", _box(simulation, 1))
	check(network.add(_box(simulation, 1), &"out", _splitter(simulation, 1), &"in") != null,
			"through a storage it is fine")
	var saved: Dictionary = simulation.save_state()
	for entry: Dictionary in saved["links"]:
		if entry["from"] == "box_1":
			entry["from"] = "splitter_3"
			entry["from_port"] = "out_front"
	var restored: Simulation = Simulation.new(simulation.config, SEED)
	restored.load_state(saved)
	check_equal(restored.network.links().size(), 3, "a damaged save cannot make one either")


func test_inserting_into_a_full_tube() -> void:
	var simulation: Simulation = _simulation(0, 0)
	learn(simulation, SPLITTER, 1)
	generator_of(simulation).storage.add(UP, 10)
	assembler_of(simulation).inputs.add(UP, 20)
	var link: LinkSim = simulation.network.add(
			generator_of(simulation), &"up_out", assembler_of(simulation), &"up_in")
	_tick(simulation, 100)
	check_equal(link.item_ids().size(), 3, "full")
	var expected: Dictionary[StringName, int] = _count_all(simulation)
	check_equal(simulation.build_into(link, &"out_front", SPLITTER, Vector2i(4, 1), 0, ALIEN),
			BuildRules.Result.OK, "built")
	var links: Array[LinkSim] = simulation.network.links()
	var splitter: SplitterSim = _splitter(simulation, 1)
	check_equal(links.size(), 2, "two tubes now")
	check(links[0].from == generator_of(simulation) and links[0].to == splitter, "source to it")
	check(links[1].from == splitter and links[1].to == assembler_of(simulation), "it to the target")
	check_equal(links[1].from_port.id, &"out_front", "from the chosen output")
	check_equal(links[0].item_ids().size() + links[1].item_ids().size(), 3, "with all items")
	check_equal(links[1].parcels()[0].ticks_left, 0, "the first still waits at the end")
	check_equal(_count_all(simulation), expected, "nothing is lost")
	check(not simulation.network.insert(links[0], splitter, &"out_left"), "not twice")
	assembler_of(simulation).inputs.remove(UP, 20)
	_tick(simulation, 300)
	check_equal(assembler_of(simulation).inputs.count(UP), 10, "all arrive")


func test_removing_joins_a_single_output() -> void:
	var simulation: Simulation = _simulation(2, 1)
	_box(simulation, 1).contents.add(UP, 40)
	var splitter: SplitterSim = _feed(simulation, 1, [2])
	_tick(simulation, 95)
	splitter.contents.hold([UP, UP])
	var expected: Dictionary[StringName, int] = _count_all(simulation)
	var inside: int = splitter.contents.total()
	for link: LinkSim in simulation.network.links():
		inside += link.item_ids().size()
	check(simulation.remove(splitter), "removed")
	check(simulation.find_machine(&"splitter_1") == null, "gone")
	var links: Array[LinkSim] = simulation.network.links()
	check_equal(links.size(), 1, "one tube is left")
	check(links[0].from == _box(simulation, 1) and links[0].to == _box(simulation, 2), "direct")
	check_equal(links[0].item_ids().size(), inside, "with all the items")
	var last: int = 0
	for parcel: LinkSim.Parcel in links[0].parcels():
		check(parcel.ticks_left >= last, "in their order")
		last = parcel.ticks_left
	check_equal(_count_all(simulation), expected, "nothing is lost")
	_tick(simulation, 600)
	check_equal(_box(simulation, 2).contents.count(UP), _count_all(simulation)[UP], "all arrive")


func test_positions_survive_a_round_trip() -> void:
	var simulation: Simulation = _simulation(0, 0)
	learn(simulation, SPLITTER, 1)
	generator_of(simulation).storage.add(UP, 10)
	var link: LinkSim = simulation.network.add(
			generator_of(simulation), &"up_out", assembler_of(simulation), &"up_in")
	_tick(simulation, 27)
	var before: Array[int] = _ticks_left(link)
	simulation.build_into(link, &"out_left", SPLITTER, Vector2i(4, 1), 0, ALIEN)
	check(simulation.remove(_splitter(simulation, 1)), "removed again")
	var after: Array[int] = _ticks_left(simulation.network.links()[0])
	check_equal(after.size(), before.size(), "the same items")
	for i: int in after.size():
		check(absi(after[i] - before[i]) <= 1, "%s and %s" % [before, after])


func test_removing_with_items_inside() -> void:
	var simulation: Simulation = _simulation(3, 1)
	_box(simulation, 1).contents.add(UP, 60)
	var splitter: SplitterSim = _feed(simulation, 1, [2, 3])
	_tick(simulation, 95)
	splitter.contents.hold([UP, UP, UP])
	var expected: Dictionary[StringName, int] = _count_all(simulation)
	check(simulation.remove(splitter), "removed")
	check(simulation.network.links().is_empty(), "with its tubes")
	check_equal(simulation.inventory.total(), 0, "the source has room for all")
	check_equal(_count_all(simulation), expected, "nothing is lost")
	check(not simulation.remove(splitter), "only once")
	check(not simulation.remove(generator_of(simulation)), "other machines stay")
	check_equal(simulation.build(SPLITTER, Vector2i(12, 7), 0, ALIEN), BuildRules.Result.OK, "again")


func test_removing_is_refused_without_room() -> void:
	var simulation: Simulation = _simulation(2, 1)
	_strays.clear()
	simulation.network.strays_returned.connect(_on_strays)
	var generator: GeneratorSim = generator_of(simulation)
	var splitter: SplitterSim = _splitter(simulation, 1)
	generator.storage.add(UP, 10)
	simulation.network.add(generator, &"up_out", splitter, &"in")
	_connect(simulation, splitter, &"out_left", _box(simulation, 1))
	_connect(simulation, splitter, &"out_right", _box(simulation, 2))
	_tick(simulation, 20)
	generator.storage.add(UP, 10)
	for place: Inventory in [simulation.inventory, _box(simulation, 1).contents]:
		for i: int in place.slot_count():
			place.slot(i).add(ELECTRON, 9999)
	var before: String = _as_json(simulation)
	check(not simulation.remove(splitter), "refused")
	check_equal(_as_json(simulation), before, "nothing changed")
	_empty_slot(simulation.inventory, 0)
	check(simulation.remove(splitter), "with room it works")
	check(simulation.inventory.count(UP) >= 1, "the rest is in the inventory")
	check_equal(_strays.size(), 1, "with one message")


## A tube back to the same storage would be pointless, so there is none.
func test_no_direct_tube_to_itself() -> void:
	var simulation: Simulation = _simulation(1, 1)
	_box(simulation, 1).contents.add(UP, 40)
	var splitter: SplitterSim = _feed(simulation, 1, [1])
	_tick(simulation, 95)
	check(simulation.remove(splitter), "removed")
	check(simulation.network.links().is_empty(), "no tube")
	check_equal(_box(simulation, 1).contents.count(UP), 40, "everything went back")


func test_saving() -> void:
	var original: Simulation = _simulation(4, 2)
	learn(original, FILTERS, 1)
	for item_id: StringName in [UP, DOWN, ELECTRON]:
		_box(original, 1).contents.add(item_id, 50)
	_feed(original, 1, [2, 3])
	original.network.add(_splitter(original, 1), &"out_right", _splitter(original, 2), &"in")
	_connect(original, _splitter(original, 2), &"out_left", _box(original, 4))
	_splitter(original, 1).set_filter(&"out_left", [UP, ELECTRON])
	_fill(_box(original, 3))
	run_steps(original, 137)
	var place: Vector2i = _splitter(original, 1).footprint.cell
	for cell: Vector2i in [Vector2i(13, 8), Vector2i(12, 8)]:
		original.move(_splitter(original, 1), cell, 3, ALIEN)
	check(place != _splitter(original, 1).footprint.cell, "moved and turned")
	var restored: Simulation = _reload(original)
	check_equal(_as_json(restored), _as_json(original), "same state")
	check_equal(_splitter(restored, 1).footprint.turns, 3, "with its rotation")
	check_equal(_splitter(restored, 1).filter_of(&"out_left"), [UP, ELECTRON] as Array[StringName],
			"and its filter")
	for i: int in 400:
		original.step()
		restored.step()
		if _as_json(restored) != _as_json(original):
			check(false, "differs after %d steps" % (i + 1))
			break


func test_damaged_splitter_data() -> void:
	var simulation: Simulation = _simulation(0, 0)
	simulation.load_state({"machines": [{"machine": "splitter", "instance": "a", "place": {},
			"state": {"items": ["quark_up", 4, "gold"], "filters": {
				"out_left": ["gold"], "out_front": 3, "in": ["quark_up"], "out_right": ["electron"]}}}]})
	var splitter: SplitterSim = simulation.find_machine(&"a") as SplitterSim
	check_equal(splitter.contents.all_items(), [UP] as Array[StringName], "only real items")
	check(splitter.filter_of(&"out_left").is_empty(), "an unknown item is no filter")
	check_equal(splitter.filter_of(&"out_right"), [ELECTRON] as Array[StringName], "the good one")
	run_seconds(simulation, 1.0)
	check_equal(simulation.inventory.count(UP), 1, "without outputs it empties itself")


func test_goal_of_feeding_two() -> void:
	var simulation: Simulation = _simulation(3, 2)
	var goal: GoalDef = simulation.config.goals.filter(func(one: GoalDef) -> bool:
		return one.id == &"feed_two")[0]
	simulation.network.add(_box(simulation, 1), &"out", _splitter(simulation, 1), &"in")
	_connect(simulation, _splitter(simulation, 1), &"out_left", _box(simulation, 2))
	_connect(simulation, _splitter(simulation, 1), &"out_right", _box(simulation, 2))
	check(not simulation.goals.is_complete(goal), "one machine twice is not enough")
	simulation.network.add(_splitter(simulation, 1), &"out_front", _splitter(simulation, 2), &"in")
	check(not simulation.goals.is_complete(goal), "nor another Splitter")
	_connect(simulation, _splitter(simulation, 2), &"out_front", _box(simulation, 3))
	check(simulation.goals.is_complete(goal), "two machines are, also through a chain")


## 10 minutes of quarks through two Splitters, while the player keeps changing
## filters and tubes.
func test_ten_minutes_lose_nothing() -> void:
	var simulation: Simulation = _simulation(4, 2)
	learn(simulation, FILTERS, 1)
	var source: Inventory = _box(simulation, 1).contents
	for item: ItemDef in simulation.config.items:
		source.add(item.id, 300)
	_feed(simulation, 1, [2, 3])
	var network: LinkNetwork = simulation.network
	network.add(_splitter(simulation, 1), &"out_right", _splitter(simulation, 2), &"in")
	_connect(simulation, _splitter(simulation, 2), &"out_left", _box(simulation, 4))
	network.add(_splitter(simulation, 2), &"out_right", assembler_of(simulation), &"up_in")
	var expected: Dictionary[StringName, int] = _count_all(simulation)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = SEED
	var mistakes: int = 0
	var most_inside: int = 0
	for second: int in 600:
		_tick(simulation, 20)
		var splitter: SplitterSim = _splitter(simulation, random.randi_range(1, 2))
		var output: StringName = OUTPUTS[random.randi_range(0, 2)]
		match random.randi_range(0, 9):
			0, 1:
				splitter.set_filter(output, [simulation.config.items[random.randi_range(0, 4)].id])
			2, 3, 4:
				splitter.set_filter(output, [] as Array[StringName])
			5:
				var link: LinkSim = _link_from(simulation, _splitter(simulation, 2))
				if link != null and network.remove(link):
					network.add(link.from, link.from_port.id, link.to, link.to_port.id)
			6:
				var target: Inventory = _box(simulation, random.randi_range(2, 4)).contents
				for item_id: StringName in target.item_ids():
					ItemContainer.move(target, source, item_id)
				for item_id: StringName in simulation.inventory.item_ids():
					ItemContainer.move(simulation.inventory, source, item_id)
		most_inside = maxi(most_inside, splitter.contents.total())
		if _count_all(simulation) != expected:
			mistakes += 1
	check_equal(mistakes, 0, "seconds in which something was missing or extra")
	check(most_inside <= 5, "never more than five inside: %d" % most_inside)


func _on_strays(_from: SplitterSim, counts: Dictionary[StringName, int]) -> void:
	_strays.append(counts)


## box 1 > splitter 1 > splitter 2 > box 2, full of up and down quarks.
func _filtered_chain() -> Simulation:
	_strays.clear()
	var simulation: Simulation = _simulation(2, 2)
	learn(simulation, FILTERS, 1)
	simulation.network.strays_returned.connect(_on_strays)
	simulation.network.add(_box(simulation, 1), &"out", _splitter(simulation, 1), &"in")
	simulation.network.add(_splitter(simulation, 1), &"out_left", _splitter(simulation, 2), &"in")
	_connect(simulation, _splitter(simulation, 2), &"out_left", _box(simulation, 2))
	_box(simulation, 1).contents.add(UP, 500)
	_tick(simulation, 85)
	_box(simulation, 1).contents.add(DOWN, 100)
	return simulation


## Box 1 goes into a Splitter, which feeds other boxes in the order of its ports.
func _feed(simulation: Simulation, number: int, boxes: Array) -> SplitterSim:
	var splitter: SplitterSim = _splitter(simulation, number)
	simulation.network.add(_box(simulation, 1), &"out", splitter, &"in")
	for i: int in boxes.size():
		_connect(simulation, splitter, OUTPUTS[i], _box(simulation, boxes[i]))
	return splitter


func _connect(
		simulation: Simulation, from: SimMachine, port_id: StringName, to: StorageSim
) -> LinkSim:
	return simulation.network.add(from, port_id, to, &"in")


func _link_from(simulation: Simulation, machine: SimMachine) -> LinkSim:
	var links: Array[LinkSim] = simulation.network.output_links(machine)
	return null if links.is_empty() else links[0]


func _ticks_left(link: LinkSim) -> Array[int]:
	var ticks: Array[int] = []
	for parcel: LinkSim.Parcel in link.parcels():
		ticks.append(parcel.ticks_left)
	return ticks


func _empty_slot(place: Inventory, index: int) -> void:
	place.slot(index).remove(place.slot(index).item_id, place.slot(index).amount)


func _fill(box: StorageSim) -> void:
	for i: int in box.contents.slot_count():
		box.contents.slot(i).add(ELECTRON, 9999)


## Only the tubes, so nothing else is made or used.
func _tick(simulation: Simulation, count: int) -> void:
	for i: int in count:
		simulation.network.tick()


func _box(simulation: Simulation, number: int) -> StorageSim:
	return simulation.find_machine(StringName("box_%d" % number)) as StorageSim


func _splitter(simulation: Simulation, number: int) -> SplitterSim:
	return simulation.find_machine(StringName("splitter_%d" % number)) as SplitterSim


## Everything in the ship, by item.
func _count_all(simulation: Simulation) -> Dictionary[StringName, int]:
	var counts: Dictionary[StringName, int] = {}
	var places: Array[ItemContainer] = [simulation.inventory]
	for machine: SimMachine in simulation.machines():
		for place: ItemContainer in [machine.tube_source(), machine.tube_target()]:
			if place != null and not places.has(place):
				places.append(place)
	for item: ItemDef in simulation.config.items:
		var count: int = 0
		for place: ItemContainer in places:
			count += place.count(item.id)
		for link: LinkSim in simulation.network.links():
			count += link.item_ids().count(item.id)
		if count > 0:
			counts[item.id] = count
	return counts


## A generator, an assembler, and these boxes and Splitters.
func _simulation(
		boxes: int, splitters: int, rate: float = 2.0, kinds: int = 5
) -> Simulation:
	var config: GameConfig = editable_config()
	config.tubes_unlocked = true
	config.tube.items_per_second = rate
	for i: int in range(config.items.size(), kinds):
		var item: ItemDef = config.items[0].duplicate() as ItemDef
		item.id = StringName("extra_%d" % i)
		config.items.append(item)
	var simulation: Simulation = new_simulation(config)
	var machines: Array[Dictionary] = []
	for i: int in boxes:
		machines.append({"machine": "storage_tier_1", "instance": "box_%d" % (i + 1)})
	for i: int in splitters:
		machines.append({"machine": "splitter", "instance": "splitter_%d" % (i + 1)})
	simulation.load_state({"machines": machines})
	learn(simulation, GENERATOR, 1)
	learn(simulation, ASSEMBLER, 1)
	return simulation


func _reload(simulation: Simulation) -> Simulation:
	var restored: Simulation = Simulation.new(simulation.config, SEED + 1)
	restored.load_state(JSON.parse_string(_as_json(simulation)))
	return restored


func _as_json(simulation: Simulation) -> String:
	return JSON.stringify(simulation.save_state(), "", true, true)
