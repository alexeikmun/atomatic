class_name Simulation
extends RefCounted
## The whole economy. It knows nothing about scenes: call its methods to act
## and listen to signals to show what happened.

signal machine_added(machine: SimMachine)
signal matter_sold(count: int, earned: BigNumber)

## Absorbs float drift when frame times add up to a whole step.
const _TIME_EPSILON: float = 1.0e-9

var config: GameConfig
var wallet: Wallet
var shop: Shop
var goals: GoalTracker
## What the alien is holding.
var carried: ItemBuffer
var tick_count: int = 0
## Whole steps per normal step. Above 1 only for testing; never saved.
var speed: int = 1:
	set(value):
		speed = maxi(1, value)
var _machines: Array[SimMachine] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _unspent_time: float = 0.0


func _init(new_config: GameConfig, random_seed: int) -> void:
	config = new_config
	_rng.seed = random_seed
	wallet = Wallet.new(BigNumber.from_float(config.starting_coins))
	shop = Shop.new(config, wallet)
	goals = GoalTracker.new(config.goals, config.max_small_goals)
	carried = ItemBuffer.new(config.carry_capacity, ItemBuffer.Limit.TOTAL)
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


func machines() -> Array[SimMachine]:
	return _machines.duplicate()


## Null if there is no such machine.
func find_machine(instance_id: StringName) -> SimMachine:
	for machine: SimMachine in _machines:
		if machine.instance_id == instance_id:
			return machine
	return null


## Picks up what fits from an assembler's tray. Returns how many were taken.
func pick_up_from(assembler: AssemblerSim) -> int:
	return assembler.tray.move_all_to(carried)


## Sells everything sellable the alien carries. Returns the coins earned.
func sell_carried() -> BigNumber:
	var sold: int = 0
	var earned: BigNumber = BigNumber.zero()
	for item_id: StringName in carried.item_ids():
		var item: ItemDef = config.find_item(item_id)
		if item == null or not item.is_sellable():
			continue
		var amount: int = carried.count(item_id)
		carried.remove(item_id, amount)
		sold += amount
		earned = earned.plus(BigNumber.from_float(item.sell_value * amount))
	if sold > 0:
		wallet.earn(earned)
		matter_sold.emit(sold, earned)
		goals.on_sold(sold)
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
	return {
		"tick": tick_count,
		# Text, because JSON numbers cannot hold every 64-bit value.
		"rng_seed": str(_rng.seed),
		"rng_state": str(_rng.state),
		"wallet": wallet.save_state(),
		"carried": carried.save_state(),
		"goals": goals.save_state(),
		"machines": machine_data,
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
	carried.load_state(SaveReader.get_dictionary(data, "carried"), config)
	goals.load_state(SaveReader.get_dictionary(data, "goals"))
	for entry: Dictionary in SaveReader.get_dictionaries(data, "machines"):
		var machine: SimMachine = _find_or_restore(entry)
		if machine != null:
			machine.load_state(SaveReader.get_dictionary(entry, "state"), config)


func _place_starting_machines() -> void:
	for placement: MachinePlacementDef in config.layout.placements:
		_add_machine(placement.machine, placement.instance_id, placement.slot_id)
	for placement: MachinePlacementDef in config.layout.placements:
		var generator: GeneratorSim = find_machine(placement.instance_id) as GeneratorSim
		if generator != null:
			generator.target = find_machine(placement.feeds) as AssemblerSim


func _add_machine(
		definition: MachineDef, instance_id: StringName, slot_id: StringName
) -> SimMachine:
	var machine: SimMachine = MachineFactory.create(
			definition, config.ticks_per_second, _rng)
	machine.instance_id = instance_id
	machine.slot_id = slot_id
	_machines.append(machine)
	if machine is AssemblerSim:
		(machine as AssemblerSim).craft_finished.connect(goals.on_crafted)
	machine_added.emit(machine)
	return machine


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


func _on_purchased(offer: ShopOfferDef, slot_id: StringName) -> void:
	_add_purchased(offer, slot_id)
	goals.on_bought(offer.machine.id)
