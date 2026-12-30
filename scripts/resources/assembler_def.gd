class_name AssemblerDef
extends MachineDef
## Stores inputs and crafts recipes into an output tray.

@export var recipes: Array[RecipeDef] = []
## Limit for each input item separately.
@export var input_capacity: int = 0
## Limit for all items in the tray together.
@export var tray_capacity: int = 0
