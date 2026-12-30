class_name HoverLabel
extends PanelContainer
## Floats over the hovered thing with its name and an optional note.

const _SCREEN_MARGIN: float = 12.0

var _target: Interactable = null

@onready var _name_label: Label = %NameLabel
@onready var _hint_label: Label = %HintLabel


func _ready() -> void:
	hide()


func _process(_delta: float) -> void:
	if visible:
		_follow_target()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_text()


func show_target(target: Interactable) -> void:
	if _target != null:
		_target.hint_changed.disconnect(_refresh_text)
	_target = target
	if _target != null:
		_target.hint_changed.connect(_refresh_text)
		_refresh_text()
		_follow_target()
	visible = _target != null


func _refresh_text() -> void:
	if _target == null:
		return
	_name_label.text = tr(_target.name_key)
	_hint_label.visible = not _target.hint_key.is_empty()
	_hint_label.text = tr(_target.hint_key) if _hint_label.visible else ""
	reset_size()


func _follow_target() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var anchor: Vector2 = camera.unproject_position(_target.label_point())
	var limit: Vector2 = get_viewport_rect().size - size - Vector2.ONE * _SCREEN_MARGIN
	position = (anchor - Vector2(size.x * 0.5, size.y)) \
			.clamp(Vector2.ONE * _SCREEN_MARGIN, limit).round()
