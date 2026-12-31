class_name ElectronGeneratorView
extends MachineView
## Shows stored electrons in a tube. New ones jump off the glowing core and drop
## through the output into it, unless a tube to another machine takes them. The
## orbits around the core stop when it is full.

const _TURN_SPEED: float = 1.6
const _RISE_SECONDS: float = 0.28
const _FALL_SECONDS: float = 0.42
## Above the output, which is right over the tube.
const _HOP_TOP: Vector3 = Vector3(0.0, 2.75, 0.54)
## Low enough that the electron always sinks into what is already stored.
const _HOP_END: Vector3 = Vector3(0.0, 0.62, 0.46)
const _ELECTRON_RADIUS: float = 0.21

var _network: LinkNetwork
var _producer: ProducerSim
var _is_full: bool = false
var _hop: Tween

@onready var _gauge: StorageGauge = %Gauge
@onready var _electron: ParticleVisual = %Electron
@onready var _outlet: GlowPop = %Outlet
@onready var _orbits: Node3D = %Orbits
@onready var _lamp: StatusLamp = %Lamp
@onready var _badge: StatusBadge = %Badge
@onready var _pop: QuarkPop = %QuarkPop
@onready var _hop_start: Vector3 = _electron.position


func bind(simulation: Simulation, machine: SimMachine) -> void:
	super(simulation, machine)
	_network = simulation.network
	_producer = machine as ProducerSim
	_gauge.bind(_producer.storage, _producer.definition.item)
	_producer.item_produced.connect(_on_item_produced)
	_producer.storage.changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	if not _is_full:
		_orbits.rotate_y(_TURN_SPEED * delta)


func _on_item_produced(item_id: StringName) -> void:
	var item: ItemDef = _producer.definition.item
	_outlet.pop(item.color)
	squash()
	# The ship is hidden while the alien is outside, where it cannot be heard.
	if is_visible_in_tree():
		_pop.pop(1)
	if not _network.takes_from(_producer, item_id):
		_drop(item)


func _drop(item: ItemDef) -> void:
	if _hop != null:
		_hop.kill()
	_electron.show_item(item, _ELECTRON_RADIUS)
	_electron.position = _hop_start
	_hop = create_tween()
	_hop.tween_property(_electron, ^"position", _HOP_TOP, _RISE_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hop.tween_property(_electron, ^"position", _HOP_END, _FALL_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_hop.tween_callback(_electron.hide)


func _refresh() -> void:
	_is_full = _producer.is_full()
	_lamp.set_blocked(_is_full)
	_badge.show_message(tr(&"STATUS_STORAGE_FULL") if _is_full else "")
