class_name Simulation
extends RefCounted
## The whole economy. It knows nothing about scenes: call its methods to act
## and listen to signals to show what happened.

signal machine_added(machine: SimMachine)
signal machine_moved(machine: SimMachine)
## The trader took this much of an item and paid for it.
signal matter_sold(item_id: StringName, count: int)
## A deposit left this many items behind, because the machine is full.
signal deposit_did_not_fit(machine: SimMachine, count: int)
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
var grid: FloorGrid
var wallet: Wallet
var shop: Shop
var goals: GoalTracker
var research: ResearchSim
## What the alien carries.
var inventory: Inventory
var hand: HandCrafter
var space: SpaceSim
var trader: TraderSim
## Whether machines can be linked. Research turns this on.
var tubes_unlocked: bool
var tick_count: int = 0
## Whole steps per normal step. Above 1 only for testing; never saved. The alien
## outside still floats at the normal speed.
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
	grid = FloorGrid.new(config.layout.grid_size, config.layout.cell_size)
	shop = Shop.new(wallet)
	goals = GoalTracker.new(config.goals, config.max_small_goals)
	inventory = Inventory.new(config, config.inventory_slots)
	hand = HandCrafter.new(config, inventory)
	hand.crafted.connect(goals.on_crafted)
	space = SpaceSim.new(config.space, inventory, config.ticks_per_second, random_seed)
	space.went_outside.connect(goals.on_went_outside)
	space.drill.quarks_mined.connect(goals.on_mined)
	research = ResearchSim.new(config.research, wallet, config.ticks_per_second)
	research.levels_changed.connect(_apply_research)
	tubes_unlocked = config.tubes_unlocked
	trader = TraderSim.new(config, inventory, wallet, random_seed)
	trader.left.connect(_on_trader_left)
	_place_starting_machines()


## Runs as many fixed steps as fit in the elapsed frame time.
func advance(frame_seconds: float) -> void:
	_unspent_time += clampf(frame_seconds, 0.0, config.max_catch_up_seconds) * current_speed()
	var step_seconds: float = 1.0 / config.ticks_per_second
	while _unspent_time + _TIME_EPSILON >= step_seconds:
		_unspent_time -= step_seconds
		step()


## The player steers the alien outside by hand, so time is normal until it drills.
func current_speed() -> int:
	return 1 if space.is_outside and not space.is_drilling() else speed


## How far the time is between the last step and the next, from 0 to 1.
func step_fraction() -> float:
	return clampf(_unspent_time * config.ticks_per_second, 0.0, 1.0)


## Runs exactly one fixed step.
func step() -> void:
	tick_count += 1
	research.tick()
	hand.tick()
	space.tick()
	for machine: SimMachine in _machines:
		machine.tick()
	for link: LinkSim in _links.duplicate():
		link.tick()
		_remove_if_done(link)
	trader.tick()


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
func take(
		machine: SimMachine, item_id: StringName, slot_index: int = -1,
		amount: int = ItemContainer.EVERYTHING
) -> int:
	if is_output_connected(machine, item_id):
		return 0
	return _move_to_inventory(machine.output_storage(), item_id, slot_index, amount)


func take_all(machine: SimMachine) -> int:
	var taken: int = 0
	for item: ItemDef in machine.output_items():
		taken += take(machine, item.id)
	return taken


## Takes an item back out of a machine's input.
func take_back(
		machine: SimMachine, item_id: StringName, slot_index: int = -1,
		amount: int = ItemContainer.EVERYTHING
) -> int:
	return _move_to_inventory(machine.input_storage(), item_id, slot_index, amount)


## Puts an item into a machine's input, from one slot or from all of them.
## Returns how many were moved.
func deposit(
		machine: SimMachine, item_id: StringName, slot_index: int = -1,
		amount: int = ItemContainer.EVERYTHING
) -> int:
	if not _is_open(machine) or not _has_item(machine.input_items(), item_id):
		return 0
	var source: ItemContainer = inventory
	if slot_index >= 0:
		source = inventory.slot(slot_index)
	var wanted: int = 0 if source == null else mini(amount, source.count(item_id))
	var moved: int = _deposit(machine, item_id, source, amount)
	if moved < wanted:
		deposit_did_not_fit.emit(machine, wanted - moved)
	return moved


## What the machine does not take stays in the inventory, and so does what is
## locked for the trader.
func deposit_all(machine: SimMachine) -> int:
	if not _is_open(machine):
		return 0
	var moved: int = 0
	var left_over: int = 0
	var items: Array[ItemDef] = trader.items_to_sell() if machine == trader.bay \
			else machine.input_items()
	for item: ItemDef in items:
		moved += _deposit(machine, item.id, inventory, ItemContainer.EVERYTHING)
		left_over += inventory.count(item.id)
	if left_over > 0:
		deposit_did_not_fit.emit(machine, left_over)
	return moved


## Moves part of a stack between the inventory and a storage, to wherever it
## fits. Returns how many were moved.
func move_between(
		from: Inventory, slot_index: int, to: Inventory,
		amount: int = ItemContainer.EVERYTHING
) -> int:
	var stack: InventorySlot = from.slot(slot_index)
	if stack == null or stack.is_empty() or from == to:
		return 0
	return ItemContainer.move(stack, to, stack.item_id, amount)


