extends TestCase

const UP: StringName = &"quark_up"
const DOWN: StringName = &"quark_down"

var _removed: int = 0


func test_new_games_have_no_links() -> void:
	var simulation: Simulation = new_simulation()
	check(not simulation.tubes_unlocked, "tubes are locked")
	check(simulation.links().is_empty(), "no links")
	check(simulation.add_link(generator_of(simulation), UP, assembler_of(simulation)) == null,
			"cannot link while locked")
	run_seconds(simulation, 60.0)
	check_equal(assembler_of(simulation).inputs.total(), 0, "nothing arrives by itself")


func test_logistics_unlocks_tubes() -> void:
	var simulation: Simulation = new_simulation()
	check(simulation.link_targets(generator_of(simulation), UP).is_empty(), "no targets yet")
	learn(simulation, &"quark_tubes", 1)
	check(simulation.tubes_unlocked, "unlocked")
	check_equal(simulation.link_targets(generator_of(simulation), UP),
			[assembler_of(simulation)] as Array[SimMachine], "only what takes quarks")
	check(simulation.link_targets(assembler_of(simulation), &"proton").is_empty(),
			"nothing takes protons")
	var link: LinkSim = simulation.add_link(generator_of(simulation), UP, assembler_of(simulation))
	check(simulation.output_link(generator_of(simulation), UP) == link, "the tube of that output")
	check(simulation.output_link(generator_of(simulation), DOWN) == null, "none on the other")
	check(simulation.link_targets(generator_of(simulation), UP).is_empty(), "already connected")
	var restored: Simulation = _reload(simulation)
	check(restored.tubes_unlocked, "still unlocked after loading")
	check_equal(restored.links().size(), 1, "with its tube")


func test_storages_take_and_send_anything() -> void:
	var simulation: Simulation = _simulation_with_storage(20.0, 0.5)
	var storage: StorageSim = simulation.find_machine(&"box") as StorageSim
	var assembler: AssemblerSim = assembler_of(simulation)
	assembler.tray.add(&"proton", 5)
	storage.contents.add(DOWN, 30)
	check(simulation.link_targets(assembler, &"proton").has(storage), "protons can go there")
	simulation.add_link(assembler, &"proton", storage)
	simulation.add_link(storage, DOWN, assembler)
	check_equal(simulation.move_between(storage.contents, 0, simulation.inventory, 4), 4,
			"still usable by hand")
	for i: int in 200:
		for link: LinkSim in simulation.links():
			link.tick()
	check_equal(storage.contents.count(&"proton"), 5, "protons arrived")
	check_equal(assembler.inputs.count(DOWN), 20, "fills the assembler")
	check_equal(storage.contents.count(DOWN), 6, "and keeps the rest")


func test_items_wait_in_the_tube_of_a_full_storage() -> void:
	var simulation: Simulation = _simulation_with_storage(20.0, 1.0)
	var storage: StorageSim = simulation.find_machine(&"box") as StorageSim
	var generator: GeneratorSim = generator_of(simulation)
	generator.storage.add(UP, 10)
	var link: LinkSim = simulation.add_link(generator, UP, storage)
	for i: int in 5:
		link.tick()
	var inside: int = link.travelling_count()
	check(inside > 0, "some are on their way")
	for i: int in storage.contents.slot_count():
		storage.contents.slot(i).add(&"electron", 9999)
	for i: int in 60:
		link.tick()
	check_equal(link.travelling_count(), inside, "they wait, and no more follow")
	var restored: Simulation = _reload(simulation)
	check_equal(restored.links()[0].travelling_count(), inside, "also after loading")
	storage.contents.slot(3).remove(&"electron", storage.contents.slot(3).amount)
	for i: int in 60:
		link.tick()
	check_equal(storage.contents.count(UP) + link.travelling_count()
			+ generator.storage.count(UP), 10, "none are lost")
	check(storage.contents.count(UP) >= inside, "they arrive once there is room")


## Research that finished counts, whatever an older save says about tubes.
func test_researched_tubes_unlock_while_loading() -> void:
	var simulation: Simulation = new_simulation()
	simulation.load_state({"tubes_unlocked": false, "research": {"levels": {"quark_tubes": 1}}})
	check(simulation.tubes_unlocked, "unlocked by its research")


