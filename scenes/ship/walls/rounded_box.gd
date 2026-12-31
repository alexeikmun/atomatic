class_name RoundedBox
extends RefCounted
## Builds a box with round edges, which no built-in shape has.

const _STEPS: int = 4


static func build(size: Vector3, radius: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: Vector3 = size * 0.5
	var core: Vector3 = half - Vector3.ONE * radius
	var first: int = 0
	for axis: int in 3:
		for side: float in [-1.0, 1.0]:
			var across: int = (axis + 1) % 3
			var up: int = (axis + 2) % 3
			var columns: Array[float] = _stops(core[across], radius)
			var rows: Array[float] = _stops(core[up], radius)
			for row: float in rows:
				for column: float in columns:
					var point: Vector3 = Vector3.ZERO
					point[axis] = side * half[axis]
					point[across] = column
					point[up] = row
					var inner: Vector3 = point.clamp(-core, core)
					var normal: Vector3 = (point - inner).normalized()
					tool.set_normal(normal)
					tool.add_vertex(inner + normal * radius)
			var width: int = columns.size()
			for y: int in rows.size() - 1:
				for x: int in width - 1:
					var corner: int = first + y * width + x
					var quad: Array[int] = [corner, corner + width + 1, corner + 1,
							corner, corner + width, corner + width + 1]
					if side < 0.0:
						quad.reverse()
					for index: int in quad:
						tool.add_index(index)
			first += width * rows.size()
	return tool.commit()


## Close together where the edge turns, and nothing between the edges.
static func _stops(core: float, radius: float) -> Array[float]:
	var stops: Array[float] = []
	for i: int in _STEPS + 1:
		stops.append(-core - radius * tan(PI * 0.25 * (1.0 - float(i) / _STEPS)))
	for i: int in _STEPS + 1:
		stops.append(core + radius * tan(PI * 0.25 * float(i) / _STEPS))
	return stops
