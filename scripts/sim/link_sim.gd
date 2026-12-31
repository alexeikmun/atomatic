class_name LinkSim
extends RefCounted
## A tube from a machine's output to another machine's input. Items travel in a
## queue: if the first one finds no room, it waits at the end and the others stop
## behind it. Only another kind of item that does fit changes places with it, or
## one kind could stop all the others. LinkNetwork decides which tube goes first.

signal blocked_changed

## Absorbs float drift when fractions of an item add up to a whole one.
const _EPSILON: float = 1.0e-9
## Waiting for less than this is not worth telling.
const _BLOCKED_AFTER_SECONDS: float = 0.5
## How far back the shown rate looks.
const _RATE_SECONDS: float = 10.0


## One item inside.
class Parcel:
	extends RefCounted
	var item_id: StringName
	## Ticks until it reaches the end. It waits there at 0.
	var ticks_left: int
	## Whether it moved in the last tick, to draw it between two ticks.
	var has_moved: bool = false

	func _init(new_item_id: StringName, new_ticks_left: int) -> void:
		item_id = new_item_id
		ticks_left = new_ticks_left


var from: SimMachine
var from_port: PortDef
var to: SimMachine
var to_port: PortDef
var definition: TubeDef
## Every item that both ends accept.
var carried: Array[ItemDef] = []
var is_blocked: bool = false
## When it last delivered and sent, compared with other tubes. Lower goes first.
var delivery_turn: int = 0
var send_turn: int = 0
var _ticks_per_second: int
var _travel_ticks: int
## Distance between two items, in ticks.
var _gap: int
var _capacity: int
## Oldest first.
var _parcels: Array[Parcel] = []
## Items that may be sent now. Grows with the throughput.
var _allowance: float = 1.0
var _waiting_ticks: int = 0
var _age: int = 0
## The age at each of the last arrivals.
var _arrivals: Array[int] = []


func _init(
		new_from: SimMachine, new_from_port: PortDef, new_to: SimMachine, new_to_port: PortDef,
		config: GameConfig
) -> void:
	from = new_from
	from_port = new_from_port
	to = new_to
	to_port = new_to_port
	definition = config.tube
	carried = LinkSim.shared_items(from_port, to_port, config)
	_ticks_per_second = config.ticks_per_second
	_travel_ticks = SimMachine.seconds_to_ticks(definition.travel_time, _ticks_per_second)
	_gap = mini(_travel_ticks, floori(_ticks_per_second / definition.items_per_second))
	_capacity = maxi(1, ceili(definition.items_per_second * definition.travel_time))


## What can go from one port to another.
static func shared_items(output: PortDef, input: PortDef, config: GameConfig) -> Array[ItemDef]:
	return config.items.filter(func(item: ItemDef) -> bool:
		return output.accepts(item.id) and input.accepts(item.id))


## The two tubes that take the place of one when a Splitter is put into it. The
## share is how far along it stands, from 0 to 1. Items stay where they are.
static func split(
		link: LinkSim, splitter: SplitterSim, output: PortDef, share: float, config: GameConfig
) -> Array[LinkSim]:
	var before: LinkSim = LinkSim.new(
			link.from, link.from_port, splitter, splitter.input_port(), config)
	var after: LinkSim = LinkSim.new(splitter, output, link.to, link.to_port, config)
	for parcel: Parcel in link._parcels:
		var progress: float = link.progress_of(parcel, 1.0)
		if progress < share:
			before._insert(parcel.item_id, progress / share)
		else:
			after._insert(parcel.item_id, (progress - share) / maxf(1.0 - share, _EPSILON))
	before._continue_from(link, link)
	after._continue_from(link, link)
	return [before, after]


## The tube that takes the place of a Splitter with one output. It may hold more
## than usual until they arrive. What it cannot carry is left out.
static func join(
		before: LinkSim, waiting: Array[StringName], after: LinkSim, share: float,
		config: GameConfig
) -> LinkSim:
	var link: LinkSim = LinkSim.new(
			before.from, before.from_port, after.to, after.to_port, config)
	for parcel: Parcel in after._parcels:
		link._insert(parcel.item_id, lerpf(share, 1.0, after.progress_of(parcel, 1.0)))
	for item_id: StringName in waiting:
		link._insert(item_id, share)
	for parcel: Parcel in before._parcels:
		link._insert(parcel.item_id, share * before.progress_of(parcel, 1.0))
	link._continue_from(before, after)
	return link


