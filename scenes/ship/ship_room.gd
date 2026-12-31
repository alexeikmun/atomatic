class_name ShipRoom
extends Node3D
## Shows every simulated machine and the tubes that link them.

signal machine_used(machine: SimMachine)
## An Exchange Tube paid the player.
signal coins_paid(earned: BigNumber, from: Vector3)

const _LANDING_SQUASH: float = 0.25

## View scene for each machine ID.
@export var machine_scenes: Dictionary[StringName, PackedScene] = {}
@export var tube_scene: PackedScene
## Two heights, so the tubes of one generator never cross.
@export var outer_tube_height: float = 3.2
@export var inner_tube_height: float = 2.7

var _simulation: Simulation
var _bake_queued: bool = false
var _views: Dictionary[StringName, MachineView] = {}
var _tubes: Dictionary[LinkSim, QuarkTube] = {}

@onready var _shell: RoomShell = %Shell
@onready var _machines: Node3D = %Machines
@onready var _walkable: NavigationRegion3D = %Walkable


func show_simulation(simulation: Simulation) -> void:
	_simulation = simulation
	_shell.fit(simulation.grid.size_in_meters())
	_walkable.navigation_mesh.agent_radius = simulation.config.layout.alien_radius
	for machine: SimMachine in simulation.machines():
		_add_view(machine)
	for link: LinkSim in simulation.links():
		_add_tube(link)
	simulation.machine_added.connect(_on_machine_added)
	simulation.machine_moved.connect(_on_machine_moved)
	simulation.link_added.connect(_add_tube)
	simulation.link_removed.connect(_remove_tube)


func view_of(machine: SimMachine) -> MachineView:
	return _views[machine.instance_id]


func _add_view(machine: SimMachine) -> void:
	if not machine_scenes.has(machine.machine_id):
		push_error("No scene for machine '%s'." % machine.machine_id)
		return
	var view: MachineView = machine_scenes[machine.machine_id].instantiate() as MachineView
	_machines.add_child(view)
	view.place_at(place_of(machine.footprint))
	view.ports_moved.connect(_reroute_tubes.bind(machine))
	view.bind(_simulation, machine)
	view.used.connect(machine_used.emit)
	if view is ExchangeTubeView:
		(view as ExchangeTubeView).paid.connect(coins_paid.emit)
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
	# Before the squash, which moves the ends for a moment.
	_reroute_tubes(machine)
	view.squash(_LANDING_SQUASH)
	_queue_bake()


## Updates the walkable area once, however many machines changed.
func _queue_bake() -> void:
	if not _bake_queued:
		_bake_queued = true
		_bake.call_deferred()


func _bake() -> void:
	_bake_queued = false
	_walkable.bake_navigation_mesh(false)


## A machine's first output uses the outer height and the others the inner.
func _add_tube(link: LinkSim) -> void:
	var from: Vector3 = _views[link.from.instance_id].outlet_position(link.item_id)
	var to: Vector3 = _views[link.to.instance_id].inlet_position(link.item_id)
	var is_outer: bool = link.from.output_items()[0].id == link.item_id
	var tube: QuarkTube = tube_scene.instantiate() as QuarkTube
	add_child(tube)
	tube.setup(_simulation, link, to_local(from), to_local(to),
			outer_tube_height if is_outer else inner_tube_height)
	_tubes[link] = tube


func _remove_tube(link: LinkSim) -> void:
	_tubes[link].queue_free()
	_tubes.erase(link)


## Rebuilds the tubes of a machine whose ends are somewhere else now.
func _reroute_tubes(machine: SimMachine) -> void:
	for link: LinkSim in _tubes.keys():
		if link.from == machine or link.to == machine:
			_remove_tube(link)
			_add_tube(link)
