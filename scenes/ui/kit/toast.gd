class_name Toast
extends PanelContainer
## Says something for a moment at the top of the screen.

const _SHOW_SECONDS: float = 3.5
## Problems stay longer, because they take more reading.
const _PROBLEM_SECONDS: float = 6.0
const _FADE_SECONDS: float = 0.3
## Longer texts get a second line, so they fit between the goals and the coins.
const _MAX_TEXT_WIDTH: float = 480.0

@export var done_mark: Texture2D
@export var problem_mark: Texture2D

var _tween: Tween

@onready var _icon: TextureRect = %Icon
@onready var _label: Label = %Label
@onready var _mark: TextureRect = %Mark


func _ready() -> void:
	hide()


## The icon may be null.
func show_done(icon: Texture2D, text: String) -> void:
	_show(icon, text, done_mark, _SHOW_SECONDS)


func show_problem(icon: Texture2D, text: String) -> void:
	_show(icon, text, problem_mark, _PROBLEM_SECONDS)


func _show(icon: Texture2D, text: String, mark: Texture2D, seconds: float) -> void:
	_icon.texture = icon
	_icon.visible = icon != null
	_mark.texture = mark
	var width: float = minf(_MAX_TEXT_WIDTH, ceilf(_label.get_theme_font(&"font").get_string_size(
			text, HORIZONTAL_ALIGNMENT_LEFT, -1, _label.get_theme_font_size(&"font_size")).x) + 1.0)
	# The width comes first, or the height would be for one letter per line.
	_label.custom_minimum_size.x = width
	_label.size = Vector2(width, 0.0)
	_label.text = text
	reset_size()
	if _tween != null:
		_tween.kill()
	show()
	UiMotion.pop_in(self)
	_tween = create_tween()
	_tween.tween_interval(seconds)
	_tween.tween_property(self, ^"modulate:a", 0.0, _FADE_SECONDS)
	_tween.tween_callback(hide)
