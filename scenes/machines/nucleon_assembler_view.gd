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
	_simulation.inventory.changed.connect(_refresh_tray)
	_bind_gauges()
	_tray_display.bind(_assembler.tray, simulation.config)
	_tray_interactable.interacted.connect(_on_tray_used)
	_refresh_tray()


func inlet_position(item_id: StringName) -> Vector3:
	return _gauge_of(item_id).inlet.global_position


## The first input goes in the right silo, so that tubes from a generator nest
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
	_tray_glow.global_position = _tray_display.newest_position()
	_tray_glow.pop(color)


func _on_tray_used() -> void:
	_simulation.take_all(_assembler)


func _refresh_tray() -> void:
	var is_full: bool = _assembler.is_tray_full()
	_tray_count.text = tr(&"COUNT_OF_CAPACITY").format({
		"count": _assembler.tray.total(), "capacity": _assembler.tray.capacity(),
	})
	_tray_badge.show_message(tr(&"STATUS_TRAY_FULL") if is_full else "")
	_lamp.set_blocked(is_full)
	if _assembler.tray.total() == 0:
		_tray_interactable.hint_key = &"TRAY_EMPTY"
	else:
		_tray_interactable.hint_key = &"" if _has_room_for_tray() else &"INVENTORY_FULL"


func _has_room_for_tray() -> bool:
	return _assembler.tray.item_ids().any(func(item_id: StringName) -> bool:
		return _simulation.inventory.free_space(item_id) > 0)
