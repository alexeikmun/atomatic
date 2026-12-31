class_name Shop
extends RefCounted
## Prices of the machines for sale and how many copies are owned.

var _wallet: Wallet
## Copies owned, by machine ID.
var _owned: Dictionary[StringName, int] = {}


func _init(wallet: Wallet) -> void:
	_wallet = wallet


func owned_count(machine_id: StringName) -> int:
	return _owned.get(machine_id, 0)


## Cost of the next copy.
func next_cost(offer: ShopOfferDef) -> BigNumber:
	var growth: BigNumber = BigNumber.from_float(offer.cost_growth)
	return BigNumber.from_float(offer.base_cost) \
			.times(growth.to_power(owned_count(offer.machine.id)))


func can_afford(offer: ShopOfferDef) -> bool:
	return _wallet.can_afford(next_cost(offer))


## Coins still needed for the next copy; zero if there are enough.
func missing_coins(offer: ShopOfferDef) -> BigNumber:
	return BigNumber.zero() if can_afford(offer) else next_cost(offer).minus(_wallet.coins)


## Counts one more copy as owned, which raises the next cost.
func add_copy(machine_id: StringName) -> void:
	_owned[machine_id] = owned_count(machine_id) + 1


func remove_copy(machine_id: StringName) -> void:
	_owned[machine_id] = maxi(0, owned_count(machine_id) - 1)