func carries(item_id: StringName) -> bool:
	return carried.any(func(item: ItemDef) -> bool: return item.id == item_id)


## Moves everything inside by one tick. Nothing passes the item before it.
func advance() -> void:
	_age += 1
	var per_tick: float = definition.items_per_second / _ticks_per_second
	_allowance = minf(_allowance + per_tick, maxf(1.0, per_tick))
	var closest: int = 0
	for parcel: Parcel in _parcels:
		var next: int = mini(parcel.ticks_left, maxi(closest, parcel.ticks_left - 1))
		parcel.has_moved = next < parcel.ticks_left
		parcel.ticks_left = next
		closest = next + _gap


## Puts the first item into the target, if it is there and has room.
func deliver() -> bool:
	if _parcels.is_empty() or _parcels[0].ticks_left > 0:
		return false
	var target: ItemContainer = to.tube_target()
	var next: int = _parcels.find_custom(func(parcel: Parcel) -> bool:
		return target.free_space(parcel.item_id) > 0)
	if next < 0:
		return false
	var item_id: StringName = _parcels[next].item_id
	_parcels[next].item_id = _parcels[0].item_id
	_parcels.remove_at(0)
	target.add(item_id)
	_count_arrival()
	return true


## Takes one item from the source, if there is one it may carry.
func send() -> bool:
	if _allowance + _EPSILON < 1.0 or not _has_space_at_start():
		return false
	var item_id: StringName = _next_item()
	if item_id.is_empty():
		return false
	if _travel_ticks == 0:
		if ItemContainer.move(from.tube_source(), to.tube_target(), item_id, 1) == 0:
			return false
		_count_arrival()
	else:
		# Inside before it leaves the source, so no listener can miss it.
		_parcels.append(Parcel.new(item_id, _travel_ticks))
		from.tube_source().remove(item_id)
	_allowance -= 1.0
	from.on_sent(from_port)
	return true


## Call it at the end of each tick.
func update_blocked() -> void:
	var is_waiting: bool = false
	if not _parcels.is_empty():
		is_waiting = _parcels[0].ticks_left == 0
	elif _next_item().is_empty():
		is_waiting = _has_what_waits()
	_waiting_ticks = _waiting_ticks + 1 if is_waiting else 0
	var is_now_blocked: bool = _waiting_ticks > _BLOCKED_AFTER_SECONDS * _ticks_per_second
	if is_now_blocked != is_blocked:
		is_blocked = is_now_blocked
		blocked_changed.emit()


## Whether nothing more can enter until the other end has room.
func is_stuck() -> bool:
	return is_blocked and (_parcels.is_empty() or _parcels.size() >= _capacity)


## Whether the other end takes none of these items at all, full or not.
func is_unwanted() -> bool:
	return not carried.any(func(item: ItemDef) -> bool: return to.tube_target().accepts(item.id))


## What is inside, oldest first.
func parcels() -> Array[Parcel]:
	return _parcels


func item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for parcel: Parcel in _parcels:
		ids.append(parcel.item_id)
	return ids


## How far an item has come, from 0 to 1, this far between the last two ticks.
func progress_of(parcel: Parcel, step_fraction: float) -> float:
	var ticks: float = parcel.ticks_left + (1.0 - step_fraction if parcel.has_moved else 0.0)
	return clampf(1.0 - ticks / maxi(1, _travel_ticks), 0.0, 1.0)


## Items that arrived per second, on average over the last seconds.
func rate() -> float:
	var ticks: float = minf(_age, _RATE_SECONDS * _ticks_per_second)
	return 0.0 if ticks <= 0.0 else _arrivals.size() * _ticks_per_second / ticks


## Only LinkNetwork may empty it, when it knows where everything goes.
func clear() -> void:
	_parcels.clear()


