class_name ResearchToast
extends PanelContainer
## Says for a moment that a research is done.

const _SHOW_SECONDS: float = 3.5
const _FADE_SECONDS: float = 0.3

var _tween: Tween

@onready var _icon: TextureRect = %Icon
@onready var _label: Label = %Label


func _ready() -> void:
	hide()


func show_completed(node: ResearchNodeDef, level: int) -> void:
	_icon.texture = node.icon
	var key: StringName = &"RESEARCH_TOAST_LEVEL" if node.max_level > 1 else &"RESEARCH_TOAST"
	_label.text = tr(key).format({"name": tr(node.name_key), "level": level})
	reset_size()
	if _tween != null:
		_tween.kill()
	show()
	UiMotion.pop_in(self)
	_tween = create_tween()
	_tween.tween_interval(_SHOW_SECONDS)
	_tween.tween_property(self, ^"modulate:a", 0.0, _FADE_SECONDS)
	_tween.tween_callback(hide)
