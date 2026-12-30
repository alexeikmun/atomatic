class_name GameConfig
extends Resource
## Root of all game data. Everything is looked up here by stable ID.

@export var ticks_per_second: int = 1
## Longest frame the simulation catches up on, so a freeze cannot snowball.
@export var max_catch_up_seconds: float = 0.0
@export var starting_coins: float = 0.0
## Inventory slots at the start of a game.
@export var inventory_slots: int = 0
## Whether new games can link machines with tubes.
@export var tubes_unlocked: bool = false
@export var tube: TubeDef
@export var max_small_goals: int = 0
@export var items: Array[ItemDef] = []
@export var layout: ShipLayoutDef
@export var goals: Array[GoalDef] = []


## Null if the ID is unknown.
func find_item(id: StringName) -> ItemDef:
	for item: ItemDef in items:
		if item.id == id:
			return item
	return null


## Null if the machine is not for sale.
func find_offer(machine_id: StringName) -> ShopOfferDef:
	for offer: ShopOfferDef in layout.offers:
		if offer.machine.id == machine_id:
			return offer
	return null
