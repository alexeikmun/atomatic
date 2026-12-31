class_name SplitterView
extends MachineView
## A post with a cross on top. The cross leans a little toward the output it is
## using, and the chosen items of an output hang below it.

const _LEAN: float = 0.13
const _LEAN_SPEED: float = 16.0
const _RETURN_SPEED: float = 5.0
## Items that follow each other faster than this lean it less, so it never shakes.
const _CALM_SECONDS: float = 0.6
const _ICON_RADIUS: float = 0.1
## From the middle to the first icon, and from there to the next.
const _ICON_PLACE: Vector2 = Vector2(0.5, 1.5)
const _ICON_STEP: float = 0.21

@export var particle_scene: PackedScene

var _simulation: Simulation
var _splitter: SplitterSim
var _icons: Array[ParticleVisual] = []
## The direction it leans to, on the floor. Goes back to nothing.
var _wanted_lean: Vector2 = Vector2.ZERO
var _lean: Vector2 = Vector2.ZERO
var _seconds_since_item: float = 0.0

@onready var _cross: Node3D = %Cross
@onready var _face: Node3D = %Face
@onready var _blocked: Sprite3D = %Blocked


func bind(simulation: Simulation, machine: SimMachine) -> void:
	super(simulation, machine)
	_simulation = simulation
	_splitter = machine as SplitterSim
	_splitter.item_sent.connect(_on_item_sent)
	_splitter.filters_changed.connect(_refresh_icons)
	_refresh_icons()


func _process(delta: float) -> void:
	if _splitter == null or not is_visible_in_tree():
		return
	_seconds_since_item += delta
	_blocked.visible = _simulation.network.is_all_blocked(_splitter)
	_wanted_lean = _wanted_lean.lerp(Vector2.ZERO, 1.0 - exp(-_RETURN_SPEED * delta))
	_lean = _lean.lerp(_wanted_lean, 1.0 - exp(-_LEAN_SPEED * delta))
	_cross.rotation = Vector3(_lean.y, 0.0, -_lean.x)


func _on_item_sent(port_id: StringName) -> void:
	var place: Vector3 = mouth(port_id)
	var strength: float = clampf(_seconds_since_item / _CALM_SECONDS, 0.3, 1.0)
	_wanted_lean = Vector2(place.x, place.z).normalized() * _LEAN * strength
	_seconds_since_item = 0.0


func _refresh_icons() -> void:
	for icon: ParticleVisual in _icons:
		icon.queue_free()
	_icons.clear()
	for output: PortDef in _splitter.output_ports():
		var place: Vector3 = mouth(output.id)
		var side: Vector2 = Vector2(place.x, place.z).normalized() * _ICON_PLACE.x
		var height: float = _ICON_PLACE.y
		for item_id: StringName in _splitter.filter_of(output.id):
			var icon: ParticleVisual = particle_scene.instantiate() as ParticleVisual
			_face.add_child(icon)
			icon.position = Vector3(side.x, height, side.y)
			icon.show_item(_simulation.config.find_item(item_id), _ICON_RADIUS)
			_icons.append(icon)
			height -= _ICON_STEP
