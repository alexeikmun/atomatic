class_name RecipeCard
extends PanelContainer
## The selected recipe: its icons, how often it is made and what is missing.

@export var icon_scene: PackedScene
@export var icon_size: float = 30.0

var _assembler: AssemblerSim
var _config: GameConfig
var _recipe: RecipeDef
var _input_icons: Array[ItemIcon] = []

@onready var _icons: HBoxContainer = %Icons
@onready var _arrow: TextureRect = %Arrow
@onready var _status: Label = %Status
@onready var _pace: Label = %Pace
## Fills until the next craft.
@onready var _meter: MeterBar = %Meter


func _process(_delta: float) -> void:
	if _assembler != null and is_visible_in_tree():
		_meter.progress = _assembler.auto_progress()


func setup(assembler: AssemblerSim, config: GameConfig) -> void:
	_assembler = assembler
	_config = config
	_recipe = null
	refresh()


func refresh() -> void:
	if _recipe != _assembler.selected_recipe:
		_show_recipe(_assembler.selected_recipe)
	var result: AssemblerSim.CraftResult = _assembler.check_craft()
	var missing: Dictionary[StringName, int] = _assembler.missing_inputs()
	_pace.text = ResearchText.craft_pace(_assembler.seconds_per_craft())
	# While it waits for something, the text needs the room.
	_meter.visible = not _needs_help(result)
	_status.text = _status_text(result, missing)
	_status.theme_type_variation = &"SmallWarning" \
			if _needs_help(result) else &"SmallLabel"
	var icon: int = 0
	for input: ItemAmount in _recipe.inputs:
		var stored: int = input.count - missing.get(input.item.id, 0)
		for i: int in input.count:
			_input_icons[icon].show_item(input.item, i >= stored)
			icon += 1


func _needs_help(result: AssemblerSim.CraftResult) -> bool:
	return result == AssemblerSim.CraftResult.MISSING_INPUTS \
			or result == AssemblerSim.CraftResult.TRAY_FULL


func _show_recipe(recipe: RecipeDef) -> void:
	_recipe = recipe
	for icon: Node in _icons.get_children():
		if icon != _arrow:
			_icons.remove_child(icon)
			icon.queue_free()
	_input_icons.clear()
	for input: ItemAmount in recipe.inputs:
		for i: int in input.count:
			_input_icons.append(_add_icon(input.item))
	_icons.move_child(_arrow, -1)
	for i: int in recipe.output.count:
		_add_icon(recipe.output.item)


func _add_icon(item: ItemDef) -> ItemIcon:
	var icon: ItemIcon = icon_scene.instantiate() as ItemIcon
	_icons.add_child(icon)
	icon.custom_minimum_size = Vector2.ONE * icon_size
	icon.show_item(item)
	return icon


func _status_text(
		result: AssemblerSim.CraftResult, missing: Dictionary[StringName, int]
) -> String:
	match result:
		AssemblerSim.CraftResult.OK, AssemblerSim.CraftResult.BUSY:
			return tr(&"CRAFT_AUTOMATIC")
		AssemblerSim.CraftResult.TRAY_FULL:
			return tr(&"CRAFT_OUTPUT_FULL")
	return tr(&"CRAFT_MISSING").format({"items": CraftText.item_amounts(missing, _config)})
