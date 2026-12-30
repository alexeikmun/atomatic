class_name InteractionPrompt
extends PanelContainer
## Bubble floating over the machine in reach, showing the key and its name.

const SCREEN_MARGIN: float = 12.0

var _target: Interactable = null

@onready var _key_label: Label = %KeyLabel
@onready var _action_label: Label = %ActionLabel


func _ready() -> void:
	hide()


func _process(_delta: float) -> void:
	if visible:
		_follow_target()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_text()


func show_target(target: Interactable) -> void:
	_target = target
	visible = target != null
	_refresh_text()


func _refresh_text() -> void:
	if _target == null:
		return
	_key_label.text = _interact_key_name()
	_action_label.text = tr(&"PROMPT_USE").format({"machine": tr(_target.name_key)})
	reset_size()


func _follow_target() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _target == null:
		return
	var anchor: Vector2 = camera.unproject_position(_target.global_position)
	var limit: Vector2 = get_viewport_rect().size - size - Vector2.ONE * SCREEN_MARGIN
	position = (anchor - Vector2(size.x * 0.5, size.y)) \
			.clamp(Vector2.ONE * SCREEN_MARGIN, limit).round()


## Name of the bound key on the player's actual keyboard layout.
func _interact_key_name() -> String:
	for event: InputEvent in InputMap.action_get_events(&"interact"):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			return OS.get_keycode_string(
					DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode))
	return ""
