class_name AssemblerDef
extends MachineDef
## Stores inputs and crafts one selected recipe into an output tray.

## The first one is selected in a new game.
@export var recipes: Array[RecipeDef] = []
## How many of each input it can hold.
@export var input_storage: Array[ItemAmount] = []
## Limit for all items in the tray together.
@export var tray_capacity: int = 0
## Seconds between crafts, before research.
@export var craft_interval: float = 0.0


func consumed_items() -> Array[ItemDef]:
	var result: Array[ItemDef] = []
	for recipe: RecipeDef in recipes:
		for input: ItemAmount in recipe.inputs:
			if not result.has(input.item):
				result.append(input.item)
	return result


func produced_items() -> Array[ItemDef]:
	var result: Array[ItemDef] = []
	for recipe: RecipeDef in recipes:
		if not result.has(recipe.output.item):
			result.append(recipe.output.item)
	return result


## All recipes of a machine need the same number of items.
func consumed_count() -> int:
	var sum: int = 0
	for input: ItemAmount in recipes[0].inputs:
		sum += input.count
	return sum
