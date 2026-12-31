class_name TubeText
## What the game says about tubes and their ports.

const _REASONS: Dictionary[LinkNetwork.Result, StringName] = {
	LinkNetwork.Result.LOCKED: &"TUBE_LOCKED",
	LinkNetwork.Result.NO_PORT: &"TUBE_NO_PORT",
	LinkNetwork.Result.SAME_MACHINE: &"TUBE_SAME_MACHINE",
	LinkNetwork.Result.BOTH_INPUTS: &"TUBE_BOTH_INPUTS",
	LinkNetwork.Result.BOTH_OUTPUTS: &"TUBE_BOTH_OUTPUTS",
	LinkNetwork.Result.WRONG_ITEM: &"TUBE_WRONG_ITEM",
	LinkNetwork.Result.OUTPUT_FULL: &"TUBE_OUTPUT_FULL",
	LinkNetwork.Result.INPUT_FULL: &"TUBE_INPUT_FULL",
	LinkNetwork.Result.LOOP: &"TUBE_LOOP",
}


## Why two ports cannot be connected. Empty if they can.
static func refusal(result: LinkNetwork.Result) -> String:
	return "" if result == LinkNetwork.Result.OK else _tr(_REASONS[result])


static func port(definition: PortDef) -> String:
	return _tr(&"TUBE_PORT_IN" if definition.is_input else &"TUBE_PORT_OUT").format(
			{"items": names(definition.items)})


## What is inside, or what could be if it is empty.
static func cargo(link: LinkSim, config: GameConfig) -> String:
	var inside: Array[StringName] = link.item_ids()
	var items: Array[ItemDef] = link.carried.filter(func(item: ItemDef) -> bool:
		return inside.has(item.id))
	if not items.is_empty():
		return names(items)
	var is_anything: bool = link.carried.size() == config.items.size()
	return names([] as Array[ItemDef] if is_anything else link.carried)


## None means anything.
static func names(items: Array[ItemDef]) -> String:
	if items.is_empty():
		return _tr(&"TUBE_ANYTHING")
	return ", ".join(items.map(func(item: ItemDef) -> String: return _tr(item.name_key)))


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
