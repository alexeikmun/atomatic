class_name TubeItems
extends Node3D
## The items seen inside all the tubes. They are reused.

@export var particle_scene: PackedScene
## Items beyond this are simulated but not shown.
@export var max_visible: int = 150

var _free: Array[ParticleVisual] = []
var _count: int = 0


## Null when the limit is reached. Give it back when it is not needed.
func borrow() -> ParticleVisual:
	if not _free.is_empty():
		return _free.pop_back()
	if _count >= max_visible:
		return null
	_count += 1
	var particle: ParticleVisual = particle_scene.instantiate() as ParticleVisual
	add_child(particle)
	return particle


func give_back(particle: ParticleVisual) -> void:
	particle.hide()
	_free.append(particle)