func links() -> Array[LinkSim]:
	return _links.duplicate()


## Whether a tube collects this item, so it cannot be taken by hand.
func is_output_connected(machine: SimMachine, item_id: StringName) -> bool:
	return output_link(machine, item_id) != null


## The tube that collects this item, or null.
func output_link(machine: SimMachine, item_id: StringName) -> LinkSim:
	for link: LinkSim in _links:
		if link.from == machine and link.item_id == item_id and not link.is_closed:
			return link
	return null


## Every machine where a new tube with this item could end.
func link_targets(from: SimMachine, item_id: StringName) -> Array[SimMachine]:
	return _machines.filter(func(machine: SimMachine) -> bool:
		return can_add_link(from, item_id, machine))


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


## Throws away one stack of the inventory. Returns how many are gone.
func discard(slot_index: int) -> int:
	var stack: InventorySlot = inventory.slot(slot_index)
	if stack == null or stack.is_empty():
		return 0
	var amount: int = stack.amount
	stack.remove(stack.item_id, amount)
	return amount


## Whether its research is finished. Copies the player already has always work.
func is_unlocked(definition: MachineDef) -> bool:
	return definition.needed_research.is_empty() \
			or research.level_of(definition.needed_research) > 0


## What the build menu shows of a category: all that is researched, and what a
## new player can research first. The rest stays a surprise.
func visible_offers(category_id: StringName) -> Array[ShopOfferDef]:
	return config.offers_in(category_id).filter(func(offer: ShopOfferDef) -> bool:
		if is_unlocked(offer.machine):
			return true
		var needed: ResearchNodeDef = research.tree.find_node(offer.machine.needed_research)
		return needed != null and needed.requirements.is_empty())


## What build() would return right now. The alien's position is in meters from
## the middle of the room.
func check_build(
		machine_id: StringName, cell: Vector2i, turns: int, alien: Vector2
) -> BuildRules.Result:
	var offer: ShopOfferDef = config.find_offer(machine_id)
	if offer == null:
		return BuildRules.Result.UNKNOWN_MACHINE
	if not is_unlocked(offer.machine):
		return BuildRules.Result.LOCKED
	if not shop.can_afford(offer):
		return BuildRules.Result.NOT_ENOUGH_COINS
	return _check_place(Footprint.new(offer.machine, cell, turns), null, alien)


## Buys a machine and places it, or does nothing at all.
func build(
		machine_id: StringName, cell: Vector2i, turns: int, alien: Vector2
) -> BuildRules.Result:
	var result: BuildRules.Result = check_build(machine_id, cell, turns, alien)
	if result != BuildRules.Result.OK:
		return result
	var offer: ShopOfferDef = config.find_offer(machine_id)
	var cost: BigNumber = shop.next_cost(offer)
	# Everything is in place before the first signal, so no listener can see
	# coins gone without a machine.
	var machine: SimMachine = _create_machine(
			Footprint.new(offer.machine, cell, turns), _new_instance_id(machine_id))
	shop.add_copy(machine_id)
	wallet.try_spend(cost)
	machine_added.emit(machine)
	goals.on_bought(machine_id)
	return result


## What move() would return right now.
func check_move(
		machine: SimMachine, cell: Vector2i, turns: int, alien: Vector2
) -> BuildRules.Result:
	if machine == null or not _machines.has(machine):
		return BuildRules.Result.UNKNOWN_MACHINE
	if machine.is_fixed:
		return BuildRules.Result.FIXED
	return _check_place(
			Footprint.new(machine.footprint.definition, cell, turns), machine, alien)


## Moves a machine for free. It keeps its contents and its links.
func move(
		machine: SimMachine, cell: Vector2i, turns: int, alien: Vector2
) -> BuildRules.Result:
	var result: BuildRules.Result = check_move(machine, cell, turns, alien)
	if result != BuildRules.Result.OK:
		return result
	var place: Footprint = Footprint.new(machine.footprint.definition, cell, turns)
	if not place.is_same_place(machine.footprint):
		machine.footprint = place
		machine_moved.emit(machine)
	return result


## Where every machine stands, except one that is being moved.
func footprints(except: SimMachine = null) -> Array[Footprint]:
	var result: Array[Footprint] = []
	for machine: SimMachine in _machines:
		if machine != except:
			result.append(machine.footprint)
	return result


