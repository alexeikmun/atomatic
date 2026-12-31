class_name SplitterSim
extends SimMachine
## Shares the items of one tube between its outputs. The tubes take turns on
## their own; this only knows what may leave through each output.

signal filters_changed
signal item_sent(port_id: StringName)

var definition: SplitterDef
var contents: SplitterBuffer
## Whether outputs can be limited to some items. Research turns this on.
var has_filters: bool = false
## The chosen items of each output. Without any, everything may pass.
var _filters: Dictionary[StringName, Array] = {}
## What each connected output takes now, also after the next Splitters.
var _routes: Dictionary[StringName, Array] = {}


func _init(new_definition: SplitterDef, ticks_per_second: int) -> void:
	super(new_definition, ticks_per_second)
	definition = new_definition
	contents = SplitterBuffer.new(definition.places)


func apply_research(research: ResearchSim) -> void:
	has_filters = research.bonus(machine_id, ResearchEffectDef.Kind.SPLITTER_FILTERS) > 0


func input_port() -> PortDef:
	return definition.ports.filter(func(port: PortDef) -> bool: return port.is_input)[0]


func output_ports() -> Array[PortDef]:
	return definition.ports.filter(func(port: PortDef) -> bool: return not port.is_input)


## The chosen items of an output. Empty for any.
func filter_of(port_id: StringName) -> Array[StringName]:
	var chosen: Array[StringName] = []
	chosen.assign(_filters.get(port_id, []))
	return chosen


## No items means any. Returns false if the research is missing.
func set_filter(port_id: StringName, item_ids: Array[StringName]) -> bool:
	var port: PortDef = definition.find_port(port_id)
	if not has_filters or port == null or port.is_input:
		return false
	if item_ids.is_empty():
		_filters.erase(port_id)
	else:
		_filters[port_id] = item_ids.duplicate()
	filters_changed.emit()
	return true


func is_allowed(port_id: StringName, item_id: StringName) -> bool:
	return not _filters.has(port_id) or _filters[port_id].has(item_id)


## SplitterRoutes calls it whenever this may be different.
func set_routes(
		routes: Dictionary[StringName, Array], room_after: Dictionary[StringName, int]
) -> void:
	_routes = routes
	var accepted: Array[StringName] = []
	for port_id: StringName in routes:
		for item_id: StringName in routes[port_id]:
			if not accepted.has(item_id):
				accepted.append(item_id)
	contents.set_accepted(accepted, room_after)


func sends(port: PortDef, item_id: StringName) -> bool:
	return _routes.has(port.id) and _routes[port.id].has(item_id)


func on_sent(port: PortDef) -> void:
	item_sent.emit(port.id)


func tube_target() -> ItemContainer:
	return contents


func tube_source() -> ItemContainer:
	return contents


func save_state() -> Dictionary:
	var filters: Dictionary = {}
	for port_id: StringName in _filters:
		filters[String(port_id)] = _filters[port_id].map(
				func(item_id: StringName) -> String: return String(item_id))
	return {"items": contents.save_state(), "filters": filters}


func load_state(data: Dictionary, config: GameConfig) -> void:
	contents.load_state(SaveReader.get_texts(data, "items"), config)
	_filters.clear()
	var filters: Dictionary = SaveReader.get_dictionary(data, "filters")
	for port: PortDef in output_ports():
		var chosen: Array[StringName] = []
		for item_id: String in SaveReader.get_texts(filters, String(port.id)):
			if config.find_item(StringName(item_id)) != null:
				chosen.append(StringName(item_id))
		if not chosen.is_empty():
			_filters[port.id] = chosen
	filters_changed.emit()
