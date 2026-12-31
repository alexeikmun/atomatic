class_name MenuPointer
extends Control
## The small triangle under a menu. It covers the menu's border, so both look
## like one shape.

@export var fill: Color
@export var line: Color


func _draw() -> void:
	var tip: Vector2 = Vector2(size.x * 0.5, size.y)
	draw_colored_polygon([Vector2.ZERO, Vector2(size.x, 0.0), tip], fill)
	draw_polyline([Vector2.ZERO, tip, Vector2(size.x, 0.0)], line, 1.0, true)
