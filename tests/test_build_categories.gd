extends TestCase


func test_every_machine_for_sale_is_listed_once() -> void:
	var listed: Array[ShopOfferDef] = []
	for category: BuildCategoryDef in CONFIG.used_build_categories():
		check(category.icon != null, "%s has an icon" % category.id)
		listed.append_array(CONFIG.offers_in(category.id))
	check_equal(listed, CONFIG.layout.offers, "listed machines")


func test_empty_categories_are_hidden_and_the_rest_are_in_order() -> void:
	var config: GameConfig = editable_config()
	for entry: Array in [[&"last", 90], [&"empty", 5], [&"first", 1]]:
		var category: BuildCategoryDef = BuildCategoryDef.new()
		category.id = entry[0]
		category.order = entry[1]
		config.build_categories.append(category)
	config.layout.offers[0].machine.category_id = &"last"
	config.layout.offers.append(_offer(&"first"))
	check_equal(config.used_build_categories().map(
			func(category: BuildCategoryDef) -> StringName: return category.id),
			[&"first", &"facilities", &"logistics", &"last"], "visible categories")
	check(config.offers_in(&"empty").is_empty(), "nothing in the empty one")
	config.locked_machines.append(_offer(&"empty").machine)
	check_equal(config.used_build_categories().size(), 5, "a locked machine is something to show")
	check_equal(config.offers_in(&"last").size(), 1, "a machine moves by changing its ID")


func test_machines_say_what_goes_in_and_out() -> void:
	var generator: MachineDef = definition_of(CONFIG, GENERATOR)
	var assembler: MachineDef = definition_of(CONFIG, ASSEMBLER)
	check_equal(_ids(generator.consumed_items()), [], "a generator needs nothing")
	check_equal(_ids(generator.produced_items()), [&"quark_up", &"quark_down"], "makes quarks")
	check_equal(_ids(assembler.consumed_items()), [&"quark_up", &"quark_down"], "each input once")
	check_equal(_ids(assembler.produced_items()), [&"proton", &"neutron"], "one per recipe")
	check_equal(generator.consumed_count(), 0, "a generator needs no items")
	for recipe: RecipeDef in (assembler as AssemblerDef).recipes:
		var sum: int = 0
		for input: ItemAmount in recipe.inputs:
			sum += input.count
		check_equal(assembler.consumed_count(), sum, "items for one %s" % recipe.id)


func test_locked_machines_cannot_be_bought() -> void:
	var config: GameConfig = editable_config()
	config.starting_coins = 1.0e9
	var hinted: MachineDef = _offer(&"facilities").machine
	hinted.id = &"hinted"
	config.locked_machines.append(hinted)
	var simulation: Simulation = empty_simulation(config)
	for machine: MachineDef in config.locked_machines:
		check(config.find_offer(machine.id) == null, "%s is not for sale" % machine.id)
		check_equal(simulation.build(machine.id, Vector2i(1, 1), 0, ALIEN),
				BuildRules.Result.UNKNOWN_MACHINE, "%s cannot be built" % machine.id)


func _offer(category_id: StringName) -> ShopOfferDef:
	var offer: ShopOfferDef = ShopOfferDef.new()
	offer.machine = MachineDef.new()
	offer.machine.category_id = category_id
	return offer


func _ids(items: Array[ItemDef]) -> Array:
	return items.map(func(item: ItemDef) -> StringName: return item.id)
