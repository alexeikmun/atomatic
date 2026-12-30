class_name ShipRoom
extends Node3D
## Places a view in the ship for every simulated machine and links them.

signal machine_used(machine: SimMachine)

## View scene for each machine ID.
@export var machine_scenes: Dictionary[StringName, PackedScene] = {}
@export var tube_scene: PackedScene
## Two heights, so the tubes of one generator never cross.
@export var outer_tube_height: float = 3.2
@export var inner_tube_height: float = 2.7

var _simulation: Simulation
var _bake_queued: bool = false
var _views: Dictionary[StringName, MachineView] = {}

@onready var _slots: Node3D = %Slots
@onready var _walkable: NavigationRegion3D = %Walkable


func show_simulation(simulation: Simulation) -> void:
	_simulation = simulation
	for machine: SimMachine in simulation.machines():
		_add_view(machine)
	for machine: SimMachine in simulation.machines():
		var generator: GeneratorSim = machine as GeneratorSim
		if generator != null and generator.target != null:
			_connect_generator(generator)
	simulation.machine_added.connect(_add_view)


func _add_view(machine: SimMachine) -> void:
	var slot: Node3D = _slots.get_node_or_null(NodePath(machine.slot_id)) as Node3D
	if slot == null or not machine_scenes.has(machine.machine_id):
		push_error("No slot or scene for machine '%s'." % machine.instance_id)
		return
	var view: MachineView = machine_scenes[machine.machine_id].instantiate() as MachineView
	slot.add_child(view)
	view.bind(_simulation, machine)
	view.used.connect(machine_used.emit)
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


## The tubes are nested: the outer outlet feeds the far silo.
func _connect_generator(generator: GeneratorSim) -> void:
	var from: QuarkGeneratorView = _views[generator.instance_id] as QuarkGeneratorView
	var to: NucleonAssemblerView = _views[generator.target.instance_id] as NucleonAssemblerView
	var up: ItemDef = generator.definition.up_item
	var down: ItemDef = generator.definition.down_item
	to.show_storage(down, up)
	_add_tube(generator, up, from.up_outlet.global_position, to.right_inlet(), outer_tube_height)
	_add_tube(generator, down, from.down_outlet.global_position, to.left_inlet(), inner_tube_height)


func _add_tube(
		generator: GeneratorSim, item: ItemDef, from: Vector3, to: Vector3, height: float
) -> void:
	var tube: QuarkTube = tube_scene.instantiate() as QuarkTube
	add_child(tube)
	tube.setup(_simulation, generator, item, to_local(from), to_local(to), height)
