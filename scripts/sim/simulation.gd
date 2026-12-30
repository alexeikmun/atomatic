class_name Simulation
extends RefCounted
## The whole economy. It knows nothing about scenes: call its methods to act
## and listen to signals to show what happened.

signal machine_added(machine: SimMachine)
signal matter_sold(item_id: StringName, count: int, earned: BigNumber)
## A machine now makes something else, so its old output went to the inventory.
signal leftovers_collected(machine: SimMachine, item_id: StringName, count: int)
signal link_added(link: LinkSim)
## The link stopped sending, so its output can be collected by hand again.
signal link_closed(link: LinkSim)
## The closed link is empty and gone.
signal link_removed(link: LinkSim)

## Absorbs float drift when frame times add up to a whole step.
const _TIME_EPSILON: float = 1.0e-9

var config: GameConfig
var wallet: Wallet
var shop: Shop
var goals: GoalTracker
## What the alien carries.
var inventory: Inventory
## Whether machines can be linked. Research will turn this on.
var tubes_unlocked: bool
var tick_count: int = 0
## Whole steps per normal step. Above 1 only for testing; never saved.
var speed: int = 1:
	set(value):
		speed = maxi(1, value)
var _machines: Array[SimMachine] = []
var _links: Array[LinkSim] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _unspent_time: float = 0.0


func _init(new_config: GameConfig, random_seed: int) -> void:
	config = new_config
	_rng.seed = random_seed
	wallet = Wallet.new(BigNumber.from_float(config.starting_coins))
	shop = Shop.new(config, wallet)
	goals = GoalTracker.new(config.goals, config.max_small_goals)
	inventory = Inventory.new(config)
	tubes_unlocked = config.tubes_unlocked
	shop.purchased.connect(_on_purchased)
	_place_starting_machines()


## Runs as many fixed steps as fit in the elapsed frame time.
func advance(frame_seconds: float) -> void:
	_unspent_time += clampf(frame_seconds, 0.0, config.max_catch_up_seconds) * speed
	var step_seconds: float = 1.0 / config.ticks_per_second
	while _unspent_time + _TIME_EPSILON >= step_seconds:
		_unspent_time -= step_seconds
		step()


## Runs exactly one fixed step.
func step() -> void:
	tick_count += 1
	for machine: SimMachine in _machines:
		machine.tick()
	for link: LinkSim in _links.duplicate():
		link.tick()
		_remove_if_done(link)


func machines() -> Array[SimMachine]:
	return _machines.duplicate()


## Null if there is no such machine.
func find_machine(instance_id: StringName) -> SimMachine:
	for machine: SimMachine in _machines:
		if machine.instance_id == instance_id:
			return machine
	return null


## Collects an item from a machine's output. What does not fit in the
## inventory stays there. Returns how many were taken.
func take(machine: SimMachine, item_id: StringName, slot_index: int = -1) -> int:
	if is_output_connected(machine, item_id):
		return 0
	return _move_to_inventory(machine.output_storage(), item_id, slot_index)


func take_all(machine: SimMachine) -> int:
	var taken: int = 0
	for item: ItemDef in machine.output_items():
		taken += take(machine, item.id)
	return taken


## Takes an item back out of a machine's input.
func take_back(machine: SimMachine, item_id: StringName, slot_index: int = -1) -> int:
	return _move_to_inventory(machine.input_storage(), item_id, slot_index)


## Puts an item into a machine's input, from one slot or from all of them.
## Returns how many were moved.
func deposit(machine: SimMachine, item_id: StringName, slot_index: int = -1) -> int:
	var source: ItemContainer = inventory
	if slot_index >= 0:
		source = inventory.slot(slot_index)
	return ItemContainer.move(source, machine.input_storage(), item_id)


func deposit_all(machine: SimMachine) -> int:
	var moved: int = 0
	for item: ItemDef in machine.input_items():
		moved += deposit(machine, item.id)
	return moved


func links() -> Array[LinkSim]:
	return _links.duplicate()


