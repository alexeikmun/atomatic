class_name NucleonAssemblerView
extends MachineView
## Shows finished nucleons in a front tube and stored quarks in two tubes behind
## it. An icon above the dome shows what it makes. Warns when the output is full, or
## when automatic crafting has to wait. Nucleons stay until the player takes them
## or changes the recipe.

var _simulation: Simulation
var _assembler: AssemblerSim

@onready var _gauges: Array[StorageGauge] = [%GaugeLeft, %GaugeRight]
## Above each of the gauges, in the same order.
@onready var _inlets: Array[TubePort] = [%LeftInlet, %RightInlet]
@onready var _outlet: TubePort = %OutPort
@onready var _sign: ItemSign = %Sign
@onready var _output_gauge: StorageGauge = %OutputGauge
@onready var _craft_glow: GlowPop = %CraftGlow
@onready var _lamp: StatusLamp = %Lamp
@onready var _badge: StatusBadge = %Badge


func bind(simulation: Simulation, machine: SimMachine) -> void:
	super(simulation, machine)
	_simulation = simulation
	_assembler = machine as AssemblerSim
	_assembler.craft_started.connect(_on_craft_started)
	_assembler.craft_finished.connect(_on_craft_finished)
	_bind_gauges()
	_assembler.tray.changed.connect(_refresh_output)
	_assembler.recipe_changed.connect(_refresh_output)
	_assembler.auto_craft_changed.connect(_refresh_output)
	_refresh_output()


func outlet_position(_item_id: StringName) -> Vector3:
	return _outlet.mouth()


func inlet_position(item_id: StringName) -> Vector3:
	return (_inlets[1] if _assembler.input_items()[0].id == item_id else _inlets[0]).mouth()


## The first input goes in the right tube, so that tubes from a generator nest
## inside each other instead of crossing.
func _bind_gauges() -> void:
	var items: Array[ItemDef] = _assembler.input_items()
	for i: int in _gauges.size():
		var item: ItemDef = items[_gauges.size() - 1 - i]
		_gauges[i].bind(_assembler.inputs, item)
		_inlets[i].show_item(item)
	_output_gauge.bind(_assembler.tray, _main_output())


## What the front tube shows: the selected product, unless there is more of
## another one that did not fit in the inventory.
func _main_output() -> ItemDef:
	var main: ItemDef = _assembler.selected_recipe.output.item
	for item: ItemDef in _assembler.output_items():
		if _assembler.tray.count(item.id) > _assembler.tray.count(main.id):
			main = item
	return main


func _on_craft_started(_recipe_id: StringName, _seconds: float) -> void:
	squash(0.14)


func _on_craft_finished(item_id: StringName, _count: int) -> void:
	var color: Color = _simulation.config.find_item(item_id).color
	squash(0.14)
	_craft_glow.pop(color)


func _refresh_output() -> void:
	_output_gauge.show_item(_main_output())
	_outlet.show_item(_assembler.selected_recipe.output.item)
	_sign.show_item(_assembler.selected_recipe.output.item)
	var stop: AssemblerSim.CraftResult = _assembler.auto_stop
	if _assembler.is_tray_full():
		stop = AssemblerSim.CraftResult.TRAY_FULL
	var text: String = CraftText.stop_text(stop, _assembler.auto_missing, _simulation.config)
	_badge.show_message(text)
	_lamp.set_blocked(not text.is_empty())
	interactable.hint_key = &"" if _assembler.tray.total() == 0 else &"NUCLEONS_WAITING"
