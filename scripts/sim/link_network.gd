class_name LinkNetwork
extends RefCounted
## Every tube between machines, and the rules to connect and remove them.

signal link_added(link: LinkSim)
signal link_removed(link: LinkSim)
## Its items would not fit anywhere, so it stays.
signal removal_refused(link: LinkSim)
## A removed tube left this many items in the inventory.
signal items_returned(link: LinkSim, item_id: StringName, count: int)

enum Result {
	OK, LOCKED, NO_PORT, SAME_MACHINE, BOTH_INPUTS, BOTH_OUTPUTS, WRONG_ITEM, OUTPUT_FULL,
	INPUT_FULL,
}

## Whether machines can be linked. Research turns this on.
var is_unlocked: bool = false
var _config: GameConfig
var _inventory: Inventory
var _links: Array[LinkSim] = []
## Counts deliveries and departures, so that tubes can take turns.
var _turn: int = 0


func _init(config: GameConfig, inventory: Inventory) -> void:
	_config = config
	_inventory = inventory


## Tubes that share a machine take turns, so all of them get the same.
func tick() -> void:
	for link: LinkSim in _links:
		link.advance()
	_deliver_in_turns()
	_send_in_turns()
	for link: LinkSim in _links:
		link.update_blocked()


func links() -> Array[LinkSim]:
	return _links.duplicate()


## The tubes at one port of a machine.
func links_at(machine: SimMachine, port: PortDef) -> Array[LinkSim]:
	return _links.filter(func(link: LinkSim) -> bool:
		return (link.from == machine and link.from_port == port) \
				or (link.to == machine and link.to_port == port))


## The tubes that collect an item from a machine, or anything if it is empty.
func output_links(machine: SimMachine, item_id: StringName = &"") -> Array[LinkSim]:
	return _links.filter(func(link: LinkSim) -> bool:
		return link.from == machine and (item_id.is_empty() or link.from_port.accepts(item_id)))


## Whether a new item of this machine leaves through a tube instead of staying.
func takes_from(machine: SimMachine, item_id: StringName) -> bool:
	return output_links(machine, item_id).any(func(link: LinkSim) -> bool:
		return not link.is_stuck())


## Whether a tube can start at this port.
func check_port(machine: SimMachine, port_id: StringName) -> Result:
	if not is_unlocked:
		return Result.LOCKED
	var port: PortDef = _port(machine, port_id)
	if port == null:
		return Result.NO_PORT
	if links_at(machine, port).size() >= port.max_tubes:
		return Result.INPUT_FULL if port.is_input else Result.OUTPUT_FULL
	return Result.OK


## What add() would do. The two ends can come in any order.
func check(
		first: SimMachine, first_port_id: StringName,
		second: SimMachine, second_port_id: StringName
) -> Result:
	var first_port: PortDef = _port(first, first_port_id)
	var second_port: PortDef = _port(second, second_port_id)
	if not is_unlocked:
		return Result.LOCKED
	if first_port == null or second_port == null:
		return Result.NO_PORT
	if first == second:
		return Result.SAME_MACHINE
	if first_port.is_input == second_port.is_input:
		return Result.BOTH_INPUTS if first_port.is_input else Result.BOTH_OUTPUTS
	var output: PortDef = second_port if first_port.is_input else first_port
	var input: PortDef = first_port if first_port.is_input else second_port
	if LinkSim.shared_items(output, input, _config).is_empty():
		return Result.WRONG_ITEM
	var first_result: Result = check_port(first, first_port_id)
	return first_result if first_result != Result.OK else check_port(second, second_port_id)


## Connects two ports. Items always go from the output to the input. Returns null
## if that is not allowed.
func add(
		first: SimMachine, first_port_id: StringName,
		second: SimMachine, second_port_id: StringName
) -> LinkSim:
	if check(first, first_port_id, second, second_port_id) != Result.OK:
		return null
	var first_port: PortDef = _port(first, first_port_id)
	var second_port: PortDef = _port(second, second_port_id)
	var link: LinkSim
	if first_port.is_input:
		link = LinkSim.new(second, second_port, first, first_port, _config)
	else:
		link = LinkSim.new(first, first_port, second, second_port, _config)
	_links.append(link)
	link_added.emit(link)
	return link


## Whether everything inside a tube would fit somewhere.
func can_remove(link: LinkSim) -> bool:
	if not _links.has(link):
		return false
	var copies: Array[ItemContainer] = []
	for place: ItemContainer in _places_for(link):
		copies.append(place.copy())
	return not ItemContainer.hand_out(link.item_ids(), copies).has(-1)


