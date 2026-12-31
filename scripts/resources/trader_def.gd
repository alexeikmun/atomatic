class_name TraderDef
extends Resource
## When the trader comes and what he offers. Prices are in the items.

## The space in his ship.
@export var bay: LoadingBayDef
@export_group("Visits")
## Seconds from one arrival to the next, without research.
@export var visit_interval: float = 0.0
@export var docked_seconds: float = 0.0
## Seconds from the first item in the inventory that he buys to his first
## visit.
@export var first_visit_delay: float = 0.0
## The countdown is a warning from here on.
@export var warning_seconds: float = 0.0
@export_group("Offers")
## Chance from 0 to 1 that a visit has an offer.
@export var offer_chance: float = 0.0
@export var offer_multiplier: float = 1.0
## Items that may be in an offer, all with the same chance.
@export var offer_items: Array[ItemDef] = []


## Null if there are no offers for this item.
func find_offer_item(id: StringName) -> ItemDef:
	for item: ItemDef in offer_items:
		if item.id == id:
			return item
	return null
