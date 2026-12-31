class_name TubeChip
extends HBoxContainer
## One item a storage can send away, with its tube button.

signal pressed

@onready var _icon: ItemIcon = %Icon
@onready var _button: TubeButton = %TubeButton


func _ready() -> void:
	_button.pressed.connect(pressed.emit)


func show_item(item: ItemDef, has_tube: bool) -> void:
	_icon.show_item(item)
	_icon.tooltip_text = item.name_key
	_button.show_tube(has_tube)
