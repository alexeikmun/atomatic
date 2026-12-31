class_name NoticeCard
extends PanelContainer
## One card that announces something. NoticeStack moves it and counts its time.

signal opened
signal closed

const _GOOD_COLOR: Color = Color(0.49, 0.94, 0.66)

var notice: Notice
## How much of its time is over, in seconds.
var age: float = 0.0
## Frames since it was made. Its height is only known after some.
var frames: int = 0

var _is_held: bool = false

@onready var _icon: TextureRect = %Icon
@onready var _heading: Label = %Heading
@onready var _title: Label = %Title
@onready var _detail: Label = %Detail
@onready var _text: Label = %Text
@onready var _changes: GridContainer = %Changes
@onready var _bar: MeterBar = %Bar


func _ready() -> void:
	(%CloseButton as Button).pressed.connect(closed.emit)


func show_notice(new_notice: Notice) -> void:
	notice = new_notice
	_icon.texture = notice.icon
	_heading.text = notice.heading
	_title.text = notice.title
	_detail.text = notice.detail
	_detail.visible = not notice.detail.is_empty()
	_text.text = notice.text
	_text.visible = not notice.text.is_empty()
	for change: PackedStringArray in notice.changes:
		var label: Label = _add_label(change[0], &"SmallLabel")
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var value: Label = _add_label(change[1], &"StrongLabel")
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.add_theme_color_override(&"font_color", _GOOD_COLOR)
	_changes.visible = not notice.changes.is_empty()


## Fills the bar. True when its time is over.
func advance(delta: float, seconds: float) -> bool:
	age += delta
	_bar.progress = age / maxf(seconds, 0.001)
	return age >= seconds


func is_under_mouse() -> bool:
	var hovered: Control = get_viewport().gui_get_hovered_control()
	return hovered != null and (hovered == self or is_ancestor_of(hovered))


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"select"):
		_is_held = true
		accept_event()
	elif event.is_action_released(&"select") and _is_held:
		_is_held = false
		accept_event()
		# Not if the mouse left it while the button was down.
		if Rect2(Vector2.ZERO, size).has_point((event as InputEventMouseButton).position):
			opened.emit()


func _add_label(text: String, style: StringName) -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.theme_type_variation = style
	label.text = text
	_changes.add_child(label)
	return label
