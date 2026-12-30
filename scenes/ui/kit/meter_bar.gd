class_name MeterBar
extends Control
## A rounded progress bar. Its looks come from the theme type "MeterBar".

const _TYPE: StringName = &"MeterBar"
const _PADDING: float = 3.0

## From 0 to 1.
var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()


func _draw() -> void:
	draw_style_box(get_theme_stylebox(&"background", _TYPE), Rect2(Vector2.ZERO, size))
	if progress <= 0.0:
		return
	var area: Rect2 = Rect2(Vector2.ZERO, size).grow(-_PADDING)
	# Never narrower than its round ends.
	area.size.x = lerpf(area.size.y, area.size.x, progress)
	draw_style_box(get_theme_stylebox(&"fill", _TYPE), area)
