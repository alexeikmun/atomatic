class_name ResearchDetails
extends PanelContainer
## Explains one research node and starts it.

signal research_requested(node: ResearchNodeDef)

const _OUTLINE_COLOR: Color = Color(0.3, 0.27, 0.5)
const _GOOD_COLOR: Color = Color(0.49, 0.94, 0.66)
const _PRICE_COLOR: Color = Color(1.0, 0.965, 0.902)
const _EXPENSIVE_COLOR: Color = Color(1.0, 0.6, 0.36)

@export var met_icon: Texture2D
@export var unmet_icon: Texture2D

var node: ResearchNodeDef

var _research: ResearchSim

@onready var _name: Label = %Name
@onready var _level: Label = %Level
@onready var _icon: TextureRect = %Icon
@onready var _info: Label = %Info
@onready var _effects: GridContainer = %Effects
@onready var _needs: VBoxContainer = %Needs
@onready var _cost_box: Control = %CostBox
@onready var _price: Label = %Price
@onready var _time: Label = %Time
@onready var _progress_box: Control = %ProgressBox
@onready var _meter: MeterBar = %Meter
@onready var _percent: Label = %Percent
@onready var _time_left: Label = %TimeLeft
@onready var _button: Button = %ResearchButton
@onready var _reason: Label = %Reason


func _ready() -> void:
	_button.pressed.connect(func() -> void: research_requested.emit(node))


func _process(_delta: float) -> void:
	if _progress_box.visible and is_visible_in_tree():
		_meter.progress = _research.progress()
		_percent.text = tr(&"PERCENT").format({"value": floori(_meter.progress * 100.0)})
		_time_left.text = tr(&"SECONDS").format({"value": ceili(_research.seconds_left())})


func bind(research: ResearchSim) -> void:
	_research = research


func show_node(new_node: ResearchNodeDef) -> void:
	node = new_node
	refresh()


func refresh() -> void:
	if node == null:
		return
	var is_active: bool = _research.active == node
	var is_complete: bool = _research.is_complete(node)
	_name.text = node.name_key if node.is_known else &"RESEARCH_UNKNOWN"
	_level.text = ResearchText.level(_research.level_of(node.id), node.max_level)
	_level.visible = node.is_known
	_icon.texture = node.icon
	_icon.self_modulate = Color.WHITE if node.is_known else _OUTLINE_COLOR
	_info.text = node.description_key if node.is_known else &"RESEARCH_UNKNOWN_INFO"
	_show_effects(is_complete)
	_show_needs(is_complete or is_active)
	_cost_box.visible = node.is_known and not is_complete and not is_active
	_price.text = NumberFormatter.format(_research.next_cost(node))
	_price.add_theme_color_override(&"font_color", _PRICE_COLOR
			if _research.missing_coins(node).is_zero() else _EXPENSIVE_COLOR)
	_time.text = tr(&"SECONDS").format({"value": roundi(node.seconds)})
	_progress_box.visible = is_active
	_button.visible = node.is_known and not is_complete and not is_active
	_show_reason()


## Current value, and the next one unless there is none.
func _show_effects(is_complete: bool) -> void:
	_clear(_effects)
	_effects.visible = node.is_known
	for effect: ResearchEffectDef in node.effects:
		var bonus: int = _research.bonus(effect.machine.id, effect.kind)
		_add_label(_effects, tr(effect.label_key), &"SmallLabel") \
				.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value: String = ResearchText.effect_value(effect, bonus)
		if not is_complete:
			value = tr(&"EFFECT_CHANGE").format({"from": value,
					"to": ResearchText.effect_value(effect, bonus + effect.amount_per_level)})
		_add_label(_effects, value, &"StrongLabel") \
				.add_theme_color_override(&"font_color", _GOOD_COLOR)


func _show_needs(is_hidden: bool) -> void:
	_clear(_needs)
	_needs.visible = false
	if is_hidden:
		return
	for machine: MachineDef in _research.missing_machines():
		_add_need(tr(&"RESEARCH_NEEDS_MACHINE").format({"machine": tr(machine.name_key)}), false)
	for requirement: ResearchRequirement in node.requirements:
		var needed: ResearchNodeDef = _research.tree.find_node(requirement.node_id)
		_add_need(tr(&"RESEARCH_NEEDS_NODE").format({
			"name": tr(needed.name_key), "level": requirement.level,
		}), _research.is_met(requirement))


## What is missing for a locked one is already in the list above.
func _show_reason() -> void:
	var result: ResearchSim.Result = _research.check(node.id)
	_button.disabled = result != ResearchSim.Result.OK
	_reason.text = ""
	match result:
		ResearchSim.Result.MAX_LEVEL:
			_reason.text = tr(&"RESEARCH_COMPLETE")
		ResearchSim.Result.NOT_ENOUGH_COINS:
			_reason.text = tr(&"BUILD_MISSING_COINS").format({
				"amount": NumberFormatter.format(_research.missing_coins(node))})
		ResearchSim.Result.BUSY:
			if _research.active != node:
				_reason.text = tr(&"RESEARCH_BUSY").format(
						{"name": tr(_research.active.name_key)})
	_reason.visible = not _reason.text.is_empty()


func _add_need(text: String, is_met: bool) -> void:
	_needs.visible = true
	var row: HBoxContainer = HBoxContainer.new()
	_needs.add_child(row)
	var icon: TextureRect = TextureRect.new()
	icon.texture = met_icon if is_met else unmet_icon
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(18.0, 18.0)
	row.add_child(icon)
	var label: Label = _add_label(row, text, &"SmallLabel" if is_met else &"SmallWarning")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _add_label(parent: Control, text: String, style: StringName) -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.theme_type_variation = style
	label.text = text
	parent.add_child(label)
	return label


func _clear(parent: Control) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