## Removes a tube. What is inside goes to the target, or back to the source, or to
## the inventory. If something fits nowhere, nothing changes and it returns false.
func remove(link: LinkSim) -> bool:
	if not _links.has(link):
		return false
	if not can_remove(link):
		removal_refused.emit(link)
		return false
	var items: Array[StringName] = link.item_ids()
	link.clear()
	_links.erase(link)
	var chosen: Array[int] = ItemContainer.hand_out(items, _places_for(link))
	link_removed.emit(link)
	var returned: Dictionary[StringName, int] = {}
	for i: int in items.size():
		if chosen[i] == 2:
			returned[items[i]] = returned.get(items[i], 0) + 1
	for item_id: StringName in returned:
		items_returned.emit(link, item_id, returned[item_id])
	return true


func save_state() -> Array[Dictionary]:
	var data: Array[Dictionary] = []
	for link: LinkSim in _links:
		data.append(link.save_state())
	return data


## Call it after the machines and the inventory were loaded. Older saves may have
## more tubes at a port than new ones can get; they stay.
func load_state(data: Array[Dictionary], machines: Array[SimMachine]) -> void:
	for entry: Dictionary in data:
		var from: SimMachine = _find(machines, SaveReader.get_text(entry, "from"))
		var to: SimMachine = _find(machines, SaveReader.get_text(entry, "to"))
		var item_id: StringName = StringName(SaveReader.get_text(entry, "item"))
		var from_port: PortDef = _saved_port(from, entry, "from_port", item_id, false)
		var to_port: PortDef = _saved_port(to, entry, "to_port", item_id, true)
		if from_port == null or to_port == null or from == to \
				or LinkSim.shared_items(from_port, to_port, _config).is_empty():
			continue
		var link: LinkSim = LinkSim.new(from, from_port, to, to_port, _config)
		link.load_state(entry)
		_turn = maxi(_turn, maxi(link.delivery_turn, link.send_turn))
		if not SaveReader.get_bool(entry, "closed") or not _empty_closed(link):
			_links.append(link)


## Tubes removed in older versions stayed until they were empty. False if
## something in it still has no place, and then it stays as a normal tube.
func _empty_closed(link: LinkSim) -> bool:
	var items: Array[StringName] = link.item_ids()
	var left: int = ItemContainer.hand_out(items, _places_for(link)).count(-1)
	link.keep_last(left)
	return left == 0


func _deliver_in_turns() -> void:
	var waiting: Array[LinkSim] = _links.duplicate()
	waiting.sort_custom(func(a: LinkSim, b: LinkSim) -> bool:
		return a.delivery_turn < b.delivery_turn)
	while not waiting.is_empty():
		waiting = waiting.filter(func(link: LinkSim) -> bool:
			if not link.deliver():
				return false
			_turn += 1
			link.delivery_turn = _turn
			return true)


func _send_in_turns() -> void:
	var waiting: Array[LinkSim] = _links.duplicate()
	waiting.sort_custom(func(a: LinkSim, b: LinkSim) -> bool:
		return a.send_turn < b.send_turn)
	while not waiting.is_empty():
		waiting = waiting.filter(func(link: LinkSim) -> bool:
			if not link.send():
				return false
			_turn += 1
			link.send_turn = _turn
			return true)


## Where the items of a removed tube may go, best first.
func _places_for(link: LinkSim) -> Array[ItemContainer]:
	return [link.to.tube_target(), link.from.tube_source(), _inventory]


func _port(machine: SimMachine, port_id: StringName) -> PortDef:
	return null if machine == null else machine.footprint.definition.find_port(port_id)


## The saved port, or the one that took the item before ports had names.
func _saved_port(
		machine: SimMachine, entry: Dictionary, key: String, item_id: StringName, is_input: bool
) -> PortDef:
	if machine == null:
		return null
	if entry.has(key):
		var port: PortDef = _port(machine, StringName(SaveReader.get_text(entry, key)))
		return port if port != null and port.is_input == is_input else null
	if _config.find_item(item_id) == null:
		return null
	for port: PortDef in machine.footprint.definition.ports:
		if port.is_input == is_input and port.accepts(item_id):
			return port
	return null


func _find(machines: Array[SimMachine], instance_id: String) -> SimMachine:
	for machine: SimMachine in machines:
		if machine.instance_id == StringName(instance_id):
			return machine
	return null
