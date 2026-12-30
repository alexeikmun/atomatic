class_name MachineView
extends StaticBody3D
## Shows one simulated machine. Subclasses react to its signals.

## The alien used this machine.
signal used(machine: SimMachine)

const _SQUASH_SECONDS: float = 0.45

var _squash: Tween

@onready var visual: Node3D = %Visual
@onready var interactable: Interactable = %Interactable


## Connects the view to its machine. Call it after adding the view to the tree.
func bind(_simulation: Simulation, machine: SimMachine) -> void:
	interactable.interacted.connect(used.emit.bind(machine))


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
