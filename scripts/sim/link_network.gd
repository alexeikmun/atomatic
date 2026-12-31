class_name LinkNetwork
extends RefCounted
## Every tube between machines, and the rules to connect and remove them.

signal link_added(link: LinkSim)
signal link_removed(link: LinkSim)
## Its items would not fit anywhere, so it stays.
signal removal_refused(link: LinkSim)
## A removed tube left this many items in the inventory.
signal items_returned(link: LinkSim, item_id: StringName, count: int)
## No output of this Splitter takes these items any more, or it was removed, so
## they went to the inventory. Of several Splitters, it is the first.
signal strays_returned(splitter: SplitterSim, counts: Dictionary[StringName, int])

enum Result {
	OK, LOCKED, NO_PORT, SAME_MACHINE, BOTH_INPUTS, BOTH_OUTPUTS, WRONG_ITEM, OUTPUT_FULL,
	INPUT_FULL, LOOP,
}

## Whether machines can be linked. Research turns this on.
var is_unlocked: bool = false
var _config: GameConfig
var _inventory: Inventory
var _links: Array[LinkSim] = []
var _splitters: Array[SplitterSim] = []
## Counts deliveries and departures, so that tubes can take turns.
var _turn: int = 0


func _init(config: GameConfig, inventory: Inventory) -> void:
	_config = config
	_inventory = inventory


## Tubes that share a machine take turns, so all of them get the same.
func tick() -> void:
	for link: LinkSim in _links:
		link.advance()
	SplitterRoutes.update(_splitters, _links)
	_collect_strays()
	_deliver_in_turns()
	SplitterRoutes.update(_splitters, _links)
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
	if not links_at(machine, port).is_empty():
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
	var from: SimMachine = second if first_port.is_input else first
	var to: SimMachine = first if first_port.is_input else second
	if _makes_loop(from, to):
		return Result.LOOP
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
	_update_routes()
	link_added.emit(link)
	return link


func add_splitter(splitter: SplitterSim) -> void:
	_splitters.append(splitter)


## The tube that comes into a Splitter, or null.
func input_of(splitter: SplitterSim) -> LinkSim:
	var found: Array[LinkSim] = links_at(splitter, splitter.input_port())
	return null if found.is_empty() else found[0]


## Whether a Splitter can be put into this tube.
func can_insert(link: LinkSim, splitter: SplitterSim = null) -> bool:
	return is_unlocked and _links.has(link) and (splitter == null
			or (input_of(splitter) == null and output_links(splitter).is_empty()))


## Puts a Splitter without tubes into one. The items inside stay where they are.
func insert(link: LinkSim, splitter: SplitterSim, output_id: StringName) -> bool:
	var output: PortDef = _port(splitter, output_id)
	if not can_insert(link, splitter) or output == null or output.is_input:
		return false
	var parts: Array[LinkSim] = LinkSim.split(
			link, splitter, output, _share_before(link.from, splitter, link.to), _config)
	link.clear()
	_replace([link], parts)
	return true


## Takes a Splitter away with its tubes. With only one output, a tube takes its
## place. Otherwise its items go back to the source or to the inventory, and those
## that already left it go on. If something fits nowhere, nothing changes.
func remove_splitter(splitter: SplitterSim) -> bool:
	if not _splitters.has(splitter):
		return false
	var input: LinkSim = input_of(splitter)
	var outputs: Array[LinkSim] = output_links(splitter)
	var direct: LinkSim = _direct_link(input, splitter, outputs)
	var back: Array[ItemContainer] = [_inventory]
	if input != null:
		back.push_front(input.from.tube_source())
	var items: Array[StringName] = []
	var places: Array[Array] = []
	var inside: Array[StringName] = splitter.contents.all_items()
	if input != null:
		inside.append_array(input.item_ids())
	for item_id: StringName in inside:
		if direct == null or not direct.carries(item_id):
			items.append(item_id)
			places.append(back)
	if direct == null:
		for link: LinkSim in outputs:
			for item_id: StringName in link.item_ids():
				items.append(item_id)
				places.append([link.to.tube_target()] + back)
	if not ItemContainer.can_hand_out(items, places):
		return false
	var old: Array[LinkSim] = outputs.duplicate()
	if input != null:
		old.push_front(input)
	for link: LinkSim in old:
		link.clear()
	splitter.contents.clear()
	_splitters.erase(splitter)
	var chosen: Array[int] = ItemContainer.hand_out_each(items, places)
	var new: Array[LinkSim] = []
	if direct != null:
		new.append(direct)
	_replace(old, new)
	var returned: Dictionary[StringName, int] = {}
	for i: int in items.size():
		if places[i][chosen[i]] == _inventory:
			returned[items[i]] = returned.get(items[i], 0) + 1
	if not returned.is_empty():
		strays_returned.emit(splitter, returned)
	return true


