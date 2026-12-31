class_name RecipeOption
extends GameButton
## One recipe in the item details: ingredients with how many the player owns,
## and the result. Dimmed while something is missing.

const _DIM_ALPHA: float = 0.5
const _ICON_SIZE: float = 24.0
const _OVERLAP: int = -9

@export var icon_scene: PackedScene

var recipe: RecipeDef

var _simulation: Simulation
var _counts: Array[Label] = []
var _dimmable: Array[CanvasItem] = []

@onready var _name: Label = %Name
@onready var _inputs: HBoxContainer = %Inputs
@onready var _output: ItemIcon = %Output
@onready var _known: Control = %Known
@onready var _locked: Control = %Locked


func setup(simulation: Simulation, new_recipe: RecipeDef) -> void:
	_simulation = simulation
	recipe = new_recipe
	_known.visible = recipe.is_known
	_locked.visible = not recipe.is_known
	disabled = not recipe.is_known
	if not recipe.is_known:
		return
	_name.text = recipe.output.item.name_key
	_output.show_item(recipe.output.item)
	_dimmable = [_name, _output, %Arrow]
	for input: ItemAmount in recipe.inputs:
		if not _counts.is_empty():
			_dimmable.append(_add_label(_inputs, "+", &"StrongLabel"))
		_add_input(input)
	refresh()


func refresh() -> void:
	if not recipe.is_known:
		return
	var missing: Dictionary[StringName, int] = _simulation.hand.missing_inputs(recipe)
	for i: int in recipe.inputs.size():
		var input: ItemAmount = recipe.inputs[i]
		_counts[i].text = tr(&"HAND_OWNED_NEEDED").format({
			"owned": _simulation.inventory.count(input.item.id), "needed": input.count})
		_counts[i].theme_type_variation = &"RecipeMissing" \
				if missing.has(input.item.id) else &"SmallLabel"
	for part: CanvasItem in _dimmable:
		part.modulate.a = 1.0 if missing.is_empty() else _DIM_ALPHA


func _add_input(input: ItemAmount) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 0)
	_inputs.add_child(column)
	var icons: HBoxContainer = HBoxContainer.new()
	icons.mouse_filter = MOUSE_FILTER_IGNORE
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	icons.add_theme_constant_override(&"separation", _OVERLAP)
	column.add_child(icons)
	for i: int in input.count:
		var ball: ItemIcon = icon_scene.instantiate() as ItemIcon
		ball.custom_minimum_size = Vector2.ONE * _ICON_SIZE
		icons.add_child(ball)
		ball.show_item(input.item)
	_dimmable.append(icons)
	_counts.append(_add_label(column, "", &"SmallLabel"))


func _add_label(parent: Control, text_shown: String, style: StringName) -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.theme_type_variation = style
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = text_shown
	parent.add_child(label)
	return label
