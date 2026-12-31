class_name OutsideView
extends Node3D
## What the ship's windows show: stars, drifting meteorites and the trader's
## ship. It is only there to be seen; the simulation knows nothing about it.

const _METEORITES: int = 16
## Their distance to the walls, in meters.
const _NEAREST: float = 8.0
const _FARTHEST: float = 20.0
## The camera looks down through the windows, so what is farther must be lower
## to be seen. It also keeps everything out of the way of the room.
const _WINDOW_HEIGHT: float = 1.85
const _SLOPE: float = 0.5
## In radians per second, around the ship.
const _DRIFT: float = 0.014

@export var meteorite_mesh: Mesh
@export var meteorite_materials: Array[Material] = []

var _half_room: Vector2
var _rocks: Array[MeshInstance3D] = []
var _angles: PackedFloat32Array = []
var _distances: PackedFloat32Array = []
var _heights: PackedFloat32Array = []
var _spins: PackedVector3Array = []

@onready var trader: TraderShip = %TraderShip


func _ready() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 3
	var shapes: Array[ArrayMesh] = [_rock(random), _rock(random), _rock(random)]
	for i: int in _METEORITES:
		var rock: MeshInstance3D = MeshInstance3D.new()
		rock.mesh = shapes[i % shapes.size()]
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rock.scale = Vector3.ONE * random.randf_range(0.45, 1.0)
		add_child(rock)
		_rocks.append(rock)
		_angles.append(TAU * (i + random.randf_range(-0.3, 0.3)) / _METEORITES)
		_distances.append(random.randf_range(_NEAREST, _FARTHEST))
		_heights.append(random.randf_range(-0.7, 0.7))
		_spins.append(Vector3(random.randf_range(-0.12, 0.12), random.randf_range(0.05, 0.16), 0.0))


func fit(room: Vector2) -> void:
	_half_room = room * 0.5


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for i: int in _rocks.size():
		_angles[i] = fposmod(_angles[i] + _DRIFT * delta, TAU)
		var reach: Vector2 = _half_room + Vector2.ONE * _distances[i]
		_rocks[i].position = Vector3(cos(_angles[i]) * reach.x,
				_WINDOW_HEIGHT - _SLOPE * _distances[i] + _heights[i], sin(_angles[i]) * reach.y)
		_rocks[i].rotation += _spins[i] * delta


## One lumpy mesh with a radius of about 1, made of balls.
func _rock(random: RandomNumberGenerator) -> ArrayMesh:
	var body: SurfaceTool = SurfaceTool.new()
	var dents: SurfaceTool = SurfaceTool.new()
	body.append_from(meteorite_mesh, 0, Transform3D(Basis.from_scale(Vector3.ONE * 0.85), Vector3.ZERO))
	for i: int in 6:
		var size: float = random.randf_range(0.36, 0.55)
		body.append_from(meteorite_mesh, 0, Transform3D(
				Basis.from_scale(Vector3.ONE * size), _direction(random) * (1.0 - size)))
	for i: int in 4:
		var size: float = random.randf_range(0.14, 0.24)
		dents.append_from(meteorite_mesh, 0, Transform3D(
				Basis.from_scale(Vector3.ONE * size), _direction(random) * 0.82))
	var mesh: ArrayMesh = body.commit()
	dents.commit(mesh)
	for i: int in mesh.get_surface_count():
		mesh.surface_set_material(i, meteorite_materials[i])
	return mesh


func _direction(random: RandomNumberGenerator) -> Vector3:
	return Vector3(random.randfn(), random.randfn(), random.randfn() + 0.001).normalized()
