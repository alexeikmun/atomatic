class_name GeneratorDef
extends MachineDef
## Spawns one of two items at random and keeps it in its storage.

@export var up_item: ItemDef
@export var down_item: ItemDef
@export var spawn_interval: float = 0.0
## How many of each item it can hold.
@export var storage: Array[ItemAmount] = []
@export_range(0, 5) var max_bias_level: int = 0
## How far each level lets the up chance move away from 50%.
@export var bias_range_per_level: float = 0.0


func produced_items() -> Array[ItemDef]:
	return [up_item, down_item]
