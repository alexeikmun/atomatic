class_name AssemblerDef
extends MachineDef
## Stores inputs and crafts recipes into an output tray.

@export var recipes: Array[RecipeDef] = []
## How many of each input it can hold.
@export var input_storage: Array[ItemAmount] = []
## Limit for all items in the tray together.
@export var tray_capacity: int = 0