## Takes out what the other end does not take any more.
func take_strays() -> Array[StringName]:
	var strays: Array[StringName] = []
	for parcel: Parcel in _parcels.duplicate():
		if not to.tube_target().accepts(parcel.item_id):
			strays.append(parcel.item_id)
			_parcels.erase(parcel)
	return strays


## Keeps only these last ones, when loading a tube from before items could wait.
func keep_last(count: int) -> void:
	_parcels = _parcels.slice(_parcels.size() - count)


func save_state() -> Dictionary:
	var inside: Array[Dictionary] = []
	for parcel: Parcel in _parcels:
		inside.append({"item": String(parcel.item_id), "ticks": parcel.ticks_left})
	return {
		"from": String(from.instance_id),
		"from_port": String(from_port.id),
		"to": String(to.instance_id),
		"to_port": String(to_port.id),
		"allowance": _allowance,
		"delivery_turn": delivery_turn,
		"send_turn": send_turn,
		"inside": inside,
	}


## Also reads tubes from before ports, which carried one kind of item.
func load_state(data: Dictionary) -> void:
	_allowance = clampf(SaveReader.get_float(data, "allowance", 1.0),
			0.0, maxf(1.0, definition.items_per_second / _ticks_per_second))
	delivery_turn = maxi(0, SaveReader.get_int(data, "delivery_turn"))
	send_turn = maxi(0, SaveReader.get_int(data, "send_turn"))
	for entry: Dictionary in SaveReader.get_dictionaries(data, "inside"):
		_restore(StringName(SaveReader.get_text(entry, "item")), SaveReader.get_int(entry, "ticks"))
	for ticks_left: int in SaveReader.get_ints(data, "travelling"):
		_restore(StringName(SaveReader.get_text(data, "item")), ticks_left)


func _restore(item_id: StringName, ticks_left: int) -> void:
	if carries(item_id):
		_parcels.append(Parcel.new(item_id, clampi(ticks_left, 0, _travel_ticks)))


## Adds an item this far along, behind the others.
func _insert(item_id: StringName, progress: float) -> void:
	_restore(item_id, roundi(_travel_ticks * (1.0 - progress)))


## Keeps the turns and the shown rate of the tubes it takes the place of.
func _continue_from(start: LinkSim, end: LinkSim) -> void:
	_allowance = start._allowance
	send_turn = start.send_turn
	delivery_turn = end.delivery_turn
	_age = end._age
	_arrivals = end._arrivals.duplicate()


func _count_arrival() -> void:
	_arrivals.append(_age)
	while _arrivals[0] <= _age - _RATE_SECONDS * _ticks_per_second:
		_arrivals.remove_at(0)


func _has_space_at_start() -> bool:
	return _parcels.is_empty() or (_parcels.size() < _capacity
			and _parcels[-1].ticks_left + _gap <= _travel_ticks)


## Prefers what will find room. A tube with only one kind of item sends it anyway
## and lets it wait inside; with more, one that does not fit would stop the rest.
func _next_item() -> StringName:
	var ready: Array[StringName] = _ready_items()
	for item_id: StringName in ready:
		if to.tube_target().room_ahead(item_id) > _count_inside(item_id):
			return item_id
	return ready[0] if carried.size() == 1 and not ready.is_empty() else &""


## What the source has and the target takes. A Splitter sends the oldest first.
func _ready_items() -> Array[StringName]:
	var source: ItemContainer = from.tube_source()
	var ready: Array[StringName] = []
	if from is SplitterSim:
		ready = source.item_ids().filter(carries)
	else:
		for item: ItemDef in carried:
			if source.count(item.id) > 0:
				ready.append(item.id)
	return ready.filter(func(item_id: StringName) -> bool:
		return from.sends(from_port, item_id) and to.tube_target().accepts(item_id))


## Whether the source has something for this tube. What the target never takes
## only counts if it takes nothing else either.
func _has_what_waits() -> bool:
	return not _ready_items().is_empty() or (is_unwanted() and carried.any(
			func(item: ItemDef) -> bool:
				return from.tube_source().count(item.id) > 0 and from.sends(from_port, item.id)))


func _count_inside(item_id: StringName) -> int:
	var count: int = 0
	for parcel: Parcel in _parcels:
		if parcel.item_id == item_id:
			count += 1
	return count
