class_name VisitCounter
extends MarginContainer
## Counts down to the trader's next visit, beside the coins. While he is docked,
## it shows his face and the time he stays, and glows to invite a click. A click
## opens the trade window.

signal pressed

const _WARNING_COLOR: Color = Color(1.0, 0.76, 0.36)
const _HERE_COLOR: Color = Color(0.55, 1.0, 1.0)
const _GAP: float = 8.0
const _GLOW_SECONDS: float = 1.4
const _FAINTEST_GLOW: float = 0.15

@export var time_icon: Texture2D
@export var trader_icon: Texture2D

## While a window lies over it.
var is_covered: bool = false:
	set(value):
		is_covered = value
		_refresh()

var _trader: TraderSim
var _neighbor: Control
var _shown_seconds: int = -1
var _glow_time: float = 0.0

@onready var _button: Button = %Button
@onready var _icon: TextureRect = %Icon
@onready var _label: Label = %Label
@onready var _glow: Panel = %Glow


func _ready() -> void:
	_button.pressed.connect(pressed.emit)


## It stays at the left of the neighbor, however wide that gets.
func bind(simulation: Simulation, neighbor: Control) -> void:
	_trader = simulation.trader
	_trader.scheduled.connect(_refresh)
	_trader.arrived.connect(_on_arrived)
	_trader.left.connect(func(_sale: TraderSale) -> void: _refresh())
	_neighbor = neighbor
	_neighbor.resized.connect(_place)
	_refresh()


func _process(delta: float) -> void:
	if not visible or _trader == null:
		return
	if ceili(_trader.seconds_left()) != _shown_seconds:
		_refresh_time()
	_update_glow(delta)


func _on_arrived() -> void:
	_refresh()
	UiMotion.pop_in(self)


func _refresh() -> void:
	visible = not is_covered and _trader.phase != TraderSim.Phase.NOT_STARTED
	_button.tooltip_text = "TRADER_BUTTON" if _trader.is_docked() else "TRADER_BUTTON_AWAY"
	_icon.texture = trader_icon if _trader.is_docked() else time_icon
	_button.theme_type_variation = &"TopCall" if _trader.is_docked() else &"TopButton"
	_refresh_time()


## Once the trade window is open, there is nothing left to invite to.
func _update_glow(delta: float) -> void:
	_glow.visible = _trader.is_docked() and not _trader.is_waiting
	_glow_time = fmod(_glow_time + delta, _GLOW_SECONDS) if _glow.visible else 0.0
	var brightness: float = 0.5 + 0.5 * cos(TAU * _glow_time / _GLOW_SECONDS)
	_glow.modulate.a = lerpf(_FAINTEST_GLOW, 1.0, brightness)


func _refresh_time() -> void:
	_shown_seconds = ceili(_trader.seconds_left())
	_label.text = TradeText.countdown(_trader.seconds_left())
	_label.modulate = _HERE_COLOR if _trader.is_docked() else Color.WHITE
	if _trader.is_near():
		_label.modulate = _WARNING_COLOR
		UiMotion.bump(self)
	_place()


func _place() -> void:
	offset_right = _neighbor.offset_right - _neighbor.size.x - _GAP
	offset_left = offset_right
	offset_top = _neighbor.offset_top
	offset_bottom = offset_top + _neighbor.size.y
