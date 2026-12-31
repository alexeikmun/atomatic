class_name TubeChip
extends HBoxContainer
## One tube that leaves a storage. Its button disconnects it.

signal pressed

@onready var _icon: ItemIcon = %Icon
@onready var _button: Button = %Button


func _ready() -> void:
	_button.pressed.connect(pressed.emit)


func show_link(link: LinkSim) -> void:
	_icon.visible = link.carried.size() == 1
	if _icon.visible:
		_icon.show_item(link.carried[0])
	_button.text = link.to.footprint.definition.name_key
