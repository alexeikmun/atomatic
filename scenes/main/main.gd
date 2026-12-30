extends Node3D
## Wires the simulation, the world and the UI together.

const _DEBUG_SPEED_SCENE: String = "res://scenes/debug/debug_speed.tscn"

@onready var _ship: ShipRoom = %ShipRoom
@onready var _player: Player = %Player
@onready var _camera: FollowCamera = %FollowCamera
@onready var _pointer: WorldPointer = %WorldPointer
@onready var _ui: CanvasLayer = %UI
@onready var _hover_label: HoverLabel = %HoverLabel
@onready var _coin_counter: CoinCounter = %CoinCounter
@onready var _panels: PanelLayer = %PanelLayer
@onready var _coin_shower: CoinShower = %CoinShower


func _ready() -> void:
	var simulation: Simulation = Game.simulation
	_pointer.hovered_changed.connect(_hover_label.show_target)
	_coin_counter.bind(simulation.wallet)
	_coin_shower.target = _coin_counter.coin_position
	_coin_shower.coin_arrived.connect(_coin_counter.bump)
	_ship.coins_paid.connect(_coin_shower.burst)
	_panels.bind(simulation, _player)
	_panels.open_changed.connect(_on_panels_open_changed)
	_panels.lift_changed.connect(_on_lift_changed)
	_ship.machine_used.connect(_on_machine_used)
	_ship.show_simulation(simulation)
	simulation.leftovers_collected.connect(_on_leftovers_collected)
	if OS.is_debug_build():
		_ui.add_child((load(_DEBUG_SPEED_SCENE) as PackedScene).instantiate())


func _on_machine_used(machine: SimMachine) -> void:
	_panels.open_machine(machine, _ship.view_of(machine))


func _on_leftovers_collected(machine: SimMachine, item_id: StringName, count: int) -> void:
	_panels.show_collected(Game.simulation.config.find_item(item_id), count,
			_ship.view_of(machine).outlet_position(item_id))


## The world ignores the player while a panel is open.
func _on_panels_open_changed(is_open: bool) -> void:
	_player.controls_enabled = not is_open
	_pointer.enabled = not is_open
	_camera.controls_enabled = not is_open


func _on_lift_changed(meters: float) -> void:
	_camera.lift = meters
