class_name ItemIcon
extends Control
## A particle drawn as a colored disc with its symbol. One made of other items
## is a glass bubble with them inside. A ghost is only an outline and stands for
## something missing.

const _SYMBOL_COLOR: Color = Color(0.08, 0.07, 0.15)
const _BADGE_TEXT_COLOR: Color = Color(1.0, 0.965, 0.902)
## In parts of the icon's radius.
const _PART_DISTANCE: float = 0.42
const _PART_RADIUS: float = 0.4
const _BADGE_RADIUS: float = 0.4
const _MIN_BADGE_PIXELS: float = 6.5

## Adds a rim and a highlight, like a shiny ball.
@export var is_glossy: bool = false

var _item: ItemDef
var _is_ghost: bool = false


func show_item(item: ItemDef, is_ghost: bool = false) -> void:
	_item = item
	_is_ghost = is_ghost
	queue_redraw()


func _draw() -> void:
	if _item == null:
		return
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - 2.0
	if not _is_ghost and not _item.parts.is_empty():
		_draw_bubble(center, radius)
		return
	if _is_ghost:
		draw_arc(center, radius - 1.0, 0.0, TAU, 40, Color(_item.color, 0.55), 2.5, true)
	else:
		draw_circle(center, radius, _item.color, true, -1.0, true)
		if is_glossy:
			_draw_gloss(center, radius)
	_draw_symbol(center, roundi(radius * 1.15),
			Color(_item.color, 0.8) if _is_ghost else _SYMBOL_COLOR)


func _draw_symbol(center: Vector2, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	if is_glossy or not _item.parts.is_empty():
		font = get_theme_font(&"font", &"GlossyIcon")
	var symbol: String = tr(_item.symbol_key)
	var text_size: Vector2 = font.get_string_size(
			symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline: float = center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(center.x - text_size.x * 0.5, baseline), symbol,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _draw_bubble(center: Vector2, radius: float) -> void:
	draw_circle(center, radius, Color(_item.color.darkened(0.55), 0.75), true, -1.0, true)
	for i: int in _item.parts.size():
		var part: ItemDef = _item.parts[i] as ItemDef
		var angle: float = -PI * 0.5 + TAU * i / _item.parts.size()
		var place: Vector2 = center + Vector2.from_angle(angle) * radius * _PART_DISTANCE
		_draw_ball(place, radius * _PART_RADIUS, part.color)
	var line: float = maxf(1.5, radius * 0.09)
	draw_arc(center, radius - line * 0.5, 0.0, TAU, 48, _item.color.lightened(0.3), line, true)
	draw_arc(center, radius * 0.8, PI * 1.08, PI * 1.38, 12, Color(1.0, 1.0, 1.0, 0.7),
			radius * 0.1, true)
	var badge: float = maxf(_MIN_BADGE_PIXELS, radius * _BADGE_RADIUS)
	var corner: Vector2 = center + Vector2(-1.0, 1.0) * (radius * 1.05 - badge * 0.9)
	draw_circle(corner, badge, _item.color.lightened(0.3), true, -1.0, true)
	draw_circle(corner, badge - maxf(1.0, radius * 0.06), _SYMBOL_COLOR, true, -1.0, true)
	_draw_symbol(corner - Vector2(0.0, badge * 0.08), roundi(badge * 1.6), _BADGE_TEXT_COLOR)


func _draw_ball(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center, radius, color.darkened(0.25), true, -1.0, true)
	draw_circle(center - Vector2(0.0, radius * 0.08), radius * 0.86, color, true, -1.0, true)
	draw_circle(center + Vector2(-0.32, -0.42) * radius, radius * 0.2,
			Color(1.0, 1.0, 1.0, 0.75), true, -1.0, true)


func _draw_gloss(center: Vector2, radius: float) -> void:
	draw_circle(center + Vector2(0.0, radius * 0.08), radius * 0.86,
			_item.color.darkened(0.12), true, -1.0, true)
	draw_circle(center - Vector2(0.0, radius * 0.04), radius * 0.82,
			_item.color.lightened(0.12), true, -1.0, true)
	draw_arc(center, radius * 0.68, PI * 1.1, PI * 1.45, 12,
			Color(1.0, 1.0, 1.0, 0.75), radius * 0.16, true)
