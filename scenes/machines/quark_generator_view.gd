class_name QuarkGeneratorView
extends MachineView
## Shows stored quarks in two inner tubes. New ones hop out of a nozzle and drop
## into their tube. Warns when storage is full.

const _KNOB_TRAVEL: float = 0.3
const _RISE_SECONDS: float = 0.28
const _FALL_SECONDS: float = 0.42
const _HOP_FROM: float = 1.8
const _HOP_TOP: float = 2.45
## Low enough that the quark always sinks into what is already stored.
const _HOP_END: float = 0.62
const _QUARK_RADIUS: float = 0.21
## How much higher the second quark of a cluster starts and flies.
const _CLUSTER_GAP: float = 0.36

var _generator: GeneratorSim
var _hops: Dictionary[ParticleVisual, Tween] = {}

@onready var _up_outlet: GlowPop = %UpOutlet
@onready var _down_outlet: GlowPop = %DownOutlet
## The second one only appears in a cluster.
@onready var _up_quarks: Array[ParticleVisual] = [%UpQuark, %UpQuark2]
@onready var _down_quarks: Array[ParticleVisual] = [%DownQuark, %DownQuark2]
@onready var _quark_pop: QuarkPop = %QuarkPop
@onready var _up_gauge: StorageGauge = %UpGauge
@onready var _down_gauge: StorageGauge = %DownGauge
@onready var _knob: Node3D = %BiasKnob
@onready var _badge: StatusBadge = %Badge
@onready var _lamp: StatusLamp = %Lamp


func bind(simulation: Simulation, machine: SimMachine) -> void:
	super(simulation, machine)
	_generator = machine as GeneratorSim
	_up_gauge.bind(_generator.storage, _generator.definition.up_item)
	_down_gauge.bind(_generator.storage, _generator.definition.down_item)
	_generator.quark_spawned.connect(_on_quark_spawned)
	_generator.blocked_changed.connect(_refresh_blocked)
	_generator.bias_changed.connect(_refresh_bias)
	_refresh_blocked()
	_refresh_bias()


func outlet_position(item_id: StringName) -> Vector3:
	var is_up: bool = item_id == _generator.definition.up_item.id
	return (_up_outlet if is_up else _down_outlet).global_position


func _on_quark_spawned(item_id: StringName, count: int) -> void:
	var is_up: bool = item_id == _generator.definition.up_item.id
	var item: ItemDef = _generator.definition.up_item if is_up else _generator.definition.down_item
	(_up_outlet if is_up else _down_outlet).pop(item.color)
	for i: int in count:
		_hop((_up_quarks if is_up else _down_quarks)[i], item, i * _CLUSTER_GAP)
	squash()
	# The ship is hidden while the alien is outside, where it cannot be heard.
	if is_visible_in_tree():
		_quark_pop.pop(count)


## The new quark jumps out of its nozzle and falls into its tube.
func _hop(quark: ParticleVisual, item: ItemDef, extra_height: float) -> void:
	if _hops.has(quark):
		_hops[quark].kill()
	quark.show_item(item, _QUARK_RADIUS)
	quark.position.y = _HOP_FROM + extra_height
	var tween: Tween = create_tween()
	tween.tween_property(quark, ^"position:y", _HOP_TOP + extra_height, _RISE_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(quark, ^"position:y", _HOP_END, _FALL_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(quark.hide)
	_hops[quark] = tween


func _refresh_blocked() -> void:
	var blocked: Array[StringName] = _generator.blocked_items
	_lamp.set_blocked(not blocked.is_empty())
	match blocked.size():
		0:
			_badge.show_message("")
		1:
			var is_up: bool = blocked[0] == _generator.definition.up_item.id
			var item: ItemDef = _generator.definition.up_item if is_up \
					else _generator.definition.down_item
			_badge.show_message(tr(&"STATUS_ITEM_FULL").format({"item": tr(item.name_key)}))
		_:
			_badge.show_message(tr(&"STATUS_STORAGE_FULL"))


## The knob leans toward the outlet that gets more quarks; up is on the left.
func _refresh_bias() -> void:
	_knob.position.x = (0.5 - _generator.up_chance) * 2.0 * _KNOB_TRAVEL
