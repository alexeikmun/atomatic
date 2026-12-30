extends SceneTree
## Builds the coin mesh from simple shapes and saves it. Run it again after
## changing a number here:
## godot --headless --path . --script res://tools/build_coin_mesh.gd
##
## The coin is 2 units tall, faces +Z and has one surface per material.

const _OUTPUT: String = "res://scenes/coin/coin_mesh.res"
const _BLUE: String = "res://scenes/materials/toy_blue.tres"
const _MID: String = "res://scenes/materials/toy_blue_mid.tres"
const _INK: String = "res://scenes/materials/toy_blue_ink.tres"
const _CREAM: String = "res://scenes/materials/pastel_cream.tres"

const _CORNER_STEPS: int = 4
const _FLOOR_Z: float = 0.1
const _RELIEF_Z: float = 0.19
const _RELIEF_BEVEL: float = 0.035
const _EYE: Vector2 = Vector2(0.0, 0.046)
## From the units of coin_large.svg, whose coin is 76 wide, to the mesh.
const _SVG_SCALE: float = 0.0228

## Half of the coin's profile, from the edge to the inner area. Each entry is
## the hexagon's half width, its corner radius, the height, and the normal as
## (outward, up). Equal neighbors with other normals make a hard edge.
const _PROFILE: Array[Array] = [
	[0.866, 0.26, 0.0, Vector2(1, 0)],
	[0.866, 0.26, 0.15, Vector2(1, 0)],
	[0.848, 0.25, 0.192, Vector2(0.7, 0.7)],
	[0.805, 0.22, 0.21, Vector2(0, 1)],
	[0.715, 0.17, 0.21, Vector2(0, 1)],
	[0.685, 0.15, 0.185, Vector2(-0.8, 0.6)],
	[0.67, 0.14, _FLOOR_Z, Vector2(-1, 0.1)],
]

## Right half of the alien, as cubic curves: control, control, end. The same
## outline as coin_large.svg.
const _ALIEN_START: Vector2 = Vector2(0, -16.2)
const _ALIEN_CURVES: Array[Array] = [
	[Vector2(5, -16.2), Vector2(7.5, -15), Vector2(9, -14.2), 3],
	[Vector2(9.4, -15.5), Vector2(9.8, -16.8), Vector2(10.2, -18), 1],
	[Vector2(11.3, -17.5), Vector2(12.4, -17), Vector2(13.6, -16.6), 1],
	[Vector2(13.1, -15.1), Vector2(12.7, -13.7), Vector2(12.2, -12.2), 1],
	[Vector2(15.5, -8), Vector2(16.2, -1), Vector2(17, 3), 5],
	[Vector2(17.6, 6.5), Vector2(22.5, 10), Vector2(22.5, 14.5), 5],
	[Vector2(22.5, 18), Vector2(19.5, 19.8), Vector2(16.5, 19.2), 5],
	[Vector2(13.5, 18.6), Vector2(12, 17.4), Vector2(9.5, 18.2), 3],
	[Vector2(6.5, 19.2), Vector2(4, 21.3), Vector2(0, 21.3), 4],
]

var _tools: Dictionary[String, SurfaceTool] = {}


func _initialize() -> void:
	for path: String in [_BLUE, _MID, _INK, _CREAM]:
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(load(path) as Material)
		_tools[path] = tool
	_add_body(false, _MID)
	_add_body(true, _BLUE)
	_add_alien()
	_add_orbits()

	var mesh: ArrayMesh = ArrayMesh.new()
	var triangles: int = 0
	for path: String in _tools:
		_tools[path].index()
		_tools[path].commit(mesh)
		triangles += floori(
				mesh.surface_get_array_index_len(mesh.get_surface_count() - 1) / 3.0)
	mesh.resource_name = "Coin"
	var error: Error = ResourceSaver.save(mesh, _OUTPUT, ResourceSaver.FLAG_COMPRESS)
	print("%s: %s, %d triangles, %s" % [_OUTPUT, error_string(error), triangles, mesh.get_aabb()])
	quit(error)


## One side of the coin: outer wall, bevel, rim and inner area.
func _add_body(is_back: bool, floor_material: String) -> void:
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	for entry: Array in _PROFILE:
		var ring: PackedVector3Array = []
		var ring_normals: PackedVector3Array = []
		var tilt: Vector2 = (entry[3] as Vector2).normalized()
		for corner: int in 6:
			var middle: float = PI / 2.0 + corner * PI / 3.0
			var pivot: Vector2 = Vector2.from_angle(middle) \
					* ((entry[0] as float) - (entry[1] as float)) / cos(PI / 6.0)
			for step: int in _CORNER_STEPS + 1:
				var out: Vector2 = Vector2.from_angle(
						middle + PI / 3.0 * (float(step) / _CORNER_STEPS - 0.5))
				var point: Vector2 = pivot + out * (entry[1] as float)
				ring.append(Vector3(point.x, point.y, entry[2] as float))
				ring_normals.append(Vector3(out.x * tilt.x, out.y * tilt.x, tilt.y))
		rings.append(ring)
		normals.append(ring_normals)
	for i: int in rings.size() - 1:
		_add_strip(_BLUE, rings[i], normals[i], rings[i + 1], normals[i + 1], is_back)
	_add_fan(floor_material, rings[-1], Vector3(0, 0, _FLOOR_Z), Vector3.BACK, is_back)


