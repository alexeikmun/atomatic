class_name QuarkTube
extends Path3D
## A glass tube between two machines, with one kind of quark travelling in it.

const _BEND_RADIUS: float = 0.45
## Bezier handle length that makes a quarter circle.
const _ARC_HANDLE: float = 0.5523

@export var particle_scene: PackedScene
@export var particle_radius: float = 0.15
## Quarks beyond this are simulated but not drawn.
@export var max_visible: int = 12

var _simulation: Simulation
var _item: ItemDef
var _seconds: float = 1.0
var _free: Array[ParticleVisual] = []
var _travelling: Array[ParticleVisual] = []
## Distance travelled by each entry of _travelling, from 0 to 1.
var _progress: Array[float] = []

@onready var _glass: CSGPolygon3D = %Glass


func _process(delta: float) -> void:
	for i: int in range(_travelling.size() - 1, -1, -1):
		_progress[i] += delta * _simulation.speed / _seconds
		if _progress[i] >= 1.0:
			_travelling[i].hide()
			_free.append(_travelling[i])
			_travelling.remove_at(i)
			_progress.remove_at(i)
		else:
			_place(_travelling[i], _progress[i])


## Runs from one point up to the given height, across, and down to the other.
func setup(
		simulation: Simulation, generator: GeneratorSim, item: ItemDef,
		from: Vector3, to: Vector3, height: float
) -> void:
	_simulation = simulation
	_item = item
	_build_curve(from, to, height)
	var material: StandardMaterial3D = _glass.material as StandardMaterial3D
	material.albedo_color = Color(item.color.lerp(Color.WHITE, 0.5), material.albedo_color.a)
	generator.quark_spawned.connect(_on_quark_spawned)


func _on_quark_spawned(item_id: StringName, transit_seconds: float) -> void:
	if item_id != _item.id or transit_seconds <= 0.0:
		return
	var particle: ParticleVisual = _take_particle()
	if particle == null:
		return
	_seconds = transit_seconds
	particle.show_item(_item, particle_radius)
	_travelling.append(particle)
	_progress.append(0.0)
	_place(particle, 0.0)


## Null when the visible limit is reached.
func _take_particle() -> ParticleVisual:
	if not _free.is_empty():
		return _free.pop_back()
	if _travelling.size() >= max_visible:
		return null
	var particle: ParticleVisual = particle_scene.instantiate() as ParticleVisual
	add_child(particle)
	return particle


func _place(particle: ParticleVisual, progress: float) -> void:
	particle.position = curve.sample_baked(progress * curve.get_baked_length(), true)


func _build_curve(from: Vector3, to: Vector3, height: float) -> void:
	var side: Vector3 = Vector3(signf(to.x - from.x), 0.0, 0.0)
	var handle: float = _BEND_RADIUS * _ARC_HANDLE
	var top_from: Vector3 = Vector3(from.x, height, from.z)
	var top_to: Vector3 = Vector3(to.x, height, to.z)
	curve = Curve3D.new()
	curve.bake_interval = 0.05
	curve.add_point(from)
	curve.add_point(top_from + Vector3.DOWN * _BEND_RADIUS, Vector3.ZERO, Vector3.UP * handle)
	curve.add_point(top_from + side * _BEND_RADIUS, -side * handle)
	curve.add_point(top_to - side * _BEND_RADIUS, Vector3.ZERO, side * handle)
	curve.add_point(top_to + Vector3.DOWN * _BEND_RADIUS, Vector3.UP * handle)
	curve.add_point(to)
