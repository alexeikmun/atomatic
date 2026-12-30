class_name ItemDisplay
extends Node3D
## Shows the contents of an ItemBuffer, one particle per child Marker3D.

@export var particle_scene: PackedScene
@export var particle_radius: float = 0.15

var _buffer: ItemBuffer
var _config: GameConfig
var _particles: Array[ParticleVisual] = []
var _shown: Array[StringName] = []


func bind(buffer: ItemBuffer, config: GameConfig) -> void:
	if _buffer != null:
		_buffer.changed.disconnect(_refresh)
	_buffer = buffer
	_config = config
	if _particles.is_empty():
		_create_particles()
	_buffer.changed.connect(_refresh)
	_refresh()


## Where the most recently added particle sits.
func newest_position() -> Vector3:
	var index: int = clampi(_shown.size(), 1, _particles.size()) - 1
	return _particles[index].global_position


func _create_particles() -> void:
	for marker: Node in get_children():
		var particle: ParticleVisual = particle_scene.instantiate() as ParticleVisual
		marker.add_child(particle)
		particle.hide()
		_particles.append(particle)


## Keeps particles in place where possible and pops in only the new ones.
func _refresh() -> void:
	var remaining: Dictionary[StringName, int] = {}
	for item_id: StringName in _buffer.item_ids():
		remaining[item_id] = _buffer.count(item_id)
	var next: Array[StringName] = []
	for item_id: StringName in _shown:
		if remaining.get(item_id, 0) > 0:
			remaining[item_id] -= 1
			next.append(item_id)
	var first_new: int = next.size()
	for item_id: StringName in remaining:
		for i: int in remaining[item_id]:
			next.append(item_id)
	for i: int in _particles.size():
		if i >= next.size():
			_particles[i].hide()
			continue
		_particles[i].show_item(_config.find_item(next[i]), particle_radius)
		if i >= first_new:
			_particles[i].pop()
	_shown = next
