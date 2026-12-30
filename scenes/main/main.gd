extends Node3D
## Wires the simulation, the world and the UI together.

const _DEBUG_SPEED_SCENE: String = "res://scenes/debug/debug_speed.tscn"

@onready var _ship: ShipRoom = %ShipRoom
@onready var _player: Player = %Player
@onready var _pointer: WorldPointer = %WorldPointer
@onready var _ui: CanvasLayer = %UI
@onready var _hover_label: HoverLabel = %HoverLabel
@onready var _backdrop: PanelBackdrop = %PanelBackdrop
@onready var _craft_panel: CraftPanel = %CraftPanel
@onready var _bias_panel: BiasPanel = %BiasPanel


func _ready() -> void:
	var simulation: Simulation = Game.simulation
	_pointer.hovered_changed.connect(_hover_label.show_target)
	_player.held_items.bind(simulation.carried, simulation.config)
	_ship.machine_used.connect(_on_machine_used)
	_ship.show_simulation(simulation)
	for panel: MachinePanel in [_craft_panel, _bias_panel]:
		panel.closed.connect(_set_world_active.bind(true))
		_backdrop.clicked.connect(panel.close)
	_set_world_active(true)
	if OS.is_debug_build():
		_ui.add_child((load(_DEBUG_SPEED_SCENE) as PackedScene).instantiate())


func _on_machine_used(machine: SimMachine) -> void:
	if machine is AssemblerSim:
		_set_world_active(false)
		_craft_panel.open(machine as AssemblerSim, Game.simulation.config)
	elif machine is GeneratorSim:
		_set_world_active(false)
		_bias_panel.open(machine as GeneratorSim)


## The world ignores the player while a panel is open.
func _set_world_active(is_active: bool) -> void:
	_player.controls_enabled = is_active
	_pointer.enabled = is_active
	_backdrop.visible = not is_active
