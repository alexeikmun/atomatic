class_name SidePointer
extends Control
## The small triangle on a panel's left edge. It covers the panel's rim, so both
## look like one shape.

const _LINE_WIDTH: float = 4.0

@export var fill: Color
@export var line: Color


func _draw() -> void:
	var tip: Vector2 = Vector2(0.0, size.y * 0.5)
	draw_colored_polygon([Vector2(size.x, 0.0), tip, size], fill)
	draw_polyline([Vector2(size.x - _LINE_WIDTH, 0.0), tip,
			Vector2(size.x - _LINE_WIDTH, size.y)], line, _LINE_WIDTH, true)
