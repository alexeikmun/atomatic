class_name FlaskIcon
extends TextureRect
## The research flask, with rising bubbles.

## The size the picture was drawn for.
const _DRAWN_SIZE: float = 34.0
const _BUBBLES: int = 4
const _FROM: Vector2 = Vector2(17.0, 27.0)
const _RISE: float = 27.0
const _COLOR: Color = Color(0.86, 0.72, 1.0)

# A burst rises from the neck, over the edge of the picture.
const _BURST_BUBBLES: int = 7
const _BURST_SECONDS: float = 1.1
const _BURST_FROM: Vector2 = Vector2(17.0, 4.0)
const _BURST_RISE: float = 34.0
const _BURST_COLOR: Color = Color(0.55, 0.95, 1.0)

## Off while it shows another picture.
var is_bubbling: bool = true:
	set(value):
		is_bubbling = value
		queue_redraw()

var _time: float = 0.0
var _burst_age: float = INF


## A few big bubbles, once.
func burst() -> void:
	_burst_age = 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta * 0.3
		_burst_age += delta
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * size.y / _DRAWN_SIZE)
	for i: int in _BUBBLES if is_bubbling else 0:
		var age: float = fposmod(_time + float(i) / _BUBBLES, 1.0)
		# They sway, but less in the narrow neck.
		var sway: float = sin(age * 9.0 + i * 2.0) * lerpf(5.0, 1.6, minf(age * 2.0, 1.0))
		var place: Vector2 = _FROM + Vector2(sway, -_RISE * age)
		draw_circle(place, 1.1 + 0.35 * (i % 3), Color(_COLOR, minf(1.0, (1.0 - age) * 3.0)),
				true, -1.0, true)
	for i: int in _BURST_BUBBLES:
		# One after another.
		var age: float = _burst_age / _BURST_SECONDS * 1.5 - 0.5 * i / _BURST_BUBBLES
		if age <= 0.0 or age >= 1.0:
			continue
		var spread: float = (float(i * 3 % _BURST_BUBBLES) / (_BURST_BUBBLES - 1) - 0.5) * 26.0
		var place: Vector2 = _BURST_FROM + Vector2(
				spread * age + sin(age * 8.0 + i) * 1.5, -_BURST_RISE * age * (1.4 - 0.4 * age))
		var fade: float = minf(1.0, (1.0 - age) * 2.5)
		var radius: float = (2.0 + 0.8 * (i % 3)) * minf(1.0, age * 5.0)
		draw_circle(place, radius, Color(_BURST_COLOR, 0.35 * fade), true, -1.0, true)
		draw_arc(place, radius, 0.0, TAU, 20, Color(_BURST_COLOR, fade), 1.0, true)
