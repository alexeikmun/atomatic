class_name Shop
extends RefCounted
## Prices and purchases. The simulation places what is bought.

signal purchased(offer: ShopOfferDef, slot_id: StringName)

enum BuyResult { OK, UNKNOWN_MACHINE, SOLD_OUT, NOT_ENOUGH_COINS }

var _config: GameConfig
var _wallet: Wallet
## Copies owned, by machine ID.
var _owned: Dictionary[StringName, int] = {}


func _init(config: GameConfig, wallet: Wallet) -> void:
	_config = config
	_wallet = wallet


func owned_count(machine_id: StringName) -> int:
	return _owned.get(machine_id, 0)


func is_sold_out(offer: ShopOfferDef) -> bool:
	return owned_count(offer.machine.id) >= offer.slot_ids.size()


## Cost of the next copy.
func next_cost(offer: ShopOfferDef) -> BigNumber:
	var growth: BigNumber = BigNumber.from_float(offer.cost_growth)
	return BigNumber.from_float(offer.base_cost) \
			.times(growth.to_power(owned_count(offer.machine.id)))


## What buy() would return right now.
func check_buy(machine_id: StringName) -> BuyResult:
	var offer: ShopOfferDef = _config.find_offer(machine_id)
	if offer == null:
		return BuyResult.UNKNOWN_MACHINE
	if is_sold_out(offer):
		return BuyResult.SOLD_OUT
	if not _wallet.can_afford(next_cost(offer)):
		return BuyResult.NOT_ENOUGH_COINS
	return BuyResult.OK


func buy(machine_id: StringName) -> BuyResult:
	var result: BuyResult = check_buy(machine_id)
	if result != BuyResult.OK:
		return result
	var offer: ShopOfferDef = _config.find_offer(machine_id)
	_wallet.try_spend(next_cost(offer))
	purchased.emit(offer, claim_next_slot(offer))
	return result


## Counts one more copy as owned and returns the slot it goes into.
func claim_next_slot(offer: ShopOfferDef) -> StringName:
	var index: int = owned_count(offer.machine.id)
	_owned[offer.machine.id] = index + 1
	return offer.slot_ids[index]
