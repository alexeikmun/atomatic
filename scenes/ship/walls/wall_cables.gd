extends MultiMeshInstance3D
## A few cables that hang from one side of a panel to the other.

const _PIECES: int = 14

@export var half_width: float = 0.82
@export var tops: Array[float] = [0.85, 0.72, 0.58]
@export var sags: Array[float] = [0.55, 0.85, 0.62]
@export var colors: Array[Color] = [Color.WHITE]


func _ready() -> void:
	multimesh.instance_count = tops.size() * _PIECES
	for cable: int in tops.size():
		for i: int in _PIECES:
			var from: Vector3 = _point(cable, float(i) / _PIECES)
			var to: Vector3 = _point(cable, float(i + 1) / _PIECES)
			var along: Vector3 = (to - from).normalized()
			# The piece is 1 long and overlaps its neighbors.
			multimesh.set_instance_transform(cable * _PIECES + i, Transform3D(
					Basis(along.cross(Vector3.BACK), along * from.distance_to(to), Vector3.BACK),
					(from + to) * 0.5))
			multimesh.set_instance_color(cable * _PIECES + i, colors[cable % colors.size()])


func _point(cable: int, part: float) -> Vector3:
	var x: float = part * 2.0 - 1.0
	return Vector3(x * half_width, tops[cable] - sags[cable] * (1.0 - x * x), 0.05 + 0.03 * cable)
