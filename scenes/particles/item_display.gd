class_name ItemDisplay
extends Node3D
## Shows what a container holds, one particle per child Marker3D. If there is
## more than fits, it shows a mix of all the kinds inside.

@export var particle_scene: PackedScene
@export var particle_radius: float = 0.15

var _container: ItemContainer
var _config: GameConfig
var _particles: Array[ParticleVisual] = []
var _shown: Array[StringName] = []


func bind(container: ItemContainer, config: GameConfig) -> void:
	if _container != null:
		_container.changed.disconnect(_refresh)
	_container = container
	_config = config
	if _particles.is_empty():
		_create_particles()
	_container.changed.connect(_refresh)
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
	var remaining: Dictionary[StringName, int] = _choose_items()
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


## Picks one of each kind in turn until every marker is used.
func _choose_items() -> Dictionary[StringName, int]:
	var chosen: Dictionary[StringName, int] = {}
	var free_markers: int = _particles.size()
	var found_more: bool = true
	while found_more:
		found_more = false
		for item_id: StringName in _container.item_ids():
			var amount: int = chosen.get(item_id, 0)
			if free_markers > 0 and amount < _container.count(item_id):
				chosen[item_id] = amount + 1
				free_markers -= 1
				found_more = true
	return chosen
