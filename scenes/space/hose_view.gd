class_name HoseView
extends MultiMeshInstance3D
## The hose between the ship and the alien. Only a picture: it hangs loose while
## there is hose left, and gets straight when there is none.

const _PIECES: int = 90
const _RADIUS: float = 0.12
const _THIN: float = 0.74
const _MAX_SWING: float = 1.1
const _WAVE_SPEED: float = 0.7
const _SHAKE_SECONDS: float = 0.6
const _SHAKE_SPEED: float = 42.0
const _SHAKE_SIZE: float = 0.22
const _TIGHT_COLOR: Color = Color(1.0, 0.42, 0.42)

var _time: float = 0.0
var _shake_left: float = 0.0
var _points: PackedVector3Array = []


func _ready() -> void:
	multimesh.instance_count = _PIECES
	_points.resize(_PIECES + 1)


## The hose just went tight.
func shake() -> void:
	_shake_left = _SHAKE_SECONDS


## Both ends in local space.
func show_between(from: Vector3, to: Vector3, length: float, delta: float) -> void:
	_time += delta
	_shake_left = maxf(0.0, _shake_left - delta)
	var line: Vector3 = to - from
	var distance: float = maxf(line.length(), 0.01)
	var side: Vector3 = Vector3(line.z, 0.0, -line.x).normalized()
	# How far a wave this long can swing.
	var swing: float = minf(sqrt(distance * maxf(0.0, length - distance)) / PI, _MAX_SWING)
	var shaking: float = _shake_left / _SHAKE_SECONDS
	for i: int in _PIECES + 1:
		var along: float = float(i) / _PIECES
		var loose: float = sin(along * PI)
		var wave: float = sin(along * TAU + sin(_time * _WAVE_SPEED) * 0.6) * swing
		wave += sin(_time * _SHAKE_SPEED) * shaking * _SHAKE_SIZE
		_points[i] = from + line * along + side * wave * loose \
				+ Vector3.DOWN * loose * swing * (0.55 + 0.15 * sin(_time * 1.3))
	var tint: Color = Color.WHITE.lerp(_TIGHT_COLOR, shaking)
	for i: int in _PIECES:
		multimesh.set_instance_transform(i, _piece(_points[i], _points[i + 1], i % 2 == 0))
		multimesh.set_instance_color(i, tint)


## Thick and thin pieces take turns, like on a vacuum cleaner.
func _piece(from: Vector3, to: Vector3, is_thick: bool) -> Transform3D:
	var along: Vector3 = to - from
	var up: Vector3 = along.normalized() if along.length() > 0.0001 else Vector3.RIGHT
	var right: Vector3 = up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	var radius: float = _RADIUS * (1.0 if is_thick else _THIN)
	return Transform3D(Basis(right * radius, up * maxf(along.length() * 1.15, 0.01),
			right.cross(up) * radius), (from + to) * 0.5)
