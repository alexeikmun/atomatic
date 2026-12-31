class_name TubeMenu
extends PanelContainer
## Opens over a tube that was clicked. Says what it carries and offers to remove it.

signal toggled(is_open: bool)

const _SCREEN_MARGIN: float = 12.0
const _POP_SECONDS: float = 0.12

var _network: LinkNetwork
## The tube it is about, or null while closed.
var _target: TubeTarget = null
var _is_refused: bool = false

@onready var _name: Label = %Name
@onready var _text: Label = %Text
@onready var _remove: Button = %RemoveButton


func _ready() -> void:
	hide()
	_remove.pressed.connect(_on_remove_pressed)


func bind(simulation: Simulation) -> void:
	_network = simulation.network
	_network.link_removed.connect(_on_link_removed)


func open(target: TubeTarget) -> void:
	close()
	_target = target
	_is_refused = false
	_target.hint_changed.connect(_refresh)
	show()
	_refresh()
	var point: Vector2 = get_viewport().get_camera_3d().unproject_position(target.label_point())
	var limit: Vector2 = get_viewport_rect().size - size - Vector2.ONE * _SCREEN_MARGIN
	position = (point - Vector2(size.x * 0.5, size.y)) \
			.clamp(Vector2.ONE * _SCREEN_MARGIN, limit).round()
	UiMotion.pop_in(self, _POP_SECONDS)
	toggled.emit(true)
	# After the pointer let go of it.
	_target.set_highlighted(true)


func is_open() -> bool:
	return _target != null


func close() -> void:
	if _target == null:
		return
	_target.hint_changed.disconnect(_refresh)
	_target.set_highlighted(false)
	_target = null
	hide()
	toggled.emit(false)


## A click anywhere else only closes it.
func _input(event: InputEvent) -> void:
	if _target != null and event.is_action_pressed(&"select") \
			and not get_global_rect().has_point((event as InputEventMouseButton).position):
		get_viewport().set_input_as_handled()
		close()


func _unhandled_key_input(event: InputEvent) -> void:
	if _target != null and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _refresh() -> void:
	_name.text = _target.name_text()
	_text.text = tr(&"TUBE_NO_ROOM") if _is_refused else _target.hint_text()
	_text.theme_type_variation = &"WarningLabel" if _is_refused else &"SmallLabel"
	reset_size()


## If its items fit nowhere, it stays and says why.
func _on_remove_pressed() -> void:
	if not _network.remove(_target.link):
		_is_refused = true
		_refresh()
		UiMotion.shake(self)


func _on_link_removed(link: LinkSim) -> void:
	if _target != null and _target.link == link:
		close()
