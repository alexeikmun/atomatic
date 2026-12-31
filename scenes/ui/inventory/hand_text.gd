class_name HandText
## Texts about crafting by hand.


static func duration(seconds: float) -> String:
	var whole: int = ceili(seconds)
	if whole < 60:
		return _tr(&"SECONDS").format({"value": whole})
	@warning_ignore("integer_division")
	return _tr(&"MINUTES_SECONDS").format({"minutes": whole / 60, "seconds": whole % 60})


## Why a unit cannot be added, or empty.
static func reason(simulation: Simulation, recipe: RecipeDef, count: int) -> String:
	match simulation.hand.check(recipe.id, count):
		HandCrafter.Result.MISSING_INPUTS:
			return _tr(&"CRAFT_MISSING").format({"items": CraftText.item_amounts(
					simulation.hand.missing_inputs(recipe), simulation.config)})
		HandCrafter.Result.RESERVED:
			return _tr(&"HAND_RESERVED")
		HandCrafter.Result.QUEUE_FULL:
			return _tr(&"HAND_QUEUE_FULL")
		HandCrafter.Result.NOT_BY_HAND:
			return _tr(&"HAND_NEEDS_MACHINE")
	return ""


## What the player can do to make room for a finished item.
static func full_advice(simulation: Simulation) -> String:
	for item_id: StringName in simulation.inventory.item_ids():
		if simulation.config.find_item(item_id).is_sellable():
			return _tr(&"HAND_FULL_SELL")
	for machine: SimMachine in simulation.machines():
		if machine is AssemblerSim:
			return _tr(&"HAND_FULL_DEPOSIT")
	return _tr(&"HAND_FULL_DISCARD")


static func ran_out(missing: Dictionary[StringName, int], config: GameConfig) -> String:
	return _tr(&"HAND_RAN_OUT").format({"items": CraftText.item_amounts(missing, config)})


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
