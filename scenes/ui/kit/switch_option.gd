class_name SwitchOption
extends GameButton
## One choice of an ItemSwitch.

const _UNSELECTED_ALPHA: float = 0.5

@onready var _content: Control = %Content
@onready var _icon: ItemIcon = %Icon
@onready var _label: Label = %Label


func show_item(item: ItemDef) -> void:
	_icon.show_item(item)
	_label.text = item.name_key


func set_selected(is_selected: bool) -> void:
	_content.modulate.a = 1.0 if is_selected else _UNSELECTED_ALPHA
