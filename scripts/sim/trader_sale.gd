class_name TraderSale
extends RefCounted
## What the trader took on one visit, and what he paid.

var counts: Dictionary[StringName, int] = {}
var earned: BigNumber = BigNumber.zero()
## What he paid double for, or null.
var offer: ItemDef = null
## The part of the coins that is only there because of the offer.
var bonus: BigNumber = BigNumber.zero()


func total() -> int:
	var sum: int = 0
	for item_id: StringName in counts:
		sum += counts[item_id]
	return sum