func _add_alien() -> void:
	var outline: PackedVector2Array = _alien_outline()
	var count: int = outline.size()
	var bottom: PackedVector3Array = []
	var side: PackedVector3Array = []
	var top: PackedVector3Array = []
	var top_2d: PackedVector2Array = []
	var out_normals: PackedVector3Array = []
	var up_normals: PackedVector3Array = []
	for i: int in count:
		var along: Vector2 = outline[(i + 1) % count] - outline[(i - 1 + count) % count]
		var out: Vector2 = Vector2(along.y, -along.x).normalized()
		var inset: Vector2 = outline[i] - out * _RELIEF_BEVEL
		bottom.append(Vector3(outline[i].x, outline[i].y, _FLOOR_Z))
		side.append(Vector3(outline[i].x, outline[i].y, _RELIEF_Z - _RELIEF_BEVEL))
		top.append(Vector3(inset.x, inset.y, _RELIEF_Z))
		top_2d.append(inset)
		out_normals.append(Vector3(out.x, out.y, 0.0))
		up_normals.append(Vector3.BACK)
	_add_strip(_BLUE, bottom, out_normals, side, out_normals, false)
	_add_strip(_BLUE, side, out_normals, top, up_normals, false)
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(top_2d)
	assert(not indices.is_empty(), "The alien outline crosses itself.")
	for i: int in range(0, indices.size(), 3):
		_add_triangle(_BLUE, [top[indices[i]], top[indices[i + 1]], top[indices[i + 2]]],
				[Vector3.BACK, Vector3.BACK, Vector3.BACK], false)

	for side_sign: float in [-1.0, 1.0]:
		var ball: Vector2 = Vector2(11.7 * side_sign, 18.2) * _SVG_SCALE
		_add_dome(_BLUE, ball, _FLOOR_Z, Vector3(0.08, 0.08, 0.14), 10, 3)
	# Eye: dark outline, eyeball, pupil, spark, then the heavy eyelid.
	var socket: PackedVector3Array = []
	for step: int in 22:
		var spot: Vector2 = _EYE + Vector2.from_angle(TAU * step / 22.0) * 0.275
		socket.append(Vector3(spot.x, spot.y, _RELIEF_Z + 0.012))
	_add_fan(_INK, socket, Vector3(_EYE.x, _EYE.y, _RELIEF_Z + 0.012), Vector3.BACK, false)
	_add_dome(_CREAM, _EYE, _RELIEF_Z, Vector3(0.232, 0.232, 0.1), 22, 3)
	_add_dome(_INK, _EYE + Vector2(0, -0.025), _RELIEF_Z + 0.07, Vector3(0.115, 0.115, 0.045), 14, 2)
	_add_dome(_CREAM, _EYE + Vector2(-0.045, -0.05), _RELIEF_Z + 0.095, Vector3(0.028, 0.028, 0.028), 8, 2)
	_add_eyelid(Vector3(0.246, 0.246, 0.135))


func _add_orbits() -> void:
	_add_ellipse_bead(Vector2(0.52, 0.27), 0.03, 28)
	_add_ellipse_bead(Vector2(0.33, 0.16), 0.027, 24)
	_add_dome(_BLUE, Vector2.ZERO, _FLOOR_Z, Vector3(0.105, 0.105, 0.1), 14, 3, true)
	for spot: Array in [[Vector2(0.52, 0.27), 0.45], [Vector2(0.33, 0.16), PI + 0.35]]:
		_add_dome(_BLUE, _on_ellipse(spot[0] as Vector2, spot[1] as float), _FLOOR_Z,
				Vector3(0.062, 0.062, 0.085), 10, 3, true)


## Counterclockwise, in mesh units.
func _alien_outline() -> PackedVector2Array:
	var right: PackedVector2Array = [_ALIEN_START]
	for curve: Array in _ALIEN_CURVES:
		var from: Vector2 = right[-1]
		var steps: int = curve[3]
		for step: int in range(1, steps + 1):
			right.append(from.bezier_interpolate(curve[0] as Vector2, curve[1] as Vector2,
					curve[2] as Vector2, float(step) / steps))
	var outline: PackedVector2Array = []
	for i: int in range(right.size() - 1, -1, -1):
		outline.append(Vector2(right[i].x, -right[i].y) * _SVG_SCALE)
	for i: int in range(1, right.size() - 1):
		outline.append(Vector2(-right[i].x, -right[i].y) * _SVG_SCALE)
	return outline


