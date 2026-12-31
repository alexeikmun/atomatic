class_name RecipeDef
extends Resource
## Turns input items into one output item.

## Stable ID used by save files. Never change it once released.
@export var id: StringName
@export var name_key: StringName
@export var inputs: Array[ItemAmount] = []
@export var output: ItemAmount
## Seconds a craft takes in a machine. 0 finishes immediately.
@export var craft_time: float = 0.0
## Whether the alien can make it without a machine.
@export var hand_craftable: bool = false
## Seconds one unit takes by hand.
@export var hand_craft_time: float = 0.0
## Unknown recipes are only hinted at and cannot be used.
@export var is_known: bool = true


func uses(item_id: StringName) -> bool:
	return inputs.any(func(input: ItemAmount) -> bool: return input.item.id == item_id)
