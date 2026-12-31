class_name ResearchEffectDef
extends Resource
## What one level of a research node adds to every machine of one type.

enum Kind {
	SPAWN_RATE,  ## Percent of the normal pace.
	DOUBLE_SPAWN,  ## Percent chance of two items at once.
	SLIDER_RANGE,  ## Percent points the up chance may move away from 50%.
	INPUT_CAPACITY,  ## Items of each kind.
	OUTPUT_CAPACITY,  ## Items of each kind, or of all kinds if they share the space.
	AUTO_CRAFT,  ## Seconds between automatic crafts.
}

@export var kind: Kind = Kind.SPAWN_RATE
@export var machine: MachineDef
## Whole numbers, so that nothing depends on rounding.
@export var amount_per_level: int = 0
@export var label_key: StringName
