class_name MachineView
extends StaticBody3D
## Shows one simulated machine. Subclasses react to its signals.

## The alien used this machine.
signal used(machine: SimMachine)
## The player wants to put this machine somewhere else.
signal move_requested(machine: SimMachine)

const _SQUASH_SECONDS: float = 0.45
const _FADED: float = 0.7

var _squash: Tween

@onready var visual: Node3D = %Visual
@onready var interactable: Interactable = %Interactable
@onready var _contact_shadow: MeshInstance3D = %ContactShadow


## Connects the view to its machine. Call it after adding the view to the tree.
func bind(_simulation: Simulation, machine: SimMachine) -> void:
	interactable.interacted.connect(used.emit.bind(machine))
	interactable.can_hold = not machine.is_fixed
	interactable.held.connect(move_requested.emit.bind(machine))


## Moves the machine. Its ports are in the right place at once.
func place_at(place: Transform3D) -> void:
	transform = place


## Only what can be seen of an empty machine. It cannot be clicked, and it works
## without a simulated machine.
static func take_visual(scene: PackedScene) -> Node3D:
	var view: Node = scene.instantiate()
	var copy: Node3D = view.get_node(^"Visual") as Node3D
	view.remove_child(copy)
	view.free()
	copy.owner = null
	for fill: Node in copy.find_children("Fill", "Node3D", true, false):
		(fill as Node3D).hide()
	return copy


## The direction the front points to, as an angle around the up axis.
func front_direction() -> float:
	return global_rotation.y


## Shows that this machine is about to go somewhere else.
func set_faded(is_faded: bool) -> void:
	for node: Node in visual.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).transparency = _FADED if is_faded else 0.0
	_contact_shadow.visible = not is_faded


## Where a tube for this item leaves the machine.
func outlet_position(_item_id: StringName) -> Vector3:
	return interactable.label_point()


## Where a tube for this item enters the machine.
func inlet_position(_item_id: StringName) -> Vector3:
	return interactable.label_point()


## Squashes and springs back. The amount is a fraction of the height.
func squash(amount: float = 0.1) -> void:
	if _squash != null:
		_squash.kill()
	visual.scale = Vector3(1.0 + amount * 0.6, 1.0 - amount, 1.0 + amount * 0.6)
	_squash = create_tween()
	_squash.tween_property(visual, ^"scale", Vector3.ONE, _SQUASH_SECONDS) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
