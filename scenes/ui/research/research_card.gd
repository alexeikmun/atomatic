class_name ResearchCard
extends GameButton
## One node of the research tree. Each state has its own color, and its own icon
## or bar as well. A click on it only selects it; its price starts the research.

## The price was clicked, whether it can start or not.
signal start_requested
## The mouse came to the node or its price, or left both.
signal hover_changed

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
const _RAISED: Vector2 = Vector2(0.0, -5.0)
const _RAISE_SECONDS: float = 0.08

@export var complete_icon: Texture2D
@export var locked_icon: Texture2D
@export var expensive_icon: Texture2D
@export var busy_icon: Texture2D

var node: ResearchNodeDef
var state: State = State.LOCKED
var is_under_mouse: bool = false

var _research: ResearchSim
var _is_raised: bool = false

@onready var _icon: TextureRect = %Icon
@onready var _name: Label = %Name
@onready var _type: Label = %Type
@onready var _mark: TextureRect = %Mark
@onready var _pill: ResearchPill = %Pill
@onready var _required: Control = %Required
@onready var _meter: MeterBar = %Meter
@onready var _percent: Label = %Percent
@onready var _selection: Control = %Selection
@onready var _glow: GlowPulse = %Glow


func _ready() -> void:
	super()
	_pill.pressed.connect(start_requested.emit)
	for part: Control in [self, _pill]:
		# Later, because between the two the mouse leaves one before it enters the
		# other.
		part.mouse_entered.connect(_update_hover, CONNECT_DEFERRED)
		part.mouse_exited.connect(_update_hover, CONNECT_DEFERRED)


func _process(_delta: float) -> void:
	if state == State.ACTIVE and is_visible_in_tree():
		_meter.progress = _research.progress()
		_percent.text = tr(&"PERCENT").format({"value": floori(_meter.progress * 100.0)})


func show_node(new_node: ResearchNodeDef, research: ResearchSim) -> void:
	node = new_node
	_research = research
	_icon.texture = node.icon
	_name.text = node.name_key
	refresh()


func set_selected(is_selected: bool) -> void:
	_selection.visible = is_selected


## Another node needs this one.
func set_required(is_required: bool) -> void:
	_required.visible = is_required


## Where coins that pay for it go, on the screen.
func price_position() -> Vector2:
	return _pill.get_global_rect().get_center()


## The research started, and the last coin arrived.
func receive() -> void:
	UiMotion.bump(_meter)


## It cannot start.
func refuse() -> void:
	UiMotion.shake(_pill)


func refresh() -> void:
	state = state_of(node, _research)
	theme_type_variation = _STYLES[state]
	var is_dim: bool = state == State.TOO_EXPENSIVE or state == State.LOCKED
	_icon.self_modulate = _OUTLINE_COLOR if state == State.UNKNOWN else Color.WHITE
	for part: CanvasItem in [_icon, _name, _type]:
		part.modulate.a = _DIMMED if is_dim else 1.0
	_type.text = ResearchText.type(node, _research.level_of(node.id))
	var can_start: bool = _research.check(node.id) == ResearchSim.Result.OK
	var look: ResearchPill.Look = ResearchPill.Look.PLAIN
	if can_start:
		look = ResearchPill.Look.INVITING if is_under_mouse else ResearchPill.Look.READY
	_pill.show_price(NumberFormatter.format(_research.next_cost(node)),
			_EXPENSIVE_COLOR if state == State.TOO_EXPENSIVE else _PRICE_COLOR, look)
	_pill.set_dimmed(state == State.LOCKED)
	_pill.visible = state == State.READY or is_dim
	# The bar takes the place of the price.
	_meter.position = _pill.position
	_meter.size = _pill.size
	_meter.visible = state == State.ACTIVE
	_mark.texture = _mark_icon()
	tooltip_text = "" if can_start or state == State.ACTIVE or state == State.UNKNOWN \
			else ResearchText.refusal(node, _research)
	_pill.tooltip_text = tooltip_text
	_glow.is_lit = can_start and is_under_mouse
	_raise(can_start and is_under_mouse)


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
		State.READY:
			# It only waits for the other research.
			return busy_icon if _research.active != null else null
	return null


func _update_hover() -> void:
	var hovered: Control = get_viewport().gui_get_hovered_control()
	var is_now: bool = hovered == self or hovered == _pill
	if is_now != is_under_mouse:
		is_under_mouse = is_now
		refresh()
		hover_changed.emit()


## Only how it is drawn moves, so the mouse cannot fall off its edge.
func _raise(is_up: bool) -> void:
	if is_up == _is_raised:
		return
	_is_raised = is_up
	offset_transform_enabled = true
	create_tween().tween_property(self, ^"offset_transform_position",
			_RAISED if is_up else Vector2.ZERO, _RAISE_SECONDS) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
