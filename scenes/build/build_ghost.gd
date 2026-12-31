class_name BuildGhost
extends Node3D
## A see-through copy of a machine that shows where it would stand.

const _SPEED: float = 22.0

@export var good_material: Material
@export var bad_material: Material

var _copy: Node3D
var _target: Transform3D


func _process(delta: float) -> void:
	if visible:
		transform = transform.interpolate_with(_target, 1.0 - exp(-_SPEED * delta))


func show_machine(scene: PackedScene) -> void:
	clear()
	_copy = MachineView.take_visual(scene)
	add_child(_copy)
	for node: Node in _copy.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	show()


## Glides there, or appears there at once.
func place(target: Transform3D, is_instant: bool) -> void:
	_target = target
	if is_instant:
		transform = target


## The output whose mouth would be closest to a point, if it stood here.
func output_toward(point: Vector3, place_there: Transform3D) -> StringName:
	var best: StringName = &""
	var closest: float = INF
	for node: Node in _copy.find_children("*", "TubePort", true, false):
		var port: TubePort = node as TubePort
		var away: float = (place_there * to_local(port.mouth())).distance_to(point)
		if not port.is_input and away < closest:
			best = port.port_id
			closest = away
	return best


func set_good(is_good: bool) -> void:
	for node: Node in _copy.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = good_material if is_good else bad_material


func clear() -> void:
	hide()
	if _copy != null:
		_copy.queue_free()
		_copy = null
