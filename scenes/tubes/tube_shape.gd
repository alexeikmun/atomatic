class_name TubeShape
## The curve and the mesh of a tube that arches between two machines.

const RADIUS: float = 0.17
const _SIDES: int = 12
const _RINGS: int = 28
## How far the handles of the curve reach up, in meters. More for longer tubes.
const _BASE_LIFT: float = 1.5
const _LIFT_PER_METER: float = 0.06
## Between tubes that would otherwise touch.
const _LANE_LIFT: float = 0.5


## Leaves and arrives straight from above. A higher lane passes over a lower one.
static func curve_between(from: Vector3, to: Vector3, lane: int) -> Curve3D:
	var lift: Vector3 = Vector3.UP * (
			_BASE_LIFT + from.distance_to(to) * _LIFT_PER_METER + lane * _LANE_LIFT)
	var curve: Curve3D = Curve3D.new()
	curve.bake_interval = 0.08
	curve.add_point(from, Vector3.ZERO, lift)
	curve.add_point(to, lift, Vector3.ZERO)
	return curve


static func build(curve: Curve3D) -> ArrayMesh:
	var length: float = curve.get_baked_length()
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var indices: PackedInt32Array = []
	var points: PackedVector3Array = []
	for ring: int in _RINGS + 1:
		points.append(curve.sample_baked(length * ring / _RINGS, true))
	# The curve stays in one upright plane, so one side fits all the rings.
	var across: Vector3 = (points[-1] - points[0]).cross(Vector3.UP)
	across = Vector3.RIGHT if across.is_zero_approx() else across.normalized()
	for ring: int in _RINGS + 1:
		var ahead: Vector3 = points[mini(ring + 1, _RINGS)] - points[maxi(ring - 1, 0)]
		if ring == 0 or ring == _RINGS:
			ahead = Vector3.UP if ring == 0 else Vector3.DOWN
		var out: Vector3 = across.cross(ahead.normalized())
		for side: int in _SIDES:
			var angle: float = TAU * side / _SIDES
			var normal: Vector3 = across * cos(angle) + out * sin(angle)
			vertices.append(points[ring] + normal * RADIUS)
			normals.append(normal)
			if ring < _RINGS:
				var here: int = ring * _SIDES + side
				var beside: int = ring * _SIDES + (side + 1) % _SIDES
				indices.append_array([here, beside, here + _SIDES,
						beside, beside + _SIDES, here + _SIDES])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
