class_name QuarkGeneratorView
extends MachineView
## Flashes at the matching outlet for each quark and warns when storage is full.

const _KNOB_TRAVEL: float = 0.36

var _generator: GeneratorSim

@onready var up_outlet: GlowPop = %UpOutlet
@onready var down_outlet: GlowPop = %DownOutlet
@onready var _knob: Node3D = %BiasKnob
@onready var _badge: StatusBadge = %Badge
@onready var _lamp: StatusLamp = %Lamp


func bind(simulation: Simulation, machine: SimMachine) -> void:
	super(simulation, machine)
	_generator = machine as GeneratorSim
	_generator.quark_spawned.connect(_on_quark_spawned)
	_generator.blocked_changed.connect(_refresh_blocked)
	_generator.bias_changed.connect(_refresh_bias)
	_refresh_blocked()
	_refresh_bias()


func _on_quark_spawned(item_id: StringName, _transit_seconds: float) -> void:
	var is_up: bool = item_id == _generator.definition.up_item.id
	var item: ItemDef = _generator.definition.up_item if is_up else _generator.definition.down_item
	(up_outlet if is_up else down_outlet).pop(item.color)
	squash()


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
