class_name HeaderTab
extends MarginContainer
## A panel's title tab with a slanted right end. It grows with its text. Its top
## and left edges sit under the panel's rim, which hides where they meet.
## Colors come from the theme type "HeaderTab".

const _TYPE: StringName = &"HeaderTab"
const _SLANT: float = 24.0
const _LINE_WIDTH: float = 3.0
const _SHADOW_OFFSET: Vector2 = Vector2(2.0, 4.0)
const _CORNER_STEPS: int = 8
## Follows the middle of the panel's rim.
const _PANEL_RADIUS: float = 24.0


func _draw() -> void:
	var outline: PackedVector2Array = []
	for step: int in _CORNER_STEPS + 1:
		var angle: float = PI + PI * 0.5 * step / _CORNER_STEPS
		outline.append(Vector2.ONE * _PANEL_RADIUS + Vector2.from_angle(angle) * _PANEL_RADIUS)
	outline.append(Vector2(size.x, 0))
	# The line runs along the slanted and lower edges only.
	var line_start: int = outline.size() - 1
	_add_corner(outline, Vector2(size.x, 0), Vector2(size.x - _SLANT, size.y),
			Vector2(0, size.y), 14.0)
	outline.append(Vector2(0, size.y))

	var top: Color = get_theme_color(&"top_color", _TYPE)
	var bottom: Color = get_theme_color(&"bottom_color", _TYPE)
	var shadow: PackedVector2Array = []
	var colors: PackedColorArray = []
	for point: Vector2 in outline:
		shadow.append(point + _SHADOW_OFFSET)
		colors.append(top.lerp(bottom, point.y / size.y))
	draw_colored_polygon(shadow, get_theme_color(&"shadow_color", _TYPE))
	draw_polygon(outline, colors)
	draw_polyline(outline.slice(line_start), get_theme_color(&"line_color", _TYPE),
			_LINE_WIDTH, true)


## Appends a rounded corner between two edges.
func _add_corner(
		outline: PackedVector2Array, before: Vector2, corner: Vector2, after: Vector2,
		radius: float
) -> void:
	var from: Vector2 = corner.move_toward(before, radius)
	var to: Vector2 = corner.move_toward(after, radius)
	for step: int in _CORNER_STEPS + 1:
		var weight: float = float(step) / _CORNER_STEPS
		outline.append(from.lerp(corner, weight).lerp(corner.lerp(to, weight), weight))
