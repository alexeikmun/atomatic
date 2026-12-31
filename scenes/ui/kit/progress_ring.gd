class_name ProgressRing
extends Control
## A thin circle that fills clockwise from the top.

const _WIDTH: float = 3.0

@export var back_color: Color
@export var fill_color: Color

## From 0 to 1.
var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()


func _draw() -> void:
	var radius: float = (minf(size.x, size.y) - _WIDTH) * 0.5
	draw_arc(size * 0.5, radius, 0.0, TAU, 48, back_color, _WIDTH, true)
	if progress > 0.0:
		draw_arc(size * 0.5, radius, -PI * 0.5, -PI * 0.5 + TAU * progress, 48, fill_color,
				_WIDTH, true)