## Half an ellipsoid, standing on the given height.
func _add_dome(
		material: String, center: Vector2, z: float, radius: Vector3,
		sides: int, levels: int, is_back: bool = false
) -> void:
	_add_dome_part(material, Vector3(center.x, center.y, z), radius, TAU, sides, levels, is_back)


## The upper half of a dome over the eye, closed below by a small flat face.
func _add_eyelid(radius: Vector3) -> void:
	var center: Vector3 = Vector3(_EYE.x, _EYE.y, _RELIEF_Z)
	_add_dome_part(_BLUE, center, radius, PI, 12, 4, false)
	var edge: PackedVector3Array = []
	for step: int in 9:
		var angle: float = PI * step / 8.0
		edge.append(center + Vector3(cos(angle) * radius.x, 0.0, sin(angle) * radius.z))
	for i: int in 8:
		_add_triangle(_INK, [center, edge[i + 1], edge[i]],
				[Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], false)


func _add_dome_part(
		material: String, center: Vector3, radius: Vector3, arc: float,
		sides: int, levels: int, is_back: bool
) -> void:
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	for level: int in levels + 1:
		var height: float = PI / 2.0 * level / levels
		var ring: PackedVector3Array = []
		var ring_normals: PackedVector3Array = []
		for side: int in sides + 1:
			var angle: float = arc * side / sides
			var unit: Vector3 = Vector3(
					cos(angle) * cos(height), sin(angle) * cos(height), sin(height))
			ring.append(center + unit * radius)
			ring_normals.append((unit / radius).normalized())
		rings.append(ring)
		normals.append(ring_normals)
	for level: int in levels:
		_add_strip(material, rings[level], normals[level], rings[level + 1], normals[level + 1],
				is_back, false)


## A half-round ridge along a tilted ellipse, on the back.
func _add_ellipse_bead(radii: Vector2, thickness: float, steps: int) -> void:
	const PARTS: int = 3
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	for part: int in PARTS + 1:
		var angle: float = PI * part / PARTS
		var ring: PackedVector3Array = []
		var ring_normals: PackedVector3Array = []
		for step: int in steps:
			var turn: float = TAU * step / steps
			var along: Vector2 = _on_ellipse(radii, turn + 0.01) - _on_ellipse(radii, turn - 0.01)
			var out: Vector2 = Vector2(along.y, -along.x).normalized()
			var normal: Vector3 = Vector3(out.x * cos(angle), out.y * cos(angle), sin(angle))
			var point: Vector2 = _on_ellipse(radii, turn)
			ring.append(Vector3(point.x, point.y, _FLOOR_Z) + normal * thickness * Vector3(1, 1, 1.6))
			ring_normals.append(normal)
		rings.append(ring)
		normals.append(ring_normals)
	for part: int in PARTS:
		_add_strip(_BLUE, rings[part], normals[part], rings[part + 1], normals[part + 1], true)


func _on_ellipse(radii: Vector2, angle: float) -> Vector2:
	return Vector2(cos(angle) * radii.x, sin(angle) * radii.y).rotated(deg_to_rad(32.0))


## Joins two counterclockwise rings, the second being higher or further in.
func _add_strip(
		material: String, low: PackedVector3Array, low_normals: PackedVector3Array,
		high: PackedVector3Array, high_normals: PackedVector3Array,
		is_back: bool, is_closed: bool = true
) -> void:
	var count: int = low.size()
	for i: int in (count if is_closed else count - 1):
		var next: int = (i + 1) % count
		_add_triangle(material, [low[i], low[next], high[next]],
				[low_normals[i], low_normals[next], high_normals[next]], is_back)
		_add_triangle(material, [low[i], high[next], high[i]],
				[low_normals[i], high_normals[next], high_normals[i]], is_back)


func _add_fan(
		material: String, ring: PackedVector3Array, center: Vector3, normal: Vector3, is_back: bool
) -> void:
	for i: int in ring.size():
		_add_triangle(material, [center, ring[i], ring[(i + 1) % ring.size()]],
				[normal, normal, normal], is_back)


## Takes corners counterclockwise as seen from outside. The back is the same
## shape turned around the vertical axis.
func _add_triangle(
		material: String, points: Array[Vector3], normals: Array[Vector3], is_back: bool
) -> void:
	if (points[1] - points[0]).cross(points[2] - points[0]).length_squared() < 1.0e-12:
		return
	var turn: Vector3 = Vector3(-1, 1, -1) if is_back else Vector3.ONE
	# Godot draws clockwise triangles.
	for i: int in [0, 2, 1]:
		_tools[material].set_normal(normals[i] * turn)
		_tools[material].add_vertex(points[i] * turn)
