extends TestCase
## Storage Tier 1, and machines that research unlocks.

const STORAGE: StringName = &"storage_tier_1"
const ELECTRONS: StringName = &"electron_generator"
const LOGISTICS: StringName = &"quark_tubes"


func test_research_comes_in_order() -> void:
	var simulation: Simulation = _rich_simulation()
	simulation.research.load_state({})
	for step: Array in [[GENERATOR, ASSEMBLER], [ASSEMBLER, ELECTRONS], [LOGISTICS, STORAGE]]:
		check_equal(simulation.research.check(step[1]), ResearchSim.Result.LOCKED,
				"%s waits for %s" % [step[1], step[0]])
		_research(simulation, step[0])
		check_equal(simulation.research.check(step[1]), ResearchSim.Result.OK,
				"%s is next" % step[1])


func test_machines_are_locked_until_researched() -> void:
	for machine_id: StringName in [GENERATOR, ASSEMBLER, ELECTRONS, STORAGE]:
		var simulation: Simulation = _rich_simulation()
		simulation.research.load_state({})
		var coins: BigNumber = simulation.wallet.coins
		check_equal(simulation.build(machine_id, Vector2i(1, 1), 0, ALIEN),
				BuildRules.Result.LOCKED, "%s is locked" % machine_id)
		check(simulation.wallet.coins.is_equal(coins), "nothing was paid")
		check(simulation.machines().is_empty(), "nothing was built")
		simulation.research.load_state({"levels": {String(machine_id): 1}})
		check_equal(simulation.build(machine_id, Vector2i(1, 1), 0, ALIEN),
				BuildRules.Result.OK, "%s is unlocked" % machine_id)


func test_the_menu_only_shows_what_is_researched() -> void:
	var simulation: Simulation = Simulation.new(CONFIG, SEED)
	var expected: Array[StringName] = [GENERATOR]
	check_equal(_visible_ids(simulation), expected, "a new game hints at the first one")
	learn(simulation, GENERATOR, 1)
	check_equal(_visible_ids(simulation), expected, "still alone")
	for machine_id: StringName in [ASSEMBLER, ELECTRONS]:
		learn(simulation, machine_id, 1)
		expected.append(machine_id)
		check_equal(_visible_ids(simulation), expected, "with %s" % machine_id)


func test_it_holds_ten_stacks_of_anything() -> void:
	var simulation: Simulation = _with_storage()
	var contents: Inventory = _contents(simulation)
	check_equal(contents.slot_count(), 10, "slots")
	for i: int in 10:
		var item: ItemDef = CONFIG.items[i % CONFIG.items.size()]
		check_equal(contents.add(item.id, item.max_stack), item.max_stack, "stack %d" % i)
	for item: ItemDef in CONFIG.items:
		check_equal(contents.free_space(item.id), 0, "no space for %s" % item.id)


func test_nothing_is_lost_on_the_way() -> void:
	var simulation: Simulation = _with_storage()
	var contents: Inventory = _contents(simulation)
	var inventory: Inventory = simulation.inventory
	inventory.add(&"electron", 60)
	check_equal(simulation.move_between(inventory, 0, contents, 25), 25, "part of a stack")
	check_equal(contents.count(&"electron"), 25, "in the storage")
	check_equal(inventory.count(&"electron"), 35, "still carried")
	check_equal(simulation.move_between(inventory, 3, contents), 0, "an empty slot")
	check_equal(simulation.move_between(inventory, 99, contents), 0, "no such slot")
	check_equal(simulation.move_between(contents, 0, inventory), 25, "all back")
	check_equal(inventory.count(&"electron"), 60, "everything is there")
	# With one free place left, only one fits.
	for i: int in 10:
		contents.add(&"proton", 99)
	contents.remove(&"proton", 1)
	inventory.add(&"proton", 5)
	check_equal(simulation.move_between(inventory, 1, contents), 1, "only what fits")
	check_equal(inventory.count(&"proton"), 4, "the rest stays")


func test_stacks_swap_between_the_two() -> void:
	var simulation: Simulation = _with_storage()
	var contents: Inventory = _contents(simulation)
	simulation.inventory.add(&"proton", 7)
	contents.add(&"electron", 3)
	Inventory.drop_stack(simulation.inventory.slot(0), contents.slot(0))
	check_equal(contents.count(&"proton"), 7, "protons went in")
	check_equal(simulation.inventory.count(&"electron"), 3, "electrons came out")


func test_contents_are_saved_in_their_slots() -> void:
	var simulation: Simulation = _with_storage()
	Inventory.drop_stack(_filled_slot(simulation), _contents(simulation).slot(6))
	var text: String = JSON.stringify(simulation.save_state())
	var loaded: Simulation = Simulation.new(CONFIG, SEED)
	loaded.load_state(JSON.parse_string(text))
	var contents: Inventory = _contents(loaded)
	check_equal(contents.slot(6).item_id, &"neutron", "the item")
	check_equal(contents.slot(6).amount, 12, "the amount")
	check_equal(contents.total(), 12, "nothing else")
	check_equal(JSON.stringify(loaded.save_state()), text, "saving again gives the same")