func test_only_compatible_ports_connect() -> void:
	var simulation: Simulation = _unlocked_simulation()
	var generator: GeneratorSim = generator_of(simulation)
	var assembler: AssemblerSim = assembler_of(simulation)
	check(simulation.add_link(assembler, &"proton", generator) == null, "no input there")
	check(simulation.add_link(generator, &"proton", assembler) == null, "not an output")
	check(simulation.add_link(assembler, UP, assembler) == null, "not to itself")
	check(simulation.add_link(generator, UP, null) == null, "needs a target")
	check(simulation.add_link(generator, UP, assembler) != null, "output to input")
	check(simulation.add_link(generator, UP, assembler) == null, "one tube per output")
	check(simulation.add_link(generator, DOWN, assembler) != null, "other output is free")


func test_connected_output_cannot_be_taken() -> void:
	var simulation: Simulation = _unlocked_simulation()
	var generator: GeneratorSim = generator_of(simulation)
	assembler_of(simulation).inputs.add(UP, 20)
	generator.storage.add(UP, 5)
	generator.storage.add(DOWN, 5)
	var link: LinkSim = simulation.add_link(generator, UP, assembler_of(simulation))
	check_equal(simulation.take(generator, UP), 0, "up belongs to the tube")
	check_equal(simulation.take(generator, UP, 2), 0, "dragging is refused too")
	check_equal(simulation.take_all(generator), 5, "only the down quarks")
	check_equal(generator.storage.count(UP), 5, "up stays")
	simulation.remove_link(link)
	check_equal(simulation.take(generator, UP), 5, "free again without the tube")


func test_throughput_and_travel_time_come_from_data() -> void:
	for rate: float in [0.5, 2.0, 40.0]:
		# Short travel, or the places held at the target would be the limit.
		var simulation: Simulation = _unlocked_simulation(rate, 0.1)
		var generator: GeneratorSim = generator_of(simulation)
		var link: LinkSim = simulation.add_link(generator, UP, assembler_of(simulation))
		var sent: Array[int] = [0]
		link.item_sent.connect(func(_seconds: float) -> void: sent[0] += 1)
		for step: int in 100:
			generator.storage.add(UP, 10)
			assembler_of(simulation).inputs.remove(UP, assembler_of(simulation).inputs.count(UP))
			link.tick()
		check(absf(sent[0] - rate * 5.0) <= 2.0, "%s per second: %d in 5 s" % [rate, sent[0]])
	var single: Simulation = _unlocked_simulation(1.0, 0.5)
	generator_of(single).storage.add(UP, 1)
	var tube: LinkSim = single.add_link(generator_of(single), UP, assembler_of(single))
	for i: int in 10:
		tube.tick()
	check_equal(assembler_of(single).inputs.count(UP), 0, "still travelling at 0.45 s")
	tube.tick()
	check_equal(assembler_of(single).inputs.count(UP), 1, "arrived after 0.5 s")


func test_instant_travel() -> void:
	var simulation: Simulation = _unlocked_simulation(20.0, 0.0)
	generator_of(simulation).storage.add(UP, 2)
	var link: LinkSim = simulation.add_link(generator_of(simulation), UP, assembler_of(simulation))
	link.tick()
	check_equal(assembler_of(simulation).inputs.count(UP), 1, "there at once")
	check_equal(link.travelling_count(), 0, "never inside the tube")


func test_travelling_items_hold_their_place() -> void:
	var simulation: Simulation = _unlocked_simulation(20.0, 1.0)
	var inputs: ItemBuffer = assembler_of(simulation).inputs
	inputs.add(UP, 17)
	generator_of(simulation).storage.add(UP, 10)
	simulation.inventory.add(UP, 10)
	var link: LinkSim = simulation.add_link(generator_of(simulation), UP, assembler_of(simulation))
	for i: int in 2:
		link.tick()
	check_equal(link.travelling_count(), 2, "two inside")
	check_equal(simulation.deposit(assembler_of(simulation), UP), 1, "only one free place by hand")
	for i: int in 40:
		link.tick()
	check_equal(inputs.count(UP), 20, "exactly full")
	check_equal(generator_of(simulation).storage.count(UP), 8, "the rest waits at the source")


func test_removing_a_link_with_items_inside() -> void:
	var simulation: Simulation = _busy_simulation()
	var link: LinkSim = simulation.links()[0]
	var inside: int = link.travelling_count()
	simulation.link_removed.connect(func(_link: LinkSim) -> void: _removed += 1)
	simulation.remove_link(link)
	simulation.remove_link(link)
	check_equal(simulation.links().size(), 1, "still there while items are inside")
	check_equal(_removed, 0, "not gone yet")
	var waiting: int = generator_of(simulation).storage.count(UP)
	check_equal(simulation.take(generator_of(simulation), UP), waiting, "source is free at once")
	for i: int in 40:
		link.tick()
	check_equal(assembler_of(simulation).inputs.count(UP), inside, "everything inside arrived")
	run_steps(simulation, 1)
	check(simulation.links().is_empty() and _removed == 1, "then it disappears, once")