## Whether a tube collects this item, so it cannot be taken by hand.
func is_output_connected(machine: SimMachine, item_id: StringName) -> bool:
	return _links.any(func(link: LinkSim) -> bool:
		return link.from == machine and link.item_id == item_id and not link.is_closed)


func can_add_link(from: SimMachine, item_id: StringName, to: SimMachine) -> bool:
	return tubes_unlocked and _has_ports(from, item_id, to) \
			and not is_output_connected(from, item_id)


## Links an output to an input that accepts the same item. Returns null if
## that is not possible.
func add_link(from: SimMachine, item_id: StringName, to: SimMachine) -> LinkSim:
	if not can_add_link(from, item_id, to):
		return null
	var link: LinkSim = _new_link(from, item_id, to)
	_links.append(link)
	link_added.emit(link)
	return link


## Stops the link. Items already inside still arrive, then it disappears.
func remove_link(link: LinkSim) -> void:
	if not _links.has(link) or link.is_closed:
		return
	link.close()
	link_closed.emit(link)
	_remove_if_done(link)


## Sells up to the given amount of one item from the inventory. Returns the
## coins earned.
func sell(item_id: StringName, amount: int) -> BigNumber:
	var item: ItemDef = config.find_item(item_id)
	var sold: int = mini(amount, inventory.count(item_id))
	if item == null or not item.is_sellable() or sold <= 0:
		return BigNumber.zero()
	inventory.remove(item_id, sold)
	var earned: BigNumber = BigNumber.from_float(item.sell_value * sold)
	wallet.earn(earned)
	matter_sold.emit(item_id, sold, earned)
	goals.on_sold(sold)
	return earned


## Sells everything the captors buy. Returns the coins earned.
func sell_all() -> BigNumber:
	var earned: BigNumber = BigNumber.zero()
	for item_id: StringName in inventory.item_ids():
		earned = earned.plus(sell(item_id, inventory.count(item_id)))
	return earned


func buy(machine_id: StringName) -> Shop.BuyResult:
	return shop.buy(machine_id)


## Everything needed to continue later, as JSON-friendly data. Content is
## referenced by stable ID only.
func save_state() -> Dictionary:
	var machine_data: Array[Dictionary] = []
	for machine: SimMachine in _machines:
		machine_data.append({
			"instance": String(machine.instance_id),
			"machine": String(machine.machine_id),
			"state": machine.save_state(),
		})
	var link_data: Array[Dictionary] = []
	for link: LinkSim in _links:
		link_data.append(link.save_state())
	return {
		"tick": tick_count,
		# Text, because JSON numbers cannot hold every 64-bit value.
		"rng_seed": str(_rng.seed),
		"rng_state": str(_rng.state),
		"wallet": wallet.save_state(),
		"inventory": inventory.save_state(),
		"tubes_unlocked": tubes_unlocked,
		"goals": goals.save_state(),
		"machines": machine_data,
		"links": link_data,
	}


## Restores saved data. Call it on a new simulation. Entries with unknown
## IDs are ignored.
func load_state(data: Dictionary) -> void:
	tick_count = maxi(0, SaveReader.get_int(data, "tick"))
	var rng_state: String = SaveReader.get_text(data, "rng_state")
	if rng_state.is_valid_int():
		_rng.seed = SaveReader.get_text(data, "rng_seed").to_int()
		_rng.state = rng_state.to_int()
	wallet.load_state(SaveReader.get_dictionary(data, "wallet"))
	inventory.load_state(SaveReader.get_dictionaries(data, "inventory"))
	tubes_unlocked = SaveReader.get_bool(data, "tubes_unlocked", tubes_unlocked)
	goals.load_state(SaveReader.get_dictionary(data, "goals"))
	for entry: Dictionary in SaveReader.get_dictionaries(data, "machines"):
		var machine: SimMachine = _find_or_restore(entry)
		if machine != null:
			machine.load_state(SaveReader.get_dictionary(entry, "state"), config)
	for entry: Dictionary in SaveReader.get_dictionaries(data, "links"):
		_restore_link(entry)


func _place_starting_machines() -> void:
	for placement: MachinePlacementDef in config.layout.placements:
		_add_machine(placement.machine, placement.instance_id, placement.slot_id)


