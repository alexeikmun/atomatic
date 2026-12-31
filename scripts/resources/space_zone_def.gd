class_name SpaceZoneDef
extends Resource
## A ring around the hatch with its own number and sizes of meteorites.

## Stable ID used by save files. Never change it once released.
@export var id: StringName
@export var count: int = 0
## From the hatch to the middle of where a meteorite drifts, in meters.
@export var min_distance: float = 0.0
@export var max_distance: float = 0.0
## Quarks in a new meteorite, in multiples of SpaceDef.amount_step.
@export var min_amount: int = 0
@export var max_amount: int = 0