## Saves from when the old upgrade was called Quark Storage keep its levels.
func test_old_levels_still_count() -> void:
	var simulation: Simulation = Simulation.new(CONFIG, SEED)
	simulation.load_state({"research": {"levels": {"quark_storage": 2, "gluon_binding": 1}}})
	check_equal(simulation.research.level_of(&"quark_storage"), 2, "levels")
	check_equal(simulation.research.bonus(GENERATOR, ResearchEffectDef.Kind.OUTPUT_CAPACITY),
			20, "their effect")


## Saves from before these machines needed research.
func test_old_saves_keep_what_they_have() -> void:
	var data: Dictionary = new_simulation().save_state()
	data["research"] = {"levels": {}}
	var simulation: Simulation = Simulation.new(CONFIG, SEED)
	simulation.load_state(data)
	check_equal(simulation.machines().size(), 2, "both machines are there")
	for machine_id: StringName in [GENERATOR, ASSEMBLER]:
		check_equal(simulation.research.level_of(machine_id), 1, "%s is unlocked" % machine_id)
	check_equal(simulation.research.level_of(ELECTRONS), 0, "nothing else is")
	# Research without its machine, finished or still running.
	for saved: Dictionary in [{"levels": {"gluon_binding": 1}}, {"levels": {}, "active": "gluon_binding"}]:
		simulation.research.load_state(saved)
		check_equal(simulation.research.save_state()["levels"].keys().filter(
				func(id: String) -> bool: return id != "gluon_binding"),
				[String(GENERATOR), String(ASSEMBLER)], "only the unlocks of %s" % saved)
	simulation.research.load_state({"levels": {"quark_clusters": 1}})
	check_equal(simulation.research.level_of(&"quark_flow"), 0, "no free upgrades")


## The box is next to the tubes, and comes after them.
func test_the_box_is_in_logistics() -> void:
	var simulation: Simulation = Simulation.new(CONFIG, SEED)
	check(not simulation.is_category_unlocked(&"logistics"), "hidden in a new game")
	learn(simulation, LOGISTICS, 1)
	check(simulation.is_category_unlocked(&"logistics"), "there with the tubes")
	check(_visible_ids(simulation, &"logistics").is_empty(), "but without the box")
	learn(simulation, STORAGE, 1)
	check_equal(_visible_ids(simulation, &"logistics"), [STORAGE] as Array[StringName], "now with it")
	check(not _visible_ids(simulation).has(STORAGE), "and not in facilities")


## The box did not always need Logistics. Whoever has it can still build it, but
## gets no free tubes.
func test_a_box_from_older_saves() -> void:
	var simulation: Simulation = _with_storage()
	check_equal(simulation.research.level_of(LOGISTICS), 0, "no logistics")
	check(not simulation.tubes_unlocked, "no tubes")
	check(simulation.is_category_unlocked(&"logistics"), "the category is there")
	var place: Footprint = BuildRules.find_place(
			definition_of(CONFIG, STORAGE), simulation.footprints(), simulation.grid)
	check_equal(simulation.build(STORAGE, place.cell, place.turns, BuildRules.NO_ALIEN),
			BuildRules.Result.OK, "one more")
	simulation.research.load_state({"active": String(STORAGE), "ticks_left": 20})
	run_seconds(simulation, 1.0)
	check_equal(simulation.research.level_of(STORAGE), 1, "one in progress finishes")


func _visible_ids(
		simulation: Simulation, category_id: StringName = &"facilities"
) -> Array[StringName]:
	var ids: Array[StringName] = []
	for offer: ShopOfferDef in simulation.visible_offers(category_id):
		ids.append(offer.machine.id)
	return ids


func _rich_simulation() -> Simulation:
	var simulation: Simulation = empty_simulation()
	simulation.wallet.earn(BigNumber.from_float(1.0e6))
	return simulation


func _with_storage() -> Simulation:
	var simulation: Simulation = _rich_simulation()
	simulation.research.load_state({"levels": {String(STORAGE): 1}})
	simulation.build(STORAGE, Vector2i(1, 1), 0, ALIEN)
	return simulation


func _contents(simulation: Simulation) -> Inventory:
	return (simulation.find_machine(&"storage_tier_1_1") as StorageSim).contents


func _filled_slot(simulation: Simulation) -> InventorySlot:
	simulation.inventory.add(&"neutron", 12)
	return simulation.inventory.slot(0)


func _research(simulation: Simulation, node_id: StringName) -> void:
	simulation.research.start(node_id)
	run_seconds(simulation, CONFIG.research.find_node(node_id).seconds)