## Whether a machine has tubes at its outputs, but nothing can leave through any.
func is_all_blocked(machine: SimMachine) -> bool:
	var outputs: Array[LinkSim] = output_links(machine)
	return not outputs.is_empty() and outputs.all(func(link: LinkSim) -> bool:
		return link.is_blocked)


## Whether one output of a machine reaches two others through Splitters.
func feeds_two_machines() -> bool:
	return _links.any(func(link: LinkSim) -> bool:
		var fed: Array[SimMachine] = SplitterRoutes.machines_after(link, _links)
		fed.erase(link.from)
		return not link.from is SplitterSim and fed.size() >= 2)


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
	_update_routes()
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


## Call it after the machines and the inventory were loaded. In older saves, ports
## could have several tubes. Only the first stays, and the others are emptied.
func load_state(data: Array[Dictionary], machines: Array[SimMachine]) -> void:
	for entry: Dictionary in data:
		var from: SimMachine = _find(machines, SaveReader.get_text(entry, "from"))
		var to: SimMachine = _find(machines, SaveReader.get_text(entry, "to"))
		var item_id: StringName = StringName(SaveReader.get_text(entry, "item"))
		var from_port: PortDef = _saved_port(from, entry, "from_port", item_id, false)
		var to_port: PortDef = _saved_port(to, entry, "to_port", item_id, true)
		if from_port == null or to_port == null or from == to \
				or LinkSim.shared_items(from_port, to_port, _config).is_empty() \
				or _makes_loop(from, to):
			continue
		var link: LinkSim = LinkSim.new(from, from_port, to, to_port, _config)
		link.load_state(entry)
		_turn = maxi(_turn, maxi(link.delivery_turn, link.send_turn))
		var is_extra: bool = SaveReader.get_bool(entry, "closed") \
				or not links_at(from, from_port).is_empty() or not links_at(to, to_port).is_empty()
		if not is_extra or not _empty_out(link):
			_links.append(link)
	_update_routes()


## For tubes in older saves that are not allowed any more, or that were waiting to
## be empty. False if something in it has no place, and then it stays as it is.
func _empty_out(link: LinkSim) -> bool:
	var items: Array[StringName] = link.item_ids()
	var left: int = ItemContainer.hand_out(items, _places_for(link)).count(-1)
	link.keep_last(left)
	return left == 0


func _update_routes() -> void:
	SplitterRoutes.update(_splitters, _links)


## Items that no output takes any more leave the tubes at once, so the others can
## go on. They wait in the Splitter until they fit in the inventory.
func _collect_strays() -> void:
	for link: LinkSim in _links:
		if link.to is SplitterSim:
			(link.to as SplitterSim).contents.hold(link.take_strays())
	var first: SplitterSim = null
	var returned: Dictionary[StringName, int] = {}
	for splitter: SplitterSim in _splitters:
		for item_id: StringName in splitter.contents.stray_ids():
			var moved: int = ItemContainer.move(splitter.contents, _inventory, item_id)
			if moved > 0:
				returned[item_id] = returned.get(item_id, 0) + moved
				first = splitter if first == null else first
	if first != null:
		strays_returned.emit(first, returned)


## Whether this tube would close a loop made only of Splitters.
func _makes_loop(from: SimMachine, to: SimMachine) -> bool:
	return from is SplitterSim and to is SplitterSim \
			and SplitterRoutes.leads_to(to as SplitterSim, from as SplitterSim, _links)


## New tubes take the place of old ones, which are empty.
func _replace(old: Array[LinkSim], new: Array[LinkSim]) -> void:
	for link: LinkSim in old:
		_links.erase(link)
	_links.append_array(new)
	_update_routes()
	for link: LinkSim in old:
		link_removed.emit(link)
	for link: LinkSim in new:
		link_added.emit(link)


## What replaces a Splitter with one output, already with the items it can carry.
## Null if the two machines cannot be connected.
func _direct_link(input: LinkSim, splitter: SplitterSim, outputs: Array[LinkSim]) -> LinkSim:
	if input == null or outputs.size() != 1 or input.from == outputs[0].to \
			or LinkSim.shared_items(input.from_port, outputs[0].to_port, _config).is_empty():
		return null
	return LinkSim.join(input, splitter.contents.all_items(), outputs[0],
			_share_before(input.from, splitter, outputs[0].to), _config)


## How far along the way between two machines a third one stands, from 0 to 1.
func _share_before(from: SimMachine, middle: SimMachine, to: SimMachine) -> float:
	var before: float = from.footprint.center().distance_to(middle.footprint.center())
	var after: float = middle.footprint.center().distance_to(to.footprint.center())
	return before / (before + after)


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
