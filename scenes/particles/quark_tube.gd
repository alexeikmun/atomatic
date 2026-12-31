class_name QuarkTube
extends Path3D
## A glass tube between two machines that shows the items of one link.

const _BEND_RADIUS: float = 0.45
## Bezier handle length that makes a quarter circle.
const _ARC_HANDLE: float = 0.5523

@export var particle_scene: PackedScene
@export var particle_radius: float = 0.15
## Items beyond this are simulated but not drawn.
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
		_progress[i] += delta * _simulation.current_speed() / _seconds
		if _progress[i] >= 1.0:
			_travelling[i].hide()
			_free.append(_travelling[i])
			_travelling.remove_at(i)
			_progress.remove_at(i)
		else:
			_place(_travelling[i], _progress[i])


## Runs from one point up to the given height, across, and down to the other.
func setup(
		simulation: Simulation, link: LinkSim, from: Vector3, to: Vector3, height: float
) -> void:
	_simulation = simulation
	_item = simulation.config.find_item(link.item_id)
	_build_curve(from, to, height)
	var material: StandardMaterial3D = _glass.material as StandardMaterial3D
	material.albedo_color = Color(_item.color.lerp(Color.WHITE, 0.5), material.albedo_color.a)
	_seconds = maxf(link.definition.travel_time, 0.001)
	link.item_sent.connect(_on_item_sent)
	for progress: float in link.travelling_progress():
		_add_travelling(progress)


func _on_item_sent(travel_seconds: float) -> void:
	if travel_seconds > 0.0:
		_seconds = travel_seconds
		_add_travelling(0.0)


func _add_travelling(progress: float) -> void:
	var particle: ParticleVisual = _take_particle()
	if particle == null:
		return
	particle.show_item(_item, particle_radius)
	_travelling.append(particle)
	_progress.append(progress)
	_place(particle, progress)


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
	var top_from: Vector3 = Vector3(from.x, height, from.z)
	var top_to: Vector3 = Vector3(to.x, height, to.z)
	var side: Vector3 = top_from.direction_to(top_to)
	var bend: float = minf(_BEND_RADIUS, top_from.distance_to(top_to) * 0.5)
	var handle: float = bend * _ARC_HANDLE
	curve = Curve3D.new()
	curve.bake_interval = 0.05
	curve.add_point(from)
	curve.add_point(top_from + Vector3.DOWN * bend, Vector3.ZERO, Vector3.UP * handle)
	curve.add_point(top_from + side * bend, -side * handle)
	curve.add_point(top_to - side * bend, Vector3.ZERO, side * handle)
	curve.add_point(top_to + Vector3.DOWN * bend, Vector3.UP * handle)
	curve.add_point(to)