## Everything needed to continue later, as JSON-friendly data. Content is
## referenced by stable ID only.
func save_state() -> Dictionary:
	var machine_data: Array[Dictionary] = []
	for machine: SimMachine in _machines:
		machine_data.append({
			"instance": String(machine.instance_id),
			"machine": String(machine.machine_id),
			"place": machine.footprint.save_state(),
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
		"hand": hand.save_state(),
		"space": space.save_state(),
		"trader": trader.save_state(),
		"tubes_unlocked": tubes_unlocked,
		"goals": goals.save_state(),
		"research": research.save_state(),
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
	hand.load_state(SaveReader.get_dictionary(data, "hand"))
	space.load_state(SaveReader.get_dictionary(data, "space"))
	tubes_unlocked = SaveReader.get_bool(data, "tubes_unlocked", tubes_unlocked)
	goals.load_state(SaveReader.get_dictionary(data, "goals"))
	# Before the machines, because their contents may only fit with it.
	research.load_state(SaveReader.get_dictionary(data, "research"))
	trader.load_state(SaveReader.get_dictionary(data, "trader"))
	for entry: Dictionary in SaveReader.get_dictionaries(data, "machines"):
		var machine: SimMachine = _find_or_restore(entry)
		if machine != null:
			machine.load_state(SaveReader.get_dictionary(entry, "state"), config)
			research.grant(machine.footprint.definition.needed_research)
	for entry: Dictionary in SaveReader.get_dictionaries(data, "links"):
		_restore_link(entry)


func _place_starting_machines() -> void:
	for placement: MachinePlacementDef in config.layout.placements:
		var place: Footprint = Footprint.new(
				placement.machine, placement.cell, placement.turns)
		_create_machine(place, placement.instance_id).is_fixed = true


func _check_place(place: Footprint, moved: SimMachine, alien: Vector2) -> BuildRules.Result:
	return BuildRules.check_place(
			place, footprints(moved), grid, alien, config.layout.alien_radius)


## Adds a machine without telling anyone yet.
func _create_machine(place: Footprint, instance_id: StringName) -> SimMachine:
	var machine: SimMachine = MachineFactory.create(
			place.definition, config, _rng)
	machine.instance_id = instance_id
	machine.footprint = place
	_machines.append(machine)
	machine.apply_research(research)
	if machine is AssemblerSim:
		var assembler: AssemblerSim = machine as AssemblerSim
		assembler.craft_finished.connect(goals.on_crafted)
		# Bound by ID, because an object that holds itself is never freed.
		assembler.recipe_changed.connect(_collect_leftovers.bind(instance_id))
		assembler.craft_finished.connect(_on_craft_finished.bind(instance_id))
	return machine


func _apply_research() -> void:
	if research.bonus(&"", ResearchEffectDef.Kind.UNLOCK_TUBES) > 0:
		tubes_unlocked = true
	space.apply_research(research)
	trader.apply_research(research)
	for machine: SimMachine in _machines:
		machine.apply_research(research)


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


func _new_instance_id(machine_id: StringName) -> StringName:
	var number: int = shop.owned_count(machine_id) + 1
	while find_machine(StringName("%s_%d" % [machine_id, number])) != null:
		number += 1
	return StringName("%s_%d" % [machine_id, number])


## Finds a machine from a save entry, adding it back if it was bought.
func _find_or_restore(entry: Dictionary) -> SimMachine:
	var machine_id: StringName = StringName(SaveReader.get_text(entry, "machine"))
	var instance_id: StringName = StringName(SaveReader.get_text(entry, "instance"))
	var machine: SimMachine = find_machine(instance_id)
	if machine != null:
		return machine if machine.machine_id == machine_id else null
	var offer: ShopOfferDef = config.find_offer(machine_id)
	if offer == null:
		return null
	var place: Footprint = _restored_place(
			offer.machine, SaveReader.get_dictionary(entry, "place"))
	if place == null:
		return null
	if instance_id.is_empty():
		instance_id = _new_instance_id(machine_id)
	machine = _create_machine(place, instance_id)
	shop.add_copy(machine_id)
	machine_added.emit(machine)
	return machine


## The saved place, or the first free one if something is wrong with it, so a
## damaged save does not cost a machine and its contents.
func _restored_place(definition: MachineDef, data: Dictionary) -> Footprint:
	var place: Footprint = Footprint.from_save(definition, data)
	if place != null and _check_place(place, null, BuildRules.NO_ALIEN) == BuildRules.Result.OK:
		return place
	return BuildRules.find_place(definition, footprints(), grid)


func _has_ports(from: SimMachine, item_id: StringName, to: SimMachine) -> bool:
	return from != null and to != null and from != to \
			and _has_item(from.tube_outputs(), item_id) and _has_item(to.tube_inputs(), item_id)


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
func _move_to_inventory(
		from: ItemContainer, item_id: StringName, slot_index: int, amount: int
) -> int:
	var moved: int = ItemContainer.move(from, inventory.slot(slot_index), item_id, amount)
	return moved + ItemContainer.move(from, inventory, item_id, amount - moved)


func _deposit(
		machine: SimMachine, item_id: StringName, source: ItemContainer, amount: int
) -> int:
	var moved: int = ItemContainer.move(source, machine.input_storage(), item_id, amount)
	if moved > 0 and machine == trader.bay:
		goals.on_loaded(item_id, moved)
	return moved


## The trader's bay can only be loaded while he is here.
func _is_open(machine: SimMachine) -> bool:
	return machine != trader.bay or trader.is_docked()


func _on_trader_left(sale: TraderSale) -> void:
	for item_id: StringName in sale.counts:
		matter_sold.emit(item_id, sale.counts[item_id])
		goals.on_sold(item_id, sale.counts[item_id])
