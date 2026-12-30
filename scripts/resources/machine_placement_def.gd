class_name MachinePlacementDef
extends Resource
## A machine that is in the ship from the start.

## Stable ID used by save files. Never change it once released.
@export var instance_id: StringName
@export var machine: MachineDef
@export var slot_id: StringName
## Instance ID of the machine that receives this one's output, if any.
@export var feeds: StringName
