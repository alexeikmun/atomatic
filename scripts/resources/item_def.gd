class_name ItemDef
extends Resource
## A kind of matter: quark, nucleon, electron...

## Stable ID used by save files. Never change it once released.
@export var id: StringName
@export var name_key: StringName
@export var description_key: StringName
## Translation key of the short label, so color is never the only cue.
@export var symbol_key: StringName
@export var color: Color = Color.WHITE
## The items it is made of, shown inside its icon. Empty for elementary particles. Not typed as
## ItemDef, because a script that refers to itself here is never freed.
@export var parts: Array[Resource] = []
## Whether the trader buys it. He only wants nucleons and larger things.
@export var is_sellable: bool = false
## Coins paid per unit.
@export var sell_value: float = 0.0
## Most that fit in one inventory slot.
@export var max_stack: int = 1


## How many quarks of a meteorite it is worth.
func quark_count() -> int:
	return maxi(1, parts.size())

