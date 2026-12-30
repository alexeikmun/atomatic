class_name GameButton
extends Button
## A button that shows the pointing glove while it can be pressed.

## Draws the icon right next to the centered text. The theme type must hide the
## built-in icon, which still reserves the space, and set "icon_tint" colors.
@export var is_icon_beside_text: bool = false

## Whether it squashes when pressed.
@export var is_squashy: bool = false


func _ready() -> void:
	if is_squashy:
		button_down.connect(UiMotion.press.bind(self))
		button_up.connect(UiMotion.release.bind(self))


## A button redraws whenever it is enabled or disabled.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAW:
		var shape: CursorShape = CURSOR_ARROW if disabled else CURSOR_POINTING_HAND
		if mouse_default_cursor_shape != shape:
			mouse_default_cursor_shape = shape
			# Otherwise a still mouse would keep the old pointer.
			get_viewport().update_mouse_cursor_state.call_deferred()


func _draw() -> void:
	if not is_icon_beside_text or icon == null:
		return
	var box: StyleBox = get_theme_stylebox(_style_name())
	var area: Rect2 = Rect2(Vector2.ZERO, size).grow_individual(
			-box.get_margin(SIDE_LEFT), -box.get_margin(SIDE_TOP),
			-box.get_margin(SIDE_RIGHT), -box.get_margin(SIDE_BOTTOM))
	var text_width: float = get_theme_font(&"font").get_string_size(
			atr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size(&"font_size")).x
	var icon_size: Vector2 = icon.get_size()
	var content_width: float = icon_size.x + get_theme_constant(&"h_separation") + text_width
	var corner: Vector2 = area.get_center() - Vector2(content_width, icon_size.y) * 0.5
	corner.x = maxf(corner.x, area.position.x)
	draw_texture(icon, corner, get_theme_color(&"icon_tint_disabled" if disabled else &"icon_tint"))


func _style_name() -> StringName:
	match get_draw_mode():
		DRAW_DISABLED:
			return &"disabled"
		DRAW_PRESSED, DRAW_HOVER_PRESSED:
			return &"pressed"
		_:
			return &"normal"
