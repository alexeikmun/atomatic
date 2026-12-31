class_name ResearchFrame
extends Control
## The window's background: one outline around the body and the title tab on its
## top left, with a darker area inside.

const _RADIUS: float = 24.0
const _SLANT: float = 26.0
const _SLANT_RADIUS: float = 16.0
const _CORNER_STEPS: int = 8
const _EDGE_WIDTH: float = 4.0
const _GLOW_STEPS: int = 4
const _GLOW_WIDTH: float = 5.0
const _HEX_RADIUS: float = 34.0

@export var fill: Color
@export var edge: Color
@export var hex_line: Color
## Where the body starts.
@export var tab_height: float = 58.0
## Space between the outline and the darker area.
@export var inset: float = 11.0
@export var inner_style: StyleBox

var tab_width: float = 200.0:
	set(value):
		tab_width = value
		queue_redraw()


func _draw() -> void:
	var corners: Array[Vector3] = [
		Vector3(0.0, 0.0, _RADIUS),
		Vector3(tab_width, 0.0, _SLANT_RADIUS),
		Vector3(tab_width + _SLANT, tab_height, _SLANT_RADIUS),
		Vector3(size.x, tab_height, _RADIUS),
		Vector3(size.x, size.y, _RADIUS),
		Vector3(0.0, size.y, _RADIUS),
	]
	var outline: PackedVector2Array = []
	for i: int in corners.size():
		_add_corner(outline, corners[i - 1], corners[i], corners[(i + 1) % corners.size()])
	draw_colored_polygon(outline, fill)
	outline.append(outline[0])
	for i: int in range(_GLOW_STEPS, 0, -1):
		draw_polyline(outline, Color(edge, 0.05), _EDGE_WIDTH + _GLOW_WIDTH * i, true)
	draw_polyline(outline, edge, _EDGE_WIDTH, true)
	var inner: Rect2 = Rect2(0.0, tab_height, size.x, size.y - tab_height).grow(-inset)
	draw_style_box(inner_style, inner)
	_draw_hexagons(inner)


## A few faint cells in two corners.
func _draw_hexagons(area: Rect2) -> void:
	var step: Vector2 = Vector2(_HEX_RADIUS * 1.5, _HEX_RADIUS * sqrt(3.0))
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1),
			Vector2i(3, 0), Vector2i(1, 1)]:
		var offset: Vector2 = Vector2(cell.x, cell.y + 0.5 * (cell.x % 2)) * step \
				+ Vector2(1.3, 1.1) * _HEX_RADIUS
		_draw_hexagon(area.position + offset)
		_draw_hexagon(Vector2(area.position.x + offset.x, area.end.y - offset.y))


func _draw_hexagon(center: Vector2) -> void:
	var points: PackedVector2Array = []
	for i: int in 7:
		points.append(center + Vector2.from_angle(TAU * i / 6.0) * (_HEX_RADIUS - 2.0))
	draw_polyline(points, hex_line, 1.5, true)


## Corners are a position and a radius.
func _add_corner(
		outline: PackedVector2Array, before: Vector3, corner: Vector3, after: Vector3
) -> void:
	var tip: Vector2 = Vector2(corner.x, corner.y)
	var from: Vector2 = tip.move_toward(Vector2(before.x, before.y), corner.z)
	var to: Vector2 = tip.move_toward(Vector2(after.x, after.y), corner.z)
	for step: int in _CORNER_STEPS + 1:
		var weight: float = float(step) / _CORNER_STEPS
		outline.append(from.lerp(tip, weight).lerp(tip.lerp(to, weight), weight))
