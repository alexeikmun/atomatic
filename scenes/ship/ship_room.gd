class_name ShipRoom
extends Node3D
## Shows every simulated machine and the tubes that link them.

signal machine_used(machine: SimMachine)
signal move_requested(machine: SimMachine)

const _LANDING_SQUASH: float = 0.25

## View scene for each machine ID.
@export var machine_scenes: Dictionary[StringName, PackedScene] = {}

var _simulation: Simulation
var _bake_queued: bool = false
var _views: Dictionary[StringName, MachineView] = {}

@onready var _shell: RoomShell = %Shell
@onready var _machines: Node3D = %Machines
@onready var tubes: ShipTubes = %ShipTubes
@onready var _walkable: NavigationRegion3D = %Walkable


func show_simulation(simulation: Simulation) -> void:
	_simulation = simulation
	_shell.fit(simulation)
	_walkable.navigation_mesh.agent_radius = simulation.config.layout.alien_radius
	for machine: SimMachine in simulation.machines():
		_add_view(machine)
	# A new game has no machines, but its floor must be walkable too.
	_queue_bake()
	tubes.show_simulation(simulation)
	simulation.machine_added.connect(_on_machine_added)
	simulation.machine_moved.connect(_on_machine_moved)
	simulation.machine_removed.connect(_on_machine_removed)


func view_of(machine: SimMachine) -> MachineView:
	return _views[machine.instance_id]


func _add_view(machine: SimMachine) -> void:
	if not machine_scenes.has(machine.machine_id):
		push_error("No scene for machine '%s'." % machine.machine_id)
		return
	var view: MachineView = machine_scenes[machine.machine_id].instantiate() as MachineView
	_machines.add_child(view)
	view.place_at(place_of(machine.footprint))
	view.bind(_simulation, machine)
	view.used.connect(machine_used.emit)
	view.move_requested.connect(move_requested.emit)
	_views[machine.instance_id] = view
	_queue_bake()


## Where a machine with this footprint stands in the room.
func place_of(footprint: Footprint) -> Transform3D:
	var middle: Vector2 = _simulation.grid.to_meters(footprint.center())
	return Transform3D(Basis(Vector3.UP, -footprint.turns * PI * 0.5),
			Vector3(middle.x, 0.0, middle.y))


func _on_machine_added(machine: SimMachine) -> void:
	_add_view(machine)
	view_of(machine).squash(_LANDING_SQUASH)


func _on_machine_moved(machine: SimMachine) -> void:
	var view: MachineView = view_of(machine)
	view.place_at(place_of(machine.footprint))
	tubes.settle(machine)
	view.squash(_LANDING_SQUASH)
	_queue_bake()


func _on_machine_removed(machine: SimMachine) -> void:
	var view: MachineView = view_of(machine)
	_views.erase(machine.instance_id)
	_machines.remove_child(view)
	view.queue_free()
	_queue_bake()


## Updates the walkable area once, however many machines changed.
func _queue_bake() -> void:
	if not _bake_queued:
		_bake_queued = true
		_bake.call_deferred()


func _bake() -> void:
	_bake_queued = false
	_walkable.bake_navigation_mesh(false)
