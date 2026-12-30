class_name NucleonAssemblerView
extends MachineView
## Shows stored quarks, crafts and the output tray.

var _simulation: Simulation
var _assembler: AssemblerSim

@onready var _gauges: Array[StorageGauge] = [%GaugeLeft, %GaugeRight]
@onready var _craft_glow: GlowPop = %CraftGlow
@onready var _lamp: StatusLamp = %Lamp
@onready var _tray_display: ItemDisplay = %TrayDisplay
@onready var _tray_glow: GlowPop = %TrayGlow
@onready var _tray_count: Label3D = %TrayCount
@onready var _tray_badge: StatusBadge = %TrayBadge
@onready var _tray_interactable: Interactable = %TrayInteractable


func bind(simulation: Simulation, machine: SimMachine) -> void:
	super(simulation, machine)
	_simulation = simulation
	_assembler = machine as AssemblerSim
	_assembler.craft_started.connect(_on_craft_started)
	_assembler.craft_finished.connect(_on_craft_finished)
	_assembler.tray.changed.connect(_refresh_tray)
	_simulation.carried.changed.connect(_refresh_tray)
	_tray_display.bind(_assembler.tray, simulation.config)
	_tray_interactable.interacted.connect(_on_tray_used)
	_refresh_tray()


## Assigns the items to the silos, left to right.
func show_storage(left: ItemDef, right: ItemDef) -> void:
	_gauges[0].bind(_assembler.inputs, left)
	_gauges[1].bind(_assembler.inputs, right)


func left_inlet() -> Vector3:
	return _gauges[0].inlet.global_position


func right_inlet() -> Vector3:
	return _gauges[1].inlet.global_position


func _on_craft_started(_recipe_id: StringName, _seconds: float) -> void:
	squash(0.14)


func _on_craft_finished(item_id: StringName, _count: int) -> void:
	var color: Color = _simulation.config.find_item(item_id).color
	squash(0.14)
	_craft_glow.pop(color)
	_tray_glow.global_position = _tray_display.newest_position()
	_tray_glow.pop(color)


func _on_tray_used() -> void:
	_simulation.pick_up_from(_assembler)


func _refresh_tray() -> void:
	var is_full: bool = _assembler.is_tray_full()
	_tray_count.text = tr(&"TRAY_COUNT").format({
		"count": _assembler.tray.total(), "capacity": _assembler.tray.capacity,
	})
	_tray_badge.show_message(tr(&"STATUS_TRAY_FULL") if is_full else "")
	_lamp.set_blocked(is_full)
	if _assembler.tray.total() == 0:
		_tray_interactable.set_prompt(&"PROMPT_TRAY_EMPTY", false)
	elif _simulation.carried.total() >= _simulation.carried.capacity:
		_tray_interactable.set_prompt(&"PROMPT_HANDS_FULL", false)
	else:
		_tray_interactable.set_prompt(&"PROMPT_PICK_UP", true)
