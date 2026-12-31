class_name TraderSim
extends RefCounted
## The trader's visits: when he comes, what he offers and what he pays. While he
## is docked, the player can load his ship. He pays for the load when he leaves.

## The player has something to sell for the first time, so he is on his way.
signal scheduled
signal arrived
## He took what was in the bay, and the coins are already in the wallet.
signal left(sale: TraderSale)
## The player locked or unlocked a type of item.
signal locks_changed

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
## Types that "Load all" leaves alone. They can still be moved by hand.
var _locked: Array[StringName] = []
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


## The player is done, so he pays and leaves right away. The time he did not stay
## is added to his trip, so his next visit is not any sooner.
func send_off() -> void:
	if is_docked():
		_leave(_ticks_left)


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


func is_locked(item_id: StringName) -> bool:
	return _locked.has(item_id)


func set_locked(item_id: StringName, is_now_locked: bool) -> void:
	if is_now_locked == is_locked(item_id) or not _buys(item_id):
		return
	if is_now_locked:
		_locked.append(item_id)
	else:
		_locked.erase(item_id)
	locks_changed.emit()


## What "Load all" loads: everything that is not locked, the best paid first,
## in case not all of it fits.
func items_to_sell() -> Array[ItemDef]:
	var items: Array[ItemDef] = bay.input_items().filter(
			func(item: ItemDef) -> bool: return not is_locked(item.id))
	# Equal prices keep their order, so the result is always the same.
	var order: Array[ItemDef] = bay.input_items()
	items.sort_custom(func(a: ItemDef, b: ItemDef) -> bool:
			var difference: float = _unit_price(a, current_offer) - _unit_price(b, current_offer)
			return difference > 0.0 or (difference == 0.0 and order.find(a) < order.find(b)))
	return items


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
		"locked": _locked.map(func(item_id: StringName) -> String: return String(item_id)),
		# Text, because JSON numbers cannot hold every 64-bit value.
		"rng_seed": str(_rng.seed),
		"rng_state": str(_rng.state),
	}


## Saves from before his visits have nothing here: he waits
## until there is something to sell.
func load_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	_locked.clear()
	for item_id: String in SaveReader.get_texts(data, "locked"):
		if _buys(StringName(item_id)) and not is_locked(StringName(item_id)):
			_locked.append(StringName(item_id))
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


func _leave(unused_ticks: int = 0) -> void:
	var sale: TraderSale = TraderSale.new()
	sale.offer = current_offer
	sale.earned = _price_of_load(current_offer)
	sale.bonus = sale.earned.minus(_price_of_load(null))
	for item_id: StringName in bay.storage.item_ids():
		sale.counts[item_id] = bay.storage.count(item_id)
	# He is gone before the first signal, so no listener can see a visit that
	# was already paid.
	phase = Phase.AWAY
	_ticks_left = _to_ticks(visit_interval() - definition.docked_seconds) + unused_ticks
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
		sum = sum.plus(BigNumber.from_float(_unit_price(item, offer) * bay.storage.count(item_id)))
	return sum


func _unit_price(item: ItemDef, offer: ItemDef) -> float:
	return item.sell_value * (definition.offer_multiplier if item == offer else 1.0)


func _buys(item_id: StringName) -> bool:
	return bay.input_items().any(func(item: ItemDef) -> bool: return item.id == item_id)


func _roll_offer() -> ItemDef:
	if definition.offer_items.is_empty() or _rng.randf() >= definition.offer_chance:
		return null
	return definition.offer_items[_rng.randi_range(0, definition.offer_items.size() - 1)]


func _read_offer(data: Dictionary, key: String) -> ItemDef:
	return definition.find_offer_item(StringName(SaveReader.get_text(data, key)))


func _to_ticks(seconds: float) -> int:
	return maxi(1, SimMachine.seconds_to_ticks(seconds, _config.ticks_per_second))