func _add_machine(
		definition: MachineDef, instance_id: StringName, slot_id: StringName
) -> SimMachine:
	var machine: SimMachine = MachineFactory.create(
			definition, config.ticks_per_second, _rng)
	machine.instance_id = instance_id
	machine.slot_id = slot_id
	_machines.append(machine)
	if machine is AssemblerSim:
		var assembler: AssemblerSim = machine as AssemblerSim
		assembler.craft_finished.connect(goals.on_crafted)
		# Bound by ID, because an object that holds itself is never freed.
		assembler.recipe_changed.connect(_collect_leftovers.bind(instance_id))
		assembler.craft_finished.connect(_on_craft_finished.bind(instance_id))
	machine_added.emit(machine)
	return machine


## Moves what the assembler no longer makes to the inventory. What does not fit
## stays in the tray.
func _collect_leftovers(instance_id: StringName) -> void:
	var assembler: AssemblerSim = find_machine(instance_id) as AssemblerSim
	for item: ItemDef in assembler.output_items():
		if item == assembler.selected_recipe.output.item:
			continue
		var taken: int = take(assembler, item.id)
		if taken > 0:
			leftovers_collected.emit(assembler, item.id, taken)


## A craft that was running during a change ends as a leftover.
func _on_craft_finished(_item_id: StringName, _count: int, instance_id: StringName) -> void:
	_collect_leftovers(instance_id)


func _add_purchased(offer: ShopOfferDef, slot_id: StringName) -> SimMachine:
	var copy: int = shop.owned_count(offer.machine.id)
	return _add_machine(offer.machine, _purchased_id(offer.machine.id, copy), slot_id)


func _purchased_id(machine_id: StringName, copy: int) -> StringName:
	return StringName("%s_%d" % [machine_id, copy])


## Finds a machine from a save entry, adding it back if it was bought.
func _find_or_restore(entry: Dictionary) -> SimMachine:
	var machine_id: StringName = StringName(SaveReader.get_text(entry, "machine"))
	var machine: SimMachine = find_machine(
			StringName(SaveReader.get_text(entry, "instance")))
	if machine != null:
		return machine if machine.machine_id == machine_id else null
	var offer: ShopOfferDef = config.find_offer(machine_id)
	if offer == null or shop.is_sold_out(offer):
		return null
	return _add_purchased(offer, shop.claim_next_slot(offer))


func _has_ports(from: SimMachine, item_id: StringName, to: SimMachine) -> bool:
	return from != null and to != null and from != to \
			and _has_item(from.output_items(), item_id) and _has_item(to.input_items(), item_id)


func _has_item(items: Array[ItemDef], item_id: StringName) -> bool:
	return items.any(func(item: ItemDef) -> bool: return item.id == item_id)


func _new_link(from: SimMachine, item_id: StringName, to: SimMachine) -> LinkSim:
	return LinkSim.new(from, item_id, to, config.tube, config.ticks_per_second)


func _restore_link(entry: Dictionary) -> void:
	var from: SimMachine = find_machine(StringName(SaveReader.get_text(entry, "from")))
	var to: SimMachine = find_machine(StringName(SaveReader.get_text(entry, "to")))
	var item_id: StringName = StringName(SaveReader.get_text(entry, "item"))
	if not _has_ports(from, item_id, to):
		return
	var link: LinkSim = _new_link(from, item_id, to)
	link.load_state(entry)
	if is_output_connected(from, item_id):
		link.close()
	_links.append(link)
	link_added.emit(link)


func _remove_if_done(link: LinkSim) -> void:
	if link.is_closed and link.travelling_count() == 0:
		_links.erase(link)
		link_removed.emit(link)


## Fills the chosen slot first, if any, then follows the normal order.
func _move_to_inventory(from: ItemContainer, item_id: StringName, slot_index: int) -> int:
	return ItemContainer.move(from, inventory.slot(slot_index), item_id) \
			+ ItemContainer.move(from, inventory, item_id)


func _on_purchased(offer: ShopOfferDef, slot_id: StringName) -> void:
	_add_purchased(offer, slot_id)
	goals.on_bought(offer.machine.id)
