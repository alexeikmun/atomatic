class_name MachinePanel
extends GamePanel
## Base for the panels of machines that can be moved.

signal move_requested

## Between the title and the buttons beside it.
const _TITLE_GAP: float = 6.0

@onready var _header: Control = $Chrome/Header
@onready var _move_button: Button = %MoveButton
@onready var _least_width: float = custom_minimum_size.x


func _ready() -> void:
	super()
	_move_button.pressed.connect(move_requested.emit)
	_header.minimum_size_changed.connect(_make_room_for_title)
	_make_room_for_title()


## A long name makes the panel wider, so it never goes under the buttons.
func _make_room_for_title() -> void:
	custom_minimum_size.x = maxf(_least_width, _header.get_combined_minimum_size().x + _TITLE_GAP
			+ _move_button.get_combined_minimum_size().x - _move_button.offset_right)
