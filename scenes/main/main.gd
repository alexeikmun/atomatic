extends Node3D
## Wires the simulation, the world and the UI together.

const _DEBUG_SPEED_SCENE: String = "res://scenes/debug/debug_speed.tscn"

@onready var _ship: ShipRoom = %ShipRoom
@onready var _player: Player = %Player
@onready var _ui: CanvasLayer = %UI
@onready var _prompt: InteractionPrompt = %InteractionPrompt
@onready var _craft_panel: CraftPanel = %CraftPanel
@onready var _bias_panel: BiasPanel = %BiasPanel


func _ready() -> void:
	var simulation: Simulation = Game.simulation
	_player.interactor.target_changed.connect(_prompt.show_target)
	_player.held_items.bind(simulation.carried, simulation.config)
	_ship.machine_used.connect(_on_machine_used)
	_ship.show_simulation(simulation)
	for panel: MachinePanel in [_craft_panel, _bias_panel]:
		panel.closed.connect(_on_panel_closed)
	if OS.is_debug_build():
		_ui.add_child((load(_DEBUG_SPEED_SCENE) as PackedScene).instantiate())


func _on_machine_used(machine: SimMachine) -> void:
	if machine is AssemblerSim:
		_player.controls_enabled = false
		_craft_panel.open(machine as AssemblerSim, Game.simulation.config)
	elif machine is GeneratorSim:
		_player.controls_enabled = false
		_bias_panel.open(machine as GeneratorSim)


func _on_panel_closed() -> void:
	_player.controls_enabled = true
