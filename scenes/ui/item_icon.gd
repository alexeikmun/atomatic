class_name ItemIcon
extends Control
## A particle drawn as a colored disc with its symbol. A ghost is only an
## outline and stands for something missing.

const _SYMBOL_COLOR: Color = Color(0.08, 0.07, 0.15)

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
	if _is_ghost:
		draw_arc(center, radius - 1.0, 0.0, TAU, 40, Color(_item.color, 0.55), 2.5, true)
	else:
		draw_circle(center, radius, _item.color, true, -1.0, true)
		if is_glossy:
			_draw_gloss(center, radius)
	var font: Font = get_theme_default_font()
	if is_glossy:
		font = get_theme_font(&"font", &"GlossyIcon")
	var font_size: int = roundi(radius * 1.15)
	var symbol: String = tr(_item.symbol_key)
	var text_size: Vector2 = font.get_string_size(
			symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline: float = center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(center.x - text_size.x * 0.5, baseline), symbol,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size,
			Color(_item.color, 0.8) if _is_ghost else _SYMBOL_COLOR)


func _draw_gloss(center: Vector2, radius: float) -> void:
	draw_circle(center + Vector2(0.0, radius * 0.08), radius * 0.86,
			_item.color.darkened(0.12), true, -1.0, true)
	draw_circle(center - Vector2(0.0, radius * 0.04), radius * 0.82,
			_item.color.lightened(0.12), true, -1.0, true)
	draw_arc(center, radius * 0.68, PI * 1.1, PI * 1.45, 12,
			Color(1.0, 1.0, 1.0, 0.75), radius * 0.16, true)
