class_name ResearchCard
extends GameButton
## One node of the research tree. Each state has its own color, and its own icon
## or bar as well.

enum State { READY, TOO_EXPENSIVE, ACTIVE, COMPLETE, LOCKED, UNKNOWN }

const _STYLES: Dictionary[State, StringName] = {
	State.READY: &"ResearchReady",
	State.TOO_EXPENSIVE: &"ResearchOff",
	State.ACTIVE: &"ResearchActive",
	State.COMPLETE: &"ResearchComplete",
	State.LOCKED: &"ResearchOff",
	State.UNKNOWN: &"ResearchOff",
}
const _DIMMED: float = 0.55
const _OUTLINE_COLOR: Color = Color(0.09, 0.08, 0.17)
const _PRICE_COLOR: Color = Color(1.0, 0.965, 0.902)
const _EXPENSIVE_COLOR: Color = Color(1.0, 0.6, 0.36)
const _RAISED: Vector2 = Vector2(0.0, -3.0)
const _RAISE_SECONDS: float = 0.08

@export var complete_icon: Texture2D
@export var locked_icon: Texture2D
@export var expensive_icon: Texture2D

var node: ResearchNodeDef
var state: State = State.LOCKED

var _research: ResearchSim

@onready var _icon: TextureRect = %Icon
@onready var _name: Label = %Name
@onready var _level: Label = %Level
@onready var _mark: TextureRect = %Mark
@onready var _price_box: Control = %PriceBox
@onready var _price: Label = %Price
@onready var _coin: CanvasItem = %Coin
@onready var _meter: MeterBar = %Meter
@onready var _percent: Label = %Percent
@onready var _selection: Control = %Selection
@onready var _glow: GlowPulse = %Glow


func _ready() -> void:
	super()
	mouse_entered.connect(_update_raised)
	mouse_exited.connect(_update_raised)


func _process(_delta: float) -> void:
	if state == State.ACTIVE and is_visible_in_tree():
		_meter.progress = _research.progress()
		_percent.text = tr(&"PERCENT").format({"value": floori(_meter.progress * 100.0)})


func show_node(new_node: ResearchNodeDef, research: ResearchSim) -> void:
	node = new_node
	_research = research
	_icon.texture = node.icon
	_name.text = node.name_key if node.is_known else &"RESEARCH_UNKNOWN"
	refresh()


func set_selected(is_selected: bool) -> void:
	_selection.visible = is_selected


func refresh() -> void:
	state = state_of(node, _research)
	theme_type_variation = _STYLES[state]
	var is_dim: bool = state == State.TOO_EXPENSIVE or state == State.LOCKED
	_icon.self_modulate = _OUTLINE_COLOR if state == State.UNKNOWN else Color.WHITE
	for part: CanvasItem in [_icon, _name, _level, _coin]:
		part.modulate.a = _DIMMED if is_dim else 1.0
	_level.text = ResearchText.level(_research.level_of(node.id), node.max_level)
	_level.visible = node.is_known
	_price.text = NumberFormatter.format(_research.next_cost(node))
	_price.add_theme_color_override(&"font_color",
			_EXPENSIVE_COLOR if state == State.TOO_EXPENSIVE else _PRICE_COLOR)
	_price.modulate.a = _DIMMED if state == State.LOCKED else 1.0
	_price_box.visible = state == State.READY or is_dim
	_price_box.theme_type_variation = &"ResearchPriceReady" if state == State.READY \
			else &"ResearchPrice"
	_meter.visible = state == State.ACTIVE
	_mark.texture = _mark_icon()


## It was just finished.
func celebrate() -> void:
	UiMotion.bounce(self)
	_glow.pulse()


static func state_of(shown: ResearchNodeDef, research: ResearchSim) -> State:
	if not shown.is_known:
		return State.UNKNOWN
	if research.active == shown:
		return State.ACTIVE
	if research.is_complete(shown):
		return State.COMPLETE
	if research.is_locked(shown):
		return State.LOCKED
	return State.READY if research.missing_coins(shown).is_zero() else State.TOO_EXPENSIVE


func _mark_icon() -> Texture2D:
	match state:
		State.COMPLETE:
			return complete_icon
		State.LOCKED, State.UNKNOWN:
			return locked_icon
		State.TOO_EXPENSIVE:
			return expensive_icon
	return null


## Only how it is drawn moves, so the mouse cannot fall off its edge.
func _update_raised() -> void:
	offset_transform_enabled = true
	create_tween().tween_property(self, ^"offset_transform_position",
			_RAISED if is_hovered() else Vector2.ZERO, _RAISE_SECONDS) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
