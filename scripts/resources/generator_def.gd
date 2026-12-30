class_name GeneratorDef
extends MachineDef
## Spawns one of two items at random and sends it to a linked assembler.

@export var up_item: ItemDef
@export var down_item: ItemDef
@export var spawn_interval: float = 0.0
## Seconds an item spends in the tube.
@export var transit_time: float = 0.0
@export_range(0, 5) var max_bias_level: int = 0
## How far each level lets the up chance move away from 50%.
@export var bias_range_per_level: float = 0.0
