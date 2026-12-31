extends TestCase


func test_ids_are_set_and_unique() -> void:
	var groups: Dictionary[String, Array] = {"items": [], "goals": [], "instances": [], "machines": [], "categories": [], "research": [], "tabs": [], "zones": []}
	for item: ItemDef in CONFIG.items:
		groups["items"].append(item.id)
	for goal: GoalDef in CONFIG.goals:
		groups["goals"].append(goal.id)
	for placement: MachinePlacementDef in CONFIG.layout.placements:
		groups["instances"].append(placement.instance_id)
		groups["machines"].append(placement.machine.id)
	for offer: ShopOfferDef in CONFIG.layout.offers:
		groups["machines"].append(offer.machine.id)
	for machine: MachineDef in CONFIG.locked_machines:
		groups["machines"].append(machine.id)
	for category: BuildCategoryDef in CONFIG.build_categories:
		groups["categories"].append(category.id)
	for node: ResearchNodeDef in CONFIG.research.nodes:
		groups["research"].append(node.id)
	for tab: ResearchTabDef in CONFIG.research.tabs:
		groups["tabs"].append(tab.id)
	for zone: SpaceZoneDef in CONFIG.space.zones:
		groups["zones"].append(zone.id)
	for item: ItemDef in CONFIG.trader.offer_items:
		check(item.is_sellable and item == CONFIG.find_item(item.id), "%s can be offered" % item.id)
	for group: String in groups:
		var seen: Dictionary[StringName, bool] = {}
		for id: StringName in groups[group]:
			check(id != &"" and not seen.has(id), "%s: '%s' is empty or repeated" % [group, id])
			seen[id] = true


func test_fixed_machines_fit_in_the_room() -> void:
	var simulation: Simulation = empty_simulation()
	check_equal(simulation.machines().size(), CONFIG.layout.placements.size(), "all are there")
	for machine: SimMachine in simulation.machines():
		check(machine.is_fixed, "%s is fixed" % machine.instance_id)
		check_equal(BuildRules.check_place(machine.footprint, simulation.footprints(machine),
				simulation.grid, ALIEN, CONFIG.layout.alien_radius), BuildRules.Result.OK,
				"%s stands well" % machine.instance_id)


func test_every_place_of_use_in_a_scene_is_in_the_data() -> void:
	var room: ShipRoom = (load("res://scenes/ship/ship_room.tscn") as PackedScene) \
			.instantiate() as ShipRoom
	for offer: ShopOfferDef in CONFIG.layout.offers:
		var definition: MachineDef = offer.machine
		check(definition.icon != null, "icon")
		var view: Node = room.machine_scenes[definition.id].instantiate()
		var middle: Vector2 = Vector2(definition.footprint_size) * 0.5
		for node: Node in view.find_children("*", "Interactable", true, false):
			var used: Interactable = node as Interactable
			check_equal(used.is_remote, definition.access_cells.is_empty(),
					"%s needs a place to stand, or none" % definition.id)
			if used.is_remote:
				continue
			var spot: Vector3 = used.position + used.standing_offset
			# On the line between two cells, both count.
			for side: float in [-0.1, 0.1]:
				var cell: Vector2i = Vector2i((middle \
						+ Vector2(spot.x + side, spot.z) / CONFIG.layout.cell_size).floor())
				check(definition.access_cells.has(cell), "%s is used from %s" % [definition.id, cell])
		view.free()
	room.free()


func test_every_port_is_in_the_data_and_in_a_scene() -> void:
	var room: ShipRoom = (load("res://scenes/ship/ship_room.tscn") as PackedScene) \
			.instantiate() as ShipRoom
	for offer: ShopOfferDef in CONFIG.layout.offers:
		var definition: MachineDef = offer.machine
		var view: Node = room.machine_scenes[definition.id].instantiate()
		var shown: Array[StringName] = []
		for node: Node in view.find_children("*", "TubePort", true, false):
			var port: TubePort = node as TubePort
			shown.append(port.port_id)
			var port_def: PortDef = definition.find_port(port.port_id)
			check(port_def != null and port_def.is_input == port.is_input,
					"%s: %s has the right shape" % [definition.id, port.port_id])
		for port_def: PortDef in definition.ports:
			check_equal(shown.count(port_def.id), 1, "%s: %s is there" % [definition.id, port_def.id])
			check(port_def.max_tubes > 0, "%s: %s takes tubes" % [definition.id, port_def.id])
			for item: ItemDef in port_def.items:
				check(item == CONFIG.find_item(item.id), "%s uses the listed item" % port_def.id)
		view.free()
	room.free()


func test_needed_research_exists() -> void:
	for offer: ShopOfferDef in CONFIG.layout.offers:
		var needed: StringName = offer.machine.needed_research
		check(needed.is_empty() or CONFIG.research.find_node(needed).is_known,
				"%s can be unlocked" % offer.machine.id)


func test_shared_resources_are_linked_not_copied() -> void:
	var generator: GeneratorDef = definition_of(CONFIG, GENERATOR) as GeneratorDef
	check(generator.up_item == CONFIG.find_item(&"quark_up"), "generator uses the listed item")
	for recipe: RecipeDef in _recipes():
		check(recipe.output.item == CONFIG.find_item(recipe.output.item.id),
				"%s output uses the listed item" % recipe.id)


func test_every_text_key_has_english_text() -> void:
	var keys: Array[StringName] = []
	for item: ItemDef in CONFIG.items:
		keys.append_array([item.name_key, item.symbol_key])
	for recipe: RecipeDef in _recipes():
		keys.append(recipe.name_key)
	for goal: GoalDef in CONFIG.goals:
		keys.append(goal.text_key)
	for placement: MachinePlacementDef in CONFIG.layout.placements:
		keys.append(placement.machine.name_key)
	for offer: ShopOfferDef in CONFIG.layout.offers:
		keys.append_array([offer.machine.name_key, offer.machine.description_key])
	for category: BuildCategoryDef in CONFIG.build_categories:
		keys.append(category.name_key)
	keys.append_array([CONFIG.tube.name_key, CONFIG.tube.description_key])
	for tab: ResearchTabDef in CONFIG.research.tabs:
		keys.append(tab.name_key)
	for node: ResearchNodeDef in CONFIG.research.nodes:
		if node.is_known:
			keys.append_array([node.name_key, node.description_key])
		for effect: ResearchEffectDef in node.effects:
			keys.append(effect.label_key)
	for key: StringName in keys:
		check(key != &"" and TranslationServer.translate(key) != key, "no text for '%s'" % key)


func test_storages_cover_every_item() -> void:
	var generator: GeneratorSim = generator_of(new_simulation())
	for item: ItemDef in generator.output_items():
		check_equal(generator.storage.capacity(item.id), 10, "generator %s" % item.id)
	var assembler: AssemblerSim = assembler_of(new_simulation())
	for recipe: RecipeDef in _recipes():
		for input: ItemAmount in recipe.inputs:
			check_equal(assembler.inputs.capacity(input.item.id), 20, "input %s" % input.item.id)
	check_equal(assembler.tray.capacity(), 10, "tray")
	check(CONFIG.tube.items_per_second > 0.0 and CONFIG.tube.travel_time > 0.0, "tube speed")


func _recipes() -> Array[RecipeDef]:
	return (definition_of(CONFIG, ASSEMBLER) as AssemblerDef).recipes
