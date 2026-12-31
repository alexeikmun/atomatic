class_name ResearchNodeDef
extends Resource
## Something to research, once or for several levels.

## Stable ID used by save files. Never change it once released.
@export var id: StringName
@export var name_key: StringName
@export var description_key: StringName
@export var icon: Texture2D
@export var tab_id: StringName
## Column and row in the tree.
@export var position: Vector2 = Vector2.ZERO
## If off, it is only hinted at and cannot be researched.
@export var is_known: bool = true
@export var max_level: int = 1
## Coins for the first level.
@export var base_cost: float = 0.0
## Each level costs this many times the one before.
@export var cost_growth: float = 1.0
## Time for each level.
@export var seconds: float = 0.0
@export var requirements: Array[ResearchRequirement] = []
@export var effects: Array[ResearchEffectDef] = []


## Whether to tell the player about levels. Unlocking a machine has none: a
## better one is another node, its next tier.
func shows_levels() -> bool:
	return is_known and not effects.is_empty()
