class_name CategoryButton
extends ToolbarButton
## Opens the menu of one build category. A locked one shows a padlock.

const _LOCKED_ALPHA: float = 0.5

@export var locked_icon: Texture2D

var category: BuildCategoryDef

var _number: int = 0

@onready var _key_cap: Control = %KeyCap


## A number of 0 means that no key opens it.
func show_category(new_category: BuildCategoryDef, number: int, is_locked: bool) -> void:
	category = new_category
	_number = number
	_name.text = category.name_key
	_icon.texture = locked_icon if is_locked else category.icon
	_content.modulate.a = _LOCKED_ALPHA if is_locked else 1.0
	disabled = is_locked
	(%Key as Label).text = str(number)
	show_state(false, false)


func show_state(is_active: bool, is_menu_open: bool) -> void:
	set_active(is_active)
	# Numbers belong to the cards while a menu is open.
	_key_cap.visible = _number > 0 and not disabled and not is_menu_open
