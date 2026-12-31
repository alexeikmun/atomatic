class_name FlaskIcon
extends TextureRect
## The research flask, with bubbles that rise faster while it is busy.

## The size the picture was drawn for.
const _DRAWN_SIZE: float = 34.0
const _BUBBLES: int = 4
const _FROM: Vector2 = Vector2(17.0, 27.0)
const _RISE: float = 27.0
const _COLOR: Color = Color(0.86, 0.72, 1.0)

var is_busy: bool = false

var _time: float = 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta * (0.9 if is_busy else 0.3)
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * size.y / _DRAWN_SIZE)
	for i: int in _BUBBLES:
		var age: float = fposmod(_time + float(i) / _BUBBLES, 1.0)
		# They sway, but less in the narrow neck.
		var sway: float = sin(age * 9.0 + i * 2.0) * lerpf(5.0, 1.6, minf(age * 2.0, 1.0))
		var place: Vector2 = _FROM + Vector2(sway, -_RISE * age)
		draw_circle(place, 1.1 + 0.35 * (i % 3), Color(_COLOR, minf(1.0, (1.0 - age) * 3.0)),
				true, -1.0, true)
