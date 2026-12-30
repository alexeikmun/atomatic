class_name NucleonAssemblerView
extends MachineView
## Shows stored quarks in two inner tubes, and crafts. Warns when the output is
## full. Finished nucleons stay inside until they are taken from the panel.

var _simulation: Simulation
var _assembler: AssemblerSim

@onready var _gauges: Array[StorageGauge] = [%GaugeLeft, %GaugeRight]
@onready var _craft_glow: GlowPop = %CraftGlow
@onready var _lamp: StatusLamp = %Lamp
@onready var _badge: StatusBadge = %Badge


func bind(simulation: Simulation, machine: SimMachine) -> void:
	super(simulation, machine)
	_simulation = simulation
	_assembler = machine as AssemblerSim
	_assembler.craft_started.connect(_on_craft_started)
	_assembler.craft_finished.connect(_on_craft_finished)
	_assembler.tray.changed.connect(_refresh_output)
	_bind_gauges()
	_refresh_output()


func inlet_position(item_id: StringName) -> Vector3:
	return _gauge_of(item_id).inlet.global_position


## The first input goes in the right tube, so that tubes from a generator nest
## inside each other instead of crossing.
func _bind_gauges() -> void:
	var items: Array[ItemDef] = _assembler.input_items()
	for i: int in _gauges.size():
		_gauges[i].bind(_assembler.inputs, items[_gauges.size() - 1 - i])


func _gauge_of(item_id: StringName) -> StorageGauge:
	return _gauges[1] if _assembler.input_items()[0].id == item_id else _gauges[0]


func _on_craft_started(_recipe_id: StringName, _seconds: float) -> void:
	squash(0.14)


func _on_craft_finished(item_id: StringName, _count: int) -> void:
	var color: Color = _simulation.config.find_item(item_id).color
	squash(0.14)
	_craft_glow.pop(color)


func _refresh_output() -> void:
	var is_full: bool = _assembler.is_tray_full()
	_badge.show_message(tr(&"STATUS_OUTPUT_FULL") if is_full else "")
	_lamp.set_blocked(is_full)
	interactable.hint_key = &"" if _assembler.tray.total() == 0 else &"NUCLEONS_WAITING"
