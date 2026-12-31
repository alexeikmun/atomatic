class_name GameConfig
extends Resource
## Root of all game data. Everything is looked up here by stable ID.

@export var ticks_per_second: int = 1
## Longest frame the simulation catches up on, so a freeze cannot snowball.
@export var max_catch_up_seconds: float = 0.0
@export var starting_coins: float = 0.0
## Debug builds always start with at least this many coins, also when they
## continue a saved game. 0 turns it off.
@export var debug_coins: float = 0.0
## Inventory slots at the start of a game.
@export var inventory_slots: int = 0
## Whether new games can link machines with tubes.
@export var tubes_unlocked: bool = false
@export var tube: TubeDef
@export var max_small_goals: int = 0
@export var items: Array[ItemDef] = []
## Everything that can be crafted, by hand or in a machine.
@export var recipes: Array[RecipeDef] = []
## Most units crafted by hand in a row, with the current one.
@export var hand_queue_limit: int = 0
@export var layout: ShipLayoutDef
@export var build_categories: Array[BuildCategoryDef] = []
## Machines the build menu only hints at. They cannot be bought.
@export var locked_machines: Array[MachineDef] = []
@export var goals: Array[GoalDef] = []
@export var research: ResearchTreeDef
@export var space: SpaceDef
@export var trader: TraderDef
@export var notices: NoticeDef


## Null if the ID is unknown.
func find_item(id: StringName) -> ItemDef:
	for item: ItemDef in items:
		if item.id == id:
			return item
	return null


## Null if the ID is unknown.
func find_recipe(id: StringName) -> RecipeDef:
	for recipe: RecipeDef in recipes:
		if recipe.id == id:
			return recipe
	return null


## Everything the trader buys.
func sellable_items() -> Array[ItemDef]:
	return items.filter(func(item: ItemDef) -> bool: return item.is_sellable)


## Known recipes come first.
func recipes_using(item_id: StringName) -> Array[RecipeDef]:
	var result: Array[RecipeDef] = []
	for is_known: bool in [true, false]:
		for recipe: RecipeDef in recipes:
			if recipe.is_known == is_known and recipe.uses(item_id):
				result.append(recipe)
	return result


## Null if the machine is not for sale.
func find_offer(machine_id: StringName) -> ShopOfferDef:
	for offer: ShopOfferDef in layout.offers:
		if offer.machine.id == machine_id:
			return offer
	return null


## Machines for sale in a category, in the order of the layout.
func offers_in(category_id: StringName) -> Array[ShopOfferDef]:
	return layout.offers.filter(func(offer: ShopOfferDef) -> bool:
		return offer.machine.category_id == category_id)


## Machines in a category that are only hinted at.
func locked_in(category_id: StringName) -> Array[MachineDef]:
	return locked_machines.filter(func(machine: MachineDef) -> bool:
		return machine.category_id == category_id)


## Categories with anything to show, in their order.
func used_build_categories() -> Array[BuildCategoryDef]:
	var result: Array[BuildCategoryDef] = build_categories.filter(
			func(category: BuildCategoryDef) -> bool:
				return tube.category_id == category.id or not (
						offers_in(category.id).is_empty() and locked_in(category.id).is_empty()))
	result.sort_custom(func(a: BuildCategoryDef, b: BuildCategoryDef) -> bool:
		return a.order < b.order)
	return result
