extends TestCase


func test_ids_are_set_and_unique() -> void:
	var groups: Dictionary[String, Array] = {"items": [], "goals": [], "instances": [], "slots": []}
	for item: ItemDef in CONFIG.items:
		groups["items"].append(item.id)
	for goal: GoalDef in CONFIG.goals:
		groups["goals"].append(goal.id)
	for placement: MachinePlacementDef in CONFIG.layout.placements:
		groups["instances"].append(placement.instance_id)
		groups["slots"].append(placement.slot_id)
	for offer: ShopOfferDef in CONFIG.layout.offers:
		groups["slots"].append_array(offer.slot_ids)
	for group: String in groups:
		var seen: Dictionary[StringName, bool] = {}
		for id: StringName in groups[group]:
			check(id != &"" and not seen.has(id), "%s: '%s' is empty or repeated" % [group, id])
			seen[id] = true


func test_shared_resources_are_linked_not_copied() -> void:
	var generator: GeneratorDef = CONFIG.layout.placements[0].machine as GeneratorDef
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
		keys.append(offer.machine.name_key)
	for key: StringName in keys:
		check(key != &"" and TranslationServer.translate(key) != key, "no text for '%s'" % key)


func _recipes() -> Array[RecipeDef]:
	return (CONFIG.layout.placements[1].machine as AssemblerDef).recipes
