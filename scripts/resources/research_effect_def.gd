class_name ResearchEffectDef
extends Resource
## What one level of a research node adds to every machine of one type, to
## the equipment for space, to the trader, or to the whole ship.

enum Kind {
	SPAWN_RATE,  ## Percent of the normal pace.
	DOUBLE_SPAWN,  ## Percent chance of two items at once.
	SLIDER_RANGE,  ## Percent points the up chance may move away from 50%.
	INPUT_CAPACITY,  ## Items of each kind.
	OUTPUT_CAPACITY,  ## Items of each kind, or of all kinds if they share the space.
	AUTO_CRAFT,  ## Seconds between crafts, instead of the normal ones.
	HOSE_LENGTH,  ## Meters.
	DRILL_SPEED,  ## Percent of the normal pace.
	VISIT_INTERVAL,  ## Seconds less between the trader's visits.
	UNLOCK_TUBES,  ## Machines can be linked.
	SPLITTER_FILTERS,  ## Outputs can be limited to some items.
}

@export var kind: Kind = Kind.SPAWN_RATE
## Empty for effects on anything else.
@export var machine: MachineDef
## Only for effects in space.
@export var space: SpaceDef
## Only for effects on the trader.
@export var trader: TraderDef
## Whole numbers, so that nothing depends on rounding.
@export var amount_per_level: int = 0
@export var label_key: StringName


## Empty for effects on anything else.
func machine_id() -> StringName:
	return machine.id if machine != null else &""
