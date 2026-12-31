class_name LoadingBaySim
extends SimMachine
## Holds what the trader takes on his next visit. All items share the space.

var storage: ItemBuffer
var _items: Array[ItemDef]


## Only the given items can be put in.
func _init(definition: LoadingBayDef, items: Array[ItemDef], ticks_per_second: int) -> void:
	super(definition, ticks_per_second)
	_items = items
	storage = ItemBuffer.with_shared_limit(definition.capacity)
	storage.only_accept(items)


func apply_research(research: ResearchSim) -> void:
	storage.extra_capacity = research.bonus(machine_id, ResearchEffectDef.Kind.INPUT_CAPACITY)


func input_storage() -> ItemBuffer:
	return storage


func input_items() -> Array[ItemDef]:
	return _items


func save_state() -> Dictionary:
	return {"storage": storage.save_state()}


func load_state(data: Dictionary, config: GameConfig) -> void:
	storage.load_state(SaveReader.get_dictionary(data, "storage"), config)
