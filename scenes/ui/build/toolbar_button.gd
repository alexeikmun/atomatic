class_name ToolbarButton
extends GameButton
## A button of the bottom toolbar: icon, name and the key that presses it.

const _INK: Color = Color(0.11, 0.13, 0.24)
const _TEXT: Color = Color(1.0, 0.965, 0.902)

@onready var _content: Control = %Content
@onready var _icon: TextureRect = %Icon
@onready var _name: Label = %Name


func _ready() -> void:
	super()
	_content.minimum_size_changed.connect(_fit_content)
	_fit_content()


## Fills it with the bright color while what it opened is open.
func set_active(is_active: bool) -> void:
	set_pressed_no_signal(is_active)
	# Dark on the bright fill.
	_icon.self_modulate = _INK if is_active else Color.WHITE
	_name.add_theme_color_override(&"font_color", _INK if is_active else _TEXT)


## A button only makes room for its own text and icon, not for its children.
func _fit_content() -> void:
	custom_minimum_size = _content.get_combined_minimum_size() \
			+ get_theme_stylebox(&"normal").get_minimum_size()
