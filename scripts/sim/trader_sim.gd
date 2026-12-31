class_name TraderSim
extends RefCounted
## The trader's visits: when he comes, what he offers and what he pays. While he
## is docked, the player can load his ship. He pays for the load when he leaves.

## The player has something to sell for the first time, so he is on his way.
signal scheduled
signal arrived
## He took what was in the bay, and the coins are already in the wallet.
signal left(sale: TraderSale)

enum Phase {
	NOT_STARTED,  ## The player never had anything he buys.
	AWAY,
	DOCKED,
}

var definition: TraderDef
## What he takes with him. Empty while he is away.
var bay: LoadingBaySim
var phase: Phase = Phase.NOT_STARTED
## What he pays double for on this visit, or null. Only set while docked.
var current_offer: ItemDef = null
## The same for his next visit. Known one full visit ahead.
var next_offer: ItemDef = null
var visit_count: int = 0
## While the player trades with him, he does not leave. Not saved.
var is_waiting: bool = false

var _config: GameConfig
var _inventory: Inventory
var _wallet: Wallet
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Until he arrives, or leaves if he is here.
var _ticks_left: int = 0
## Seconds less between visits, from research.
var _shortcut: int = 0


func _init(
		config: GameConfig, inventory: Inventory, wallet: Wallet, random_seed: int
) -> void:
	definition = config.trader
	_config = config
	bay = LoadingBaySim.new(definition.bay, config.sellable_items(), config.ticks_per_second)
	bay.instance_id = definition.bay.id
	_inventory = inventory
	_wallet = wallet
	# His own numbers, so his visits do not change what the machines make.
	_rng.seed = random_seed


## Advances by one fixed step.
func tick() -> void:
	if phase == Phase.NOT_STARTED:
		_start_if_needed()
		return
	if is_docked() and is_waiting:
		return
	_ticks_left -= 1
	if _ticks_left > 0:
		return
	if phase == Phase.AWAY:
		_arrive()
	else:
		_leave()


func seconds_left() -> float:
	return float(_ticks_left) / _config.ticks_per_second


func is_docked() -> bool:
	return phase == Phase.DOCKED


## Whether he is about to arrive.
func is_near() -> bool:
	return phase == Phase.AWAY and seconds_left() <= definition.warning_seconds


## The offer of this visit, or of the next one while he is away.
func nearest_offer() -> ItemDef:
	return current_offer if is_docked() else next_offer


## What he would pay for the bay as it is.
func load_value() -> BigNumber:
	return _price_of_load(current_offer)


## Seconds from one arrival to the next. A change counts from the next
## countdown.
func visit_interval() -> float:
	return maxf(definition.docked_seconds, definition.visit_interval - _shortcut)


func apply_research(research: ResearchSim) -> void:
	bay.apply_research(research)
	_shortcut = research.bonus(&"", ResearchEffectDef.Kind.VISIT_INTERVAL)


func save_state() -> Dictionary:
	return {
		"phase": phase,
		"bay": bay.save_state(),
		"ticks_left": _ticks_left,
		"offer": "" if current_offer == null else String(current_offer.id),
		"next_offer": "" if next_offer == null else String(next_offer.id),
		"visits": visit_count,
		# Text, because JSON numbers cannot hold every 64-bit value.
		"rng_seed": str(_rng.seed),
		"rng_state": str(_rng.state),
	}


## Saves from before his visits have nothing here: he waits
## until there is something to sell.
func load_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	var saved: int = SaveReader.get_int(data, "phase")
	if saved == Phase.AWAY or saved == Phase.DOCKED:
		phase = saved as Phase
		var longest: float = definition.docked_seconds
		if phase == Phase.AWAY:
			longest = maxf(definition.visit_interval, definition.first_visit_delay)
		_ticks_left = clampi(SaveReader.get_int(data, "ticks_left"), 1, _to_ticks(longest))
	current_offer = null
	if phase == Phase.DOCKED:
		current_offer = _read_offer(data, "offer")
		bay.load_state(SaveReader.get_dictionary(data, "bay"), _config)
	next_offer = _read_offer(data, "next_offer")
	visit_count = maxi(0, SaveReader.get_int(data, "visits"))
	var rng_state: String = SaveReader.get_text(data, "rng_state")
	if rng_state.is_valid_int():
		_rng.seed = SaveReader.get_text(data, "rng_seed").to_int()
		_rng.state = rng_state.to_int()


func _start_if_needed() -> void:
	for item: ItemDef in bay.input_items():
		if _inventory.count(item.id) > 0:
			phase = Phase.AWAY
			_ticks_left = _to_ticks(definition.first_visit_delay)
			scheduled.emit()
			return


func _arrive() -> void:
	phase = Phase.DOCKED
	_ticks_left = _to_ticks(definition.docked_seconds)
	visit_count += 1
	current_offer = next_offer
	next_offer = _roll_offer()
	arrived.emit()


func _leave() -> void:
	var sale: TraderSale = TraderSale.new()
	sale.offer = current_offer
	sale.earned = _price_of_load(current_offer)
	for item_id: StringName in bay.storage.item_ids():
		sale.counts[item_id] = bay.storage.count(item_id)
	# He is gone before the first signal, so no listener can see a visit that
	# was already paid.
	phase = Phase.AWAY
	_ticks_left = _to_ticks(visit_interval() - definition.docked_seconds)
	current_offer = null
	for item_id: StringName in sale.counts:
		bay.storage.remove(item_id, sale.counts[item_id])
	if not sale.earned.is_zero():
		_wallet.earn(sale.earned)
	left.emit(sale)


func _price_of_load(offer: ItemDef) -> BigNumber:
	var sum: BigNumber = BigNumber.zero()
	for item_id: StringName in bay.storage.item_ids():
		var item: ItemDef = _config.find_item(item_id)
		var price: float = item.sell_value * bay.storage.count(item_id)
		if item == offer:
			price *= definition.offer_multiplier
		sum = sum.plus(BigNumber.from_float(price))
	return sum


func _roll_offer() -> ItemDef:
	if definition.offer_items.is_empty() or _rng.randf() >= definition.offer_chance:
		return null
	return definition.offer_items[_rng.randi_range(0, definition.offer_items.size() - 1)]


func _read_offer(data: Dictionary, key: String) -> ItemDef:
	return definition.find_offer_item(StringName(SaveReader.get_text(data, key)))


func _to_ticks(seconds: float) -> int:
	return maxi(1, SimMachine.seconds_to_ticks(seconds, _config.ticks_per_second))
