class_name ResearchLink
extends Node2D
## A tube from one research node to another. Light flows through it once its
## requirement is met. A dashed one leads to something unknown.

const _BEND: float = 26.0
const _BEND_STEPS: int = 8
const _FILL_SECONDS: float = 0.5
const _PULSE_SECONDS: float = 0.7
const _DASH: float = 9.0
const _SOCKET: Vector2 = Vector2(9.0, 24.0)

@export var socket_color: Color
@export var dash_color: Color
@export var dash_lit_color: Color
## While the player looks at a node that waits for this.
@export var missing_color: Color

var requirement: ResearchRequirement
## The one that waits for it.
var node: ResearchNodeDef

var _is_dashed: bool = false
var _is_met: bool = false
var _is_marked: bool = false
var _path: PackedVector2Array = []
var _tween: Tween

@onready var _case: Line2D = %Case
@onready var _empty: Line2D = %Empty
@onready var _light: Line2D = %Light
@onready var _level_box: Control = %LevelBox
@onready var _case_color: Color = _case.default_color
@onready var _case_width: float = _case.width


func setup(
		new_requirement: ResearchRequirement, from: Vector2, to: Vector2, is_dashed: bool
) -> void:
	requirement = new_requirement
	_is_dashed = is_dashed
	_path = _make_path(from, to)
	for line: Line2D in [_case, _empty, _light]:
		line.points = _path
		line.visible = not is_dashed
	_set_light(&"line_length", _length())
	# The first level needs no explanation.
	_level_box.visible = requirement.level > 1
	(%Level as Label).text = tr(&"RESEARCH_NEEDS_LEVEL").format({"level": requirement.level})
	_level_box.reset_size()
	_level_box.position = (from + to) * 0.5 - _level_box.size * 0.5


## Shows whether its requirement is met. It fills slowly if this is news.
func show_met(is_met: bool, is_animated: bool) -> void:
	var is_news: bool = is_met and not _is_met
	_is_met = is_met
	queue_redraw()
	if is_animated and is_news:
		_restart_tween()
		_tween.tween_method(_fill_to, 0.0, 1.0,
				_FILL_SECONDS)
	elif not is_animated:
		_fill_to(1.0 if is_met else 0.0)


## Shows that this is what is missing: wider, and in another color.
func set_marked(is_marked: bool) -> void:
	_is_marked = is_marked
	_case.default_color = missing_color if is_marked else _case_color
	_case.width = _case_width + (6.0 if is_marked else 0.0)
	queue_redraw()


## Sends a bright pulse along it.
func pulse() -> void:
	if not _is_met or _is_dashed:
		return
	if _tween == null or not _tween.is_running():
		_restart_tween()
	_tween.tween_method(_pulse_to, -0.2, 1.2, _PULSE_SECONDS)


func _draw() -> void:
	if not _is_dashed:
		for end: Vector2 in [_path[0], _path[-1]]:
			draw_rect(Rect2(end - _SOCKET * 0.5, _SOCKET),
					missing_color if _is_marked else socket_color)
		return
	var color: Color = dash_lit_color if _is_met else dash_color
	if _is_marked:
		color = missing_color
	var walked: float = 0.0
	for i: int in _path.size() - 1:
		# Long straight parts are cut into dashes, short curved ones follow along.
		var length: float = _path[i].distance_to(_path[i + 1])
		var done: float = 0.0
		while done < length:
			var part: float = minf(_DASH - fmod(walked, _DASH), length - done)
			if int(walked / _DASH) % 2 == 0:
				draw_line(_path[i].lerp(_path[i + 1], done / length),
						_path[i].lerp(_path[i + 1], (done + part) / length), color, 3.0, true)
			done += part + 0.001
			walked += part + 0.001
	var tip: Vector2 = _path[-1]
	draw_colored_polygon([tip, tip + Vector2(-13.0, -7.5), tip + Vector2(-13.0, 7.5)], color)


## Sideways, up or down, and sideways again, with round bends.
func _make_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	if is_equal_approx(from.y, to.y):
		return [from, to]
	var middle: float = (from.x + to.x) * 0.5
	var points: PackedVector2Array = [from]
	var corners: Array[Vector2] = [Vector2(middle, from.y), Vector2(middle, to.y)]
	var bend: float = minf(_BEND, absf(to.y - from.y) * 0.5)
	for i: int in 2:
		var corner: Vector2 = corners[i]
		var enter: Vector2 = corner.move_toward(from if i == 0 else corners[0], bend)
		var leave: Vector2 = corner.move_toward(corners[1] if i == 0 else to, bend)
		for step: int in _BEND_STEPS + 1:
			var weight: float = float(step) / _BEND_STEPS
			points.append(enter.lerp(corner, weight).lerp(corner.lerp(leave, weight), weight))
	points.append(to)
	return points


func _length() -> float:
	var sum: float = 0.0
	for i: int in _path.size() - 1:
		sum += _path[i].distance_to(_path[i + 1])
	return sum


func _restart_tween() -> void:
	if _tween != null:
		_tween.kill()
	_pulse_to(-1.0)
	_tween = create_tween()


func _fill_to(share: float) -> void:
	_set_light(&"fill", share)


func _pulse_to(place: float) -> void:
	_set_light(&"pulse", place)


func _set_light(parameter: StringName, value: float) -> void:
	(_light.material as ShaderMaterial).set_shader_parameter(parameter, value)
