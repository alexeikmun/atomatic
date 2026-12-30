class_name AssemblerDef
extends MachineDef
## Stores inputs and crafts one selected recipe into an output tray.

## The first one is selected in a new game.
@export var recipes: Array[RecipeDef] = []
## How many of each input it can hold.
@export var input_storage: Array[ItemAmount] = []
## Limit for all items in the tray together.
@export var tray_capacity: int = 0
