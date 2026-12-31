class_name ProducerDef
extends MachineDef
## Makes one item at a steady pace into its own storage.

@export var item: ItemDef
@export var interval: float = 0.0
## How many of the item it can hold.
@export var storage: Array[ItemAmount] = []


func produced_items() -> Array[ItemDef]:
	return [item]
