class_name CategoryButton
extends GameButton
## Opens the menu of one build category. A locked one shows a padlock.

const _INK: Color = Color(0.11, 0.13, 0.24)
const _TEXT: Color = Color(1.0, 0.965, 0.902)
const _LOCKED_ALPHA: float = 0.5

@export var locked_icon: Texture2D

var category: BuildCategoryDef

var _number: int = 0

@onready var _content: Control = %Content
@onready var _icon: TextureRect = %Icon
@onready var _name: Label = %Name
@onready var _key_cap: Control = %KeyCap


func _ready() -> void:
	super()
	_content.minimum_size_changed.connect(_fit_content)


## A number of 0 means that no key opens it.
func show_category(new_category: BuildCategoryDef, number: int, is_locked: bool) -> void:
	category = new_category
	_number = number
	_name.text = category.name_key
	_icon.texture = locked_icon if is_locked else category.icon
	_content.modulate.a = _LOCKED_ALPHA if is_locked else 1.0
	disabled = is_locked
	(%Key as Label).text = str(number)
	set_active(false, false)
	_fit_content()


func set_active(is_active: bool, is_menu_open: bool) -> void:
	set_pressed_no_signal(is_active)
	# Dark on the bright fill.
	_icon.self_modulate = _INK if is_active else Color.WHITE
	_name.add_theme_color_override(&"font_color", _INK if is_active else _TEXT)
	# Numbers belong to the cards while a menu is open.
	_key_cap.visible = _number > 0 and not disabled and not is_menu_open


## A button only makes room for its own text and icon, not for its children.
func _fit_content() -> void:
	custom_minimum_size = _content.get_combined_minimum_size() \
			+ get_theme_stylebox(&"normal").get_minimum_size()
