class_name CraftText
## Says why an assembler cannot craft, for its panel and for the machine itself.


## Empty if nothing stops it.
static func stop_text(
		result: AssemblerSim.CraftResult, missing: Dictionary[StringName, int],
		config: GameConfig
) -> String:
	match result:
		AssemblerSim.CraftResult.TRAY_FULL:
			return _tr(&"STATUS_OUTPUT_FULL")
		AssemblerSim.CraftResult.MISSING_INPUTS:
			var names: PackedStringArray = []
			for item_id: StringName in missing:
				names.append(_tr(config.find_item(item_id).name_key))
			return _tr(&"CRAFT_MISSING").format({"items": ", ".join(names)})
	return ""


## "2 Up quark, 1 Down quark"
static func item_amounts(amounts: Dictionary[StringName, int], config: GameConfig) -> String:
	var parts: PackedStringArray = []
	for item_id: StringName in amounts:
		parts.append(_tr(&"ITEM_AMOUNT").format({
			"count": amounts[item_id], "item": _tr(config.find_item(item_id).name_key)}))
	return ", ".join(parts)


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
