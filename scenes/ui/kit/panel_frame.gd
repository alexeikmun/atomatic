class_name PanelFrame
extends Control
## Draws a panel's glowing rounded border and its background in layers. The
## looks come from the theme type "PanelFrame".

const _TYPE: StringName = &"PanelFrame"
const _BORDER: float = 4.0
## How much of the darker lower edge shows, like a thick toy tile.
const _LIP: float = 4.0
const _LINE_INSET: float = 5.0


func _draw() -> void:
	var area: Rect2 = Rect2(Vector2.ZERO, size)
	var face: Rect2 = area.grow_side(SIDE_BOTTOM, -_LIP)
	draw_style_box(get_theme_stylebox(&"glow", _TYPE), area)
	draw_style_box(get_theme_stylebox(&"lip", _TYPE), area)
	draw_style_box(get_theme_stylebox(&"border", _TYPE), face)
	draw_style_box(get_theme_stylebox(&"background", _TYPE), face.grow(-_BORDER))
	draw_style_box(get_theme_stylebox(&"line", _TYPE), face.grow(-_BORDER - _LINE_INSET))
