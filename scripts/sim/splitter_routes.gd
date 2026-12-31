class_name SplitterRoutes
## Works out what Splitters can pass on, also through others behind them.


## Tells every Splitter what its outputs take now. They never form a loop, so it
## always ends.
static func update(splitters: Array[SplitterSim], links: Array[LinkSim]) -> void:
	if splitters.is_empty():
		return
	var on_the_way: Dictionary[ItemContainer, Dictionary] = {}
	for link: LinkSim in links:
		var target: ItemContainer = link.to.tube_target()
		var counts: Dictionary = on_the_way.get_or_add(target, {})
		for item_id: StringName in link.item_ids():
			counts[item_id] = counts.get(item_id, 0) + 1
	var done: Array[SplitterSim] = []
	for splitter: SplitterSim in splitters:
		_update_one(splitter, links, on_the_way, done)


## Whether items that leave one Splitter can get to another without passing any
## other machine.
static func leads_to(from: SplitterSim, to: SplitterSim, links: Array[LinkSim]) -> bool:
	return from == to or links.any(func(link: LinkSim) -> bool:
		return link.from == from and link.to is SplitterSim \
				and leads_to(link.to as SplitterSim, to, links))


## The other machines that get items from this tube, if it leads to a Splitter.
static func machines_after(link: LinkSim, links: Array[LinkSim]) -> Array[SimMachine]:
	var found: Array[SimMachine] = []
	if not link.to is SplitterSim:
		return found
	for next: LinkSim in links:
		if next.from != link.to:
			continue
		var after: Array[SimMachine] = machines_after(next, links)
		if not next.to is SplitterSim:
			after = [next.to]
		for machine: SimMachine in after:
			if not found.has(machine):
				found.append(machine)
	return found


static func _update_one(
		splitter: SplitterSim, links: Array[LinkSim],
		on_the_way: Dictionary[ItemContainer, Dictionary], done: Array[SplitterSim]
) -> void:
	if done.has(splitter):
		return
	done.append(splitter)
	var routes: Dictionary[StringName, Array] = {}
	var room_after: Dictionary[StringName, int] = {}
	for link: LinkSim in links:
		if link.from != splitter:
			continue
		if link.to is SplitterSim:
			_update_one(link.to as SplitterSim, links, on_the_way, done)
		var target: ItemContainer = link.to.tube_target()
		var taken: Array[StringName] = []
		for item: ItemDef in link.carried:
			if not splitter.is_allowed(link.from_port.id, item.id) or not target.accepts(item.id):
				continue
			taken.append(item.id)
			var room: int = target.room_ahead(item.id) - on_the_way[target].get(item.id, 0)
			room_after[item.id] = room_after.get(item.id, 0) + maxi(0, room)
		routes[link.from_port.id] = taken
	splitter.set_routes(routes, room_after)
