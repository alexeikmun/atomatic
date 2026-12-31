class_name PortMarker
extends Control
## Floats above a port while tubes are connected, with the items that fit. An
## output is an arrow that points up, and an input a funnel that points down.

const _ICON_SIZE: float = 24.0
const _PADDING: float = 8.0
## Height of the pointed part.
const _TIP: float = 13.0
const _FILL: Color = Color(0.13, 0.12, 0.27, 0.94)
const _OUTPUT_COLOR: Color = Color(1.0, 0.83, 0.42)
const _INPUT_COLOR: Color = Color(0.5, 0.95, 1.0)
const _DARK_ALPHA: float = 0.3
const _AIMED_SCALE: float = 1.25
const _GAP: float = 8.0
const _SMALL_SCALE: float = 0.62
## Markers get smaller when a meter in the room takes fewer pixels than this.
const _FULL_SIZE_PIXELS: float = 80.0
const _MIN_SCALE: float = 0.6

@export var icon_scene: PackedScene
## Stands for all the items at once.
@export var anything_icon: Texture2D

var is_lit: bool = true:
	set(value):
		is_lit = value
		modulate.a = 1.0 if is_lit else _DARK_ALPHA
var is_aimed: bool = false:
	set(value):
		is_aimed = value
		z_index = 1 if is_aimed else 0
		queue_redraw()

## Smaller, for ports that are close together.
var is_small: bool = false

var _is_input: bool = false
var _mouth: Vector2


func show_port(port: PortDef) -> void:
	_is_input = port.is_input
	var count: int = maxi(1, port.items.size())
	size = Vector2(count * _ICON_SIZE + _PADDING * 2.0, _ICON_SIZE + _PADDING * 1.5 + _TIP)
	pivot_offset = Vector2(size.x * 0.5, size.y)
	var top: float = _PADDING * 0.8 if _is_input else _TIP + _PADDING * 0.6
	for i: int in count:
		var icon: Control = _anything() if port.items.is_empty() else _icon(port.items[i])
		icon.position = Vector2(_PADDING + i * _ICON_SIZE, top)


## Stands above this point of the room.
func place(camera: Camera3D, mouth: Vector3) -> void:
	visible = not camera.is_position_behind(mouth)
	_mouth = camera.unproject_position(mouth)
	var side: Vector2 = camera.unproject_position(mouth + camera.global_basis.x)
	var zoom: float = clampf(_mouth.distance_to(side) / _FULL_SIZE_PIXELS, _MIN_SCALE, 1.0)
	if is_small and not is_aimed:
		zoom *= _SMALL_SCALE
	scale = Vector2.ONE * zoom * (_AIMED_SCALE if is_aimed else 1.0)
	position = _mouth - Vector2(size.x * 0.5, size.y + _GAP * zoom)


## From the port or from this marker, whichever is closer.
func distance_to(point: Vector2) -> float:
	if not visible:
		return INF
	var middle: Vector2 = _mouth + Vector2.UP * (size.y * 0.5 + _GAP) * scale.y
	return minf(point.distance_to(_mouth), point.distance_to(middle))


func _draw() -> void:
	var color: Color = _INPUT_COLOR if _is_input else _OUTPUT_COLOR
	var middle: float = size.x * 0.5
	var points: PackedVector2Array
	if _is_input:
		points = [Vector2.ZERO, Vector2(size.x, 0.0), Vector2(size.x - 5.0, size.y - _TIP),
				Vector2(middle, size.y), Vector2(5.0, size.y - _TIP)]
	else:
		points = [Vector2(middle, 0.0), Vector2(size.x, _TIP), size, Vector2(0.0, size.y),
				Vector2(0.0, _TIP)]
	draw_colored_polygon(points, _FILL)
	points.append(points[0])
	draw_polyline(points, Color.WHITE if is_aimed else color, 3.0, true)
	# An arrow head in the tip.
	var from: float = size.y - _TIP - 1.0 if _is_input else _TIP + 1.0
	var to: float = size.y - 5.0 if _is_input else 5.0
	draw_colored_polygon([Vector2(middle - 7.0, from), Vector2(middle + 7.0, from),
			Vector2(middle, to)], color)


func _icon(item: ItemDef) -> Control:
	var icon: ItemIcon = icon_scene.instantiate() as ItemIcon
	icon.custom_minimum_size = Vector2.ONE * _ICON_SIZE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	icon.size = icon.custom_minimum_size
	icon.show_item(item)
	return icon


func _anything() -> Control:
	var icon: TextureRect = TextureRect.new()
	icon.texture = anything_icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	icon.size = Vector2.ONE * _ICON_SIZE
	return icon
