extends Node3D
## Wires the simulation, the world and the UI together.

const _DEBUG_SPEED_SCENE: String = "res://scenes/debug/debug_speed.tscn"

@onready var _ship: ShipRoom = %ShipRoom
@onready var _player: Player = %Player
@onready var _pointer: WorldPointer = %WorldPointer
@onready var _ui: CanvasLayer = %UI
@onready var _hover_label: HoverLabel = %HoverLabel
@onready var _coin_counter: CoinCounter = %CoinCounter
@onready var _panels: PanelLayer = %PanelLayer


func _ready() -> void:
	var simulation: Simulation = Game.simulation
	_pointer.hovered_changed.connect(_hover_label.show_target)
	_player.held_items.bind(simulation.inventory, simulation.config)
	_coin_counter.bind(simulation.wallet)
	_panels.bind(simulation)
	_panels.open_changed.connect(_on_panels_open_changed)
	_ship.machine_used.connect(_panels.open_machine)
	_ship.show_simulation(simulation)
	if OS.is_debug_build():
		_ui.add_child((load(_DEBUG_SPEED_SCENE) as PackedScene).instantiate())


## The world ignores the player while a panel is open.
func _on_panels_open_changed(is_open: bool) -> void:
	_player.controls_enabled = not is_open
	_pointer.enabled = not is_open
