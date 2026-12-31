class_name CategoryButton
extends ToolbarButton
## Opens the menu of one build category. A locked one shows a padlock. One that
## appeared later glows once and has a badge until it is opened.

const _LOCKED_ALPHA: float = 0.5

@export var locked_icon: Texture2D

var category: BuildCategoryDef

var _number: int = 0
var _is_locked: bool = false
var _is_new: bool = false

@onready var _key_cap: Control = %KeyCap
@onready var _glow: GlowPulse = %Glow
@onready var _new_badge: Control = %NewBadge


## A number of 0 means that no key opens it.
func show_category(new_category: BuildCategoryDef, number: int, is_locked: bool) -> void:
	category = new_category
	_number = number
	_is_locked = is_locked
	_name.text = category.name_key
	_icon.texture = locked_icon if is_locked else category.icon
	(%Key as Label).text = str(number)
	set_unavailable(&"")


## Turns it off and says why, or turns it on again with an empty key.
func set_unavailable(reason_key: StringName) -> void:
	disabled = _is_locked or not reason_key.is_empty()
	_content.modulate.a = _LOCKED_ALPHA if disabled else 1.0
	tooltip_text = reason_key
	show_state(false, false)


## The glow waits for greet(), when the player can see it.
func show_new(is_new: bool) -> void:
	_is_new = is_new
	_new_badge.visible = is_new


func greet() -> void:
	if _is_new:
		UiMotion.bounce(self)
		_glow.pulse()


func show_state(is_active: bool, is_menu_open: bool) -> void:
	set_active(is_active)
	# Numbers belong to the cards while a menu is open.
	_key_cap.visible = _number > 0 and not disabled and not is_menu_open
