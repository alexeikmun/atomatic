class_name RecipeDef
extends Resource
## Turns input items into one output item.

## Stable ID used by save files. Never change it once released.
@export var id: StringName
@export var name_key: StringName
@export var inputs: Array[ItemAmount] = []
@export var output: ItemAmount
## Seconds a craft takes. 0 finishes immediately.
@export var craft_time: float = 0.0
