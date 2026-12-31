class_name SpaceButton
extends ToolbarButton
## Leaves the ship, or goes back to it.

@export var space_icon: Texture2D
@export var ship_icon: Texture2D


func show_outside(is_outside: bool) -> void:
	_icon.texture = ship_icon if is_outside else space_icon
	_name.text = &"SPACE_BACK" if is_outside else &"SPACE_BUTTON"
	set_active(false)
