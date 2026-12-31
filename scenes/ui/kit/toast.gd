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
	_label.text = text
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size.x = 0.0
	if _label.get_minimum_size().x > _MAX_TEXT_WIDTH:
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label.custom_minimum_size.x = _MAX_TEXT_WIDTH
	reset_size()
	if _tween != null:
		_tween.kill()
	show()
	UiMotion.pop_in(self)
	_tween = create_tween()
	_tween.tween_interval(seconds)
	_tween.tween_property(self, ^"modulate:a", 0.0, _FADE_SECONDS)
	_tween.tween_callback(hide)
