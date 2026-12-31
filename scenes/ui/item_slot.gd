class_name ItemSlot
extends PanelContainer
## A box with an item's icon, amount and name. Can be dragged and dropped on.

signal stack_dropped(drag: StackDrag)
## Clicked without dragging.
signal clicked

const _FULL_COLOR: Color = Color(1.0, 0.76, 0.36)
const _DRAGGED_ALPHA: float = 0.35
const _PREVIEW_SIZE: Vector2 = Vector2(52.0, 52.0)

## Colors the border like the item inside.
@export var is_tinted: bool = false
## The look while selected. The normal one comes from the scene.
@export var selected_style: StringName

var is_selected: bool = false:
	set(value):
		is_selected = value
		theme_type_variation = selected_style if is_selected else _normal_style

## What dragging from here carries. Null if it cannot be dragged.
var drag: StackDrag = null:
	set(value):
		drag = value
		mouse_default_cursor_shape = CURSOR_ARROW if drag == null else CURSOR_POINTING_HAND
## Decides if a StackDrag may be dropped here. Unset means never.
var accepts: Callable

var _item: ItemDef
var _is_dragged: bool = false
var _is_held: bool = false

@onready var _normal_style: StringName = theme_type_variation
@onready var _content: Control = %Content
@onready var _icon: ItemIcon = %Icon
@onready var _amount: Label = %Amount
@onready var _name: Label = %Name


## Pass null to show an empty slot. A ghost stands for something missing.
func show_item(item: ItemDef, amount: String, is_ghost: bool = false, is_full: bool = false) -> void:
	_item = item
	_icon.show_item(item, is_ghost)
	_amount.text = amount
	_amount.modulate = _FULL_COLOR if is_full else Color.WHITE
	_name.text = "" if item == null else tr(item.name_key)
	tooltip_text = _name.text
	if is_tinted:
		_tint_border()


func _gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse == null or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if mouse.pressed:
		_is_held = true
	elif _is_held:
		_is_held = false
		clicked.emit()


func hide_name() -> void:
	_name.hide()


func _tint_border() -> void:
	remove_theme_stylebox_override(&"panel")
	if _item == null:
		return
	var box: StyleBoxFlat = get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat
	box.border_color = box.border_color.lerp(_item.color, 0.55)
	add_theme_stylebox_override(&"panel", box)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if drag == null or _item == null:
		return null
	var preview: Control = Control.new()
	var icon: ItemIcon = _icon.duplicate() as ItemIcon
	preview.add_child(icon)
	icon.set_anchors_preset(Control.PRESET_TOP_LEFT)
	icon.size = _PREVIEW_SIZE
	icon.position = -_PREVIEW_SIZE * 0.5
	icon.show_item(_item)
	set_drag_preview(preview)
	_is_dragged = true
	_is_held = false
	_content.modulate.a = _DRAGGED_ALPHA
	return drag


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is StackDrag and accepts.is_valid() and accepts.call(data)


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	stack_dropped.emit(data as StackDrag)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _is_dragged:
		_is_dragged = false
		_content.modulate.a = 1.0