func test_new_link_while_the_old_one_empties() -> void:
	var simulation: Simulation = _busy_simulation()
	var old: LinkSim = simulation.links()[0]
	simulation.remove_link(old)
	var next: LinkSim = simulation.add_link(generator_of(simulation), UP, assembler_of(simulation))
	check(next != null, "the output can be linked again")
	check_equal(simulation.links().size(), 2, "both exist for a moment")
	check_equal(simulation.take(generator_of(simulation), UP), 0, "connected again")
	run_seconds(simulation, 3.0)
	check_equal(simulation.links(), [next] as Array[LinkSim], "only the new one is left")


func test_empty_link_is_removed_at_once() -> void:
	var simulation: Simulation = _unlocked_simulation()
	var link: LinkSim = simulation.add_link(generator_of(simulation), UP, assembler_of(simulation))
	simulation.remove_link(link)
	check(simulation.links().is_empty(), "gone")


func test_saving_while_items_travel() -> void:
	for close_first: bool in [false, true]:
		var original: Simulation = _busy_simulation()
		if close_first:
			original.remove_link(original.links()[0])
		var label: String = "closing link" if close_first else "open link"
		var restored: Simulation = _reload(original)
		check_equal(_as_json(restored), _as_json(original), "%s: same state" % label)
		check(restored.links()[0].travelling_count() >= 2, "%s: items inside" % label)
		check_equal(restored.is_output_connected(generator_of(restored), UP), not close_first,
				"%s: connection" % label)
		check_equal(restored.inventory.total(), original.inventory.total(), "%s: inventory" % label)
		for i: int in 200:
			original.step()
			restored.step()
			if _as_json(restored) != _as_json(original):
				check(false, "%s: differs after %d steps" % [label, i + 1])
				break
		check_equal(restored.links().size(), 0 if close_first else 1, "%s: links later" % label)


func test_links_can_change_right_after_loading() -> void:
	var restored: Simulation = _reload(_busy_simulation())
	var link: LinkSim = restored.links()[0]
	var inside: int = link.travelling_count()
	restored.remove_link(link)
	run_seconds(restored, 2.0)
	check(restored.links().is_empty(), "removed")
	check_equal(assembler_of(restored).inputs.count(UP), inside, "items arrived")


func test_damaged_link_data() -> void:
	var simulation: Simulation = new_simulation()
	var good: Dictionary = {"from": "quark_generator_1", "item": "quark_up",
			"to": "nucleon_assembler_1", "travelling": [5, "x", -3, 1e9]}
	simulation.load_state({"links": [
		3, {}, {"from": "quark_generator_1", "item": "gold", "to": "nucleon_assembler_1"},
		{"from": "nowhere", "item": "quark_up", "to": "nucleon_assembler_1"}, good, good,
	]})
	check_equal(simulation.links().size(), 2, "only possible links")
	check_equal(simulation.links()[0].travelling_count(), 3, "only numbers count as items")
	check(simulation.links()[1].is_closed, "a second tube on one output only empties itself")
	run_seconds(simulation, 3.0)
	check(assembler_of(simulation).inputs.count(UP) >= 6, "still runs")


func _simulation_with_storage(rate: float, travel_time: float) -> Simulation:
	var simulation: Simulation = _unlocked_simulation(rate, travel_time)
	simulation.load_state({"machines": [{"machine": "storage_tier_1", "instance": "box",
			"place": {}, "state": {}}], "tubes_unlocked": true})
	return simulation


func _unlocked_simulation(rate: float = 2.0, travel_time: float = 1.5) -> Simulation:
	var config: GameConfig = editable_config()
	config.tubes_unlocked = true
	config.tube.items_per_second = rate
	config.tube.travel_time = travel_time
	return new_simulation(config)


## An up quark link with several quarks inside and more waiting.
func _busy_simulation() -> Simulation:
	var simulation: Simulation = _unlocked_simulation(4.0, 1.5)
	simulation.inventory.add(&"proton", 12)
	generator_of(simulation).storage.add(UP, 9)
	simulation.add_link(generator_of(simulation), UP, assembler_of(simulation))
	run_steps(simulation, 13)
	return simulation


func _reload(simulation: Simulation) -> Simulation:
	var restored: Simulation = Simulation.new(simulation.config, SEED + 1)
	restored.load_state(JSON.parse_string(_as_json(simulation)))
	return restored


func _as_json(simulation: Simulation) -> String:
	return JSON.stringify(simulation.save_state(), "", true, true)
