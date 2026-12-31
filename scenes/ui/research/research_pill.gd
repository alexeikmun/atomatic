class_name ResearchPill
extends Button
## The price at the edge of a research node. If the research can start, it turns
## into a button that says so while the node is hovered. It never changes its
## size, so nothing around it moves.

enum Look { PLAIN, READY, INVITING }

const _STYLES: Dictionary[Look, StringName] = {
	Look.PLAIN: &"ResearchPill",
	Look.READY: &"ResearchPillReady",
	Look.INVITING: &"ResearchPillGo",
}
const _DIMMED: float = 0.55
const _INK: Color = Color(0.086, 0.208, 0.184)
const _HEIGHT: float = 28.0
## Longer words get an ellipsis.
const _MAX_WIDTH: float = 208.0
const _PULSE_SECONDS: float = 2.4
const _PULSE_GROWTH: float = 9.0

var look: Look = Look.PLAIN

@onready var _row: HBoxContainer = %Row
@onready var _verb: Label = %Verb
@onready var _coin: Control = %Coin
@onready var _price: Label = %Price
@onready var _halo: Panel = %Halo


func _ready() -> void:
	button_down.connect(_on_down)
	button_up.connect(UiMotion.release.bind(self))


## A slow ring, in step on every node that can be researched.
func _process(_delta: float) -> void:
	_halo.visible = look == Look.READY
	if not _halo.visible or not is_visible_in_tree():
		return
	var age: float = fmod(Time.get_ticks_msec() / 1000.0, _PULSE_SECONDS) / _PULSE_SECONDS
	# It rests between two rings.
	var part: float = minf(age * 1.6, 1.0)
	var growth: float = _PULSE_GROWTH * (1.0 - (1.0 - part) * (1.0 - part))
	_halo.position = -Vector2.ONE * growth
	_halo.size = size + Vector2.ONE * growth * 2.0
	_halo.modulate.a = (1.0 - part) * 0.9


func show_price(price: String, price_color: Color, new_look: Look) -> void:
	look = new_look
	var is_inviting: bool = look == Look.INVITING
	theme_type_variation = _STYLES[look]
	_verb.visible = is_inviting
	_verb.text = tr(&"RESEARCH_START")
	_price.text = price
	_price.add_theme_color_override(&"font_color", _INK if is_inviting else price_color)
	_verb.add_theme_color_override(&"font_color", _INK)
	# Only what a click starts gets the hand.
	mouse_default_cursor_shape = CURSOR_ARROW if look == Look.PLAIN else CURSOR_POINTING_HAND
	_fit()


## Only what is written on it, so the node does not show through.
func set_dimmed(is_dimmed: bool) -> void:
	_row.modulate.a = _DIMMED if is_dimmed else 1.0


## Wide enough for the longer of the two texts, whichever is shown.
func _fit() -> void:
	var gap: float = _row.get_theme_constant(&"separation")
	var margins: float = get_theme_stylebox(&"normal").get_minimum_size().x
	var rest: float = margins + _coin.custom_minimum_size.x + gap + _width_of(_price)
	var word: float = _width_of(_verb)
	var width: float = ceilf(minf(rest + gap + word, _MAX_WIDTH))
	_verb.custom_minimum_size.x = floorf(minf(word, width - rest - gap))
	custom_minimum_size = Vector2(width, _HEIGHT)
	size = custom_minimum_size
	position = Vector2((get_parent_control().size.x - width) * 0.5, position.y)


func _width_of(label: Label) -> float:
	return ceilf(label.get_theme_font(&"font").get_string_size(label.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size(&"font_size")).x) + 1.0


func _on_down() -> void:
	if look != Look.PLAIN:
		UiMotion.press(self)
