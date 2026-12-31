class_name PortDef
extends Resource
## Where tubes can be connected to a machine.

## Stable ID used by save files. Never change it once released.
@export var id: StringName
## If off, items leave the machine here.
@export var is_input: bool = false
## What passes through it. Empty for anything.
@export var items: Array[ItemDef] = []
@export var max_tubes: int = 1


func accepts(item_id: StringName) -> bool:
	return items.is_empty() or items.any(func(item: ItemDef) -> bool: return item.id == item_id)
