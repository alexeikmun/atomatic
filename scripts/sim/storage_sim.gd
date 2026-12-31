class_name StorageSim
extends SimMachine
## Keeps stacks of any item, in slots like those of the inventory. Tubes
## can bring and take anything, and the player can still use it by hand.

var definition: StorageDef
var contents: Inventory
var _items: Array[ItemDef] = []


func _init(new_definition: StorageDef, config: GameConfig) -> void:
	super(new_definition, config.ticks_per_second)
	definition = new_definition
	contents = Inventory.new(config, definition.slots)
	_items = config.items


func tube_inputs() -> Array[ItemDef]:
	return _items


func tube_target() -> ItemContainer:
	return contents


func tube_outputs() -> Array[ItemDef]:
	return _items


func tube_source() -> ItemContainer:
	return contents


func save_state() -> Dictionary:
	return {"slots": contents.save_state()}


func load_state(data: Dictionary, _config: GameConfig) -> void:
	contents.load_state(SaveReader.get_dictionaries(data, "slots"))
