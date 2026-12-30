class_name ItemDef
extends Resource
## A kind of matter: quark, nucleon, electron...

## Stable ID used by save files. Never change it once released.
@export var id: StringName
@export var name_key: StringName
## Translation key of the short label, so color is never the only cue.
@export var symbol_key: StringName
@export var color: Color = Color.WHITE
## Coins paid per unit. 0 means the captors do not buy it.
@export var sell_value: float = 0.0
## Most that fit in one inventory slot.
@export var max_stack: int = 1


func is_sellable() -> bool:
	return sell_value > 0.0
