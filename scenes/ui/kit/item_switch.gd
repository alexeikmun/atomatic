class_name ItemSwitch
extends PanelContainer
## Chooses one of a few items. A highlight slides to the chosen one.

signal item_chosen(index: int)

const _SLIDE_SECONDS: float = 0.15

@export var option_scene: PackedScene

var _options: Array[SwitchOption] = []
var _selected: int = 0
var _slide: Tween

@onready var _highlight: Panel = %Highlight
@onready var _row: HBoxContainer = %Options


func _ready() -> void:
	_row.sort_children.connect(_place_highlight)


func show_items(items: Array[ItemDef]) -> void:
	for option: SwitchOption in _options:
		option.queue_free()
	_options.clear()
	for i: int in items.size():
		var option: SwitchOption = option_scene.instantiate() as SwitchOption
		_row.add_child(option)
		option.show_item(items[i])
		option.pressed.connect(item_chosen.emit.bind(i))
		_options.append(option)


## Only shows the choice. It does not emit item_chosen.
func select(index: int) -> void:
	var is_change: bool = index != _selected
	_selected = index
	for i: int in _options.size():
		_options[i].set_selected(i == index)
	if is_change and is_visible_in_tree():
		_slide_highlight()
	else:
		_place_highlight()


func _slide_highlight() -> void:
	if _slide != null:
		_slide.kill()
	_slide = create_tween()
	_slide.tween_property(_highlight, ^"position", _options[_selected].position, _SLIDE_SECONDS) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _place_highlight() -> void:
	if _options.is_empty():
		return
	if _slide != null:
		_slide.kill()
	_highlight.position = _options[_selected].position
	_highlight.size = _options[_selected].size
