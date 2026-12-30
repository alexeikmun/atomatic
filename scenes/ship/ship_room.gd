class_name ShipRoom
extends Node3D
## Shows every simulated machine and the tubes that link them.

signal machine_used(machine: SimMachine)
## An Exchange Tube paid the player.
signal coins_paid(earned: BigNumber, from: Vector3)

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

@onready var _slots: Node3D = %Slots
@onready var _walkable: NavigationRegion3D = %Walkable


func show_simulation(simulation: Simulation) -> void:
	_simulation = simulation
	for machine: SimMachine in simulation.machines():
		_add_view(machine)
	for link: LinkSim in simulation.links():
		_add_tube(link)
	simulation.machine_added.connect(_add_view)
	simulation.link_added.connect(_add_tube)
	simulation.link_removed.connect(_remove_tube)


func view_of(machine: SimMachine) -> MachineView:
	return _views[machine.instance_id]


func _add_view(machine: SimMachine) -> void:
	var slot: Node3D = _slots.get_node_or_null(NodePath(machine.slot_id)) as Node3D
	if slot == null or not machine_scenes.has(machine.machine_id):
		push_error("No slot or scene for machine '%s'." % machine.instance_id)
		return
	var view: MachineView = machine_scenes[machine.machine_id].instantiate() as MachineView
	slot.add_child(view)
	view.bind(_simulation, machine)
	view.used.connect(machine_used.emit)
	if view is ExchangeTubeView:
		(view as ExchangeTubeView).paid.connect(coins_paid.emit)
	_views[machine.instance_id] = view
	_queue_bake()


## Updates the walkable area once, however many machines were added.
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
