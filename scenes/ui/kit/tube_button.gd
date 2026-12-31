class_name TubeButton
extends GameButton
## Connects a tube to an output, or removes the one that is there.

@export var connect_icon: Texture2D
@export var remove_icon: Texture2D


func show_tube(has_tube: bool) -> void:
	icon = remove_icon if has_tube else connect_icon
	tooltip_text = "TUBE_REMOVE_TOOLTIP" if has_tube else "TUBE_CONNECT_TOOLTIP"
