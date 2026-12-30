class_name Wallet
extends RefCounted
## The player's alien money.

signal changed

var coins: BigNumber
var total_earned: BigNumber = BigNumber.zero()


func _init(starting_coins: BigNumber) -> void:
	coins = starting_coins


func can_afford(cost: BigNumber) -> bool:
	return coins.is_at_least(cost)


func earn(amount: BigNumber) -> void:
	coins = coins.plus(amount)
	total_earned = total_earned.plus(amount)
	changed.emit()


## Pays the cost, or does nothing and returns false if there is not enough.
func try_spend(cost: BigNumber) -> bool:
	if not can_afford(cost):
		return false
	coins = coins.minus(cost)
	changed.emit()
	return true


func save_state() -> Dictionary:
	return {
		"coins": coins.to_save_string(),
		"total_earned": total_earned.to_save_string(),
	}


func load_state(data: Dictionary) -> void:
	coins = _read_amount(data, "coins", coins)
	total_earned = _read_amount(data, "total_earned", total_earned)
	changed.emit()


func _read_amount(data: Dictionary, key: String, fallback: BigNumber) -> BigNumber:
	var amount: BigNumber = BigNumber.from_save_string(SaveReader.get_text(data, key))
	return fallback if amount == null or amount.is_negative() else amount
