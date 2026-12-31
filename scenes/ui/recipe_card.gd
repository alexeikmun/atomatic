class_name RecipeCard
extends PanelContainer
## The selected recipe: its icons, what is missing, and a button that repeats
## while held.

## Seconds before a held button starts repeating, then between crafts.
@export var first_repeat_delay: float = 0.35
@export var repeat_interval: float = 0.12
@export var icon_scene: PackedScene
@export var icon_size: float = 30.0

var _assembler: AssemblerSim
var _config: GameConfig
var _recipe: RecipeDef
var _input_icons: Array[ItemIcon] = []
var _is_held: bool = false
var _repeat_in: float = 0.0

@onready var _icons: HBoxContainer = %Icons
@onready var _arrow: TextureRect = %Arrow
@onready var _status: Label = %Status
@onready var _button: Button = %CraftButton
## Fills until the next automatic craft.
@onready var _meter: MeterBar = %Meter


func _ready() -> void:
	_button.button_down.connect(_on_button_down)


func _process(delta: float) -> void:
	if _meter.visible and is_visible_in_tree():
		_meter.progress = _assembler.auto_progress()
	if not _is_held:
		return
	if not is_visible_in_tree():
		_is_held = false
		return
	_repeat_in -= delta
	if _repeat_in <= 0.0:
		_repeat_in = repeat_interval
		_assembler.craft()


## The button is disabled whenever crafting is impossible, which would end a
## normal press. Watching for the release here lets a hold survive that and
## continue when more quarks arrive.
func _input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	var mouse_released: bool = mouse != null and not mouse.pressed \
			and mouse.button_index == MOUSE_BUTTON_LEFT
	if mouse_released or event.is_action_released(&"ui_accept"):
		_is_held = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_is_held = false


func setup(assembler: AssemblerSim, config: GameConfig) -> void:
	_assembler = assembler
	_config = config
	_recipe = null
	refresh()


func focus_button() -> void:
	# Ready for the keyboard, but without a focus ring for mouse players.
	_button.grab_focus(true)


func refresh() -> void:
	if _recipe != _assembler.selected_recipe:
		_show_recipe(_assembler.selected_recipe)
	var result: AssemblerSim.CraftResult = _assembler.check_craft()
	var missing: Dictionary[StringName, int] = _assembler.missing_inputs()
	_meter.visible = _assembler.is_automatic
	_button.disabled = result != AssemblerSim.CraftResult.OK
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


func _on_button_down() -> void:
	_is_held = true
	_repeat_in = first_repeat_delay
	_assembler.craft()


func _show_recipe(recipe: RecipeDef) -> void:
	_recipe = recipe
	_button.text = recipe.name_key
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
		AssemblerSim.CraftResult.OK:
			return tr(&"CRAFT_AUTOMATIC" if _assembler.is_automatic else &"CRAFT_READY")
		AssemblerSim.CraftResult.BUSY:
			return tr(&"CRAFT_BUSY")
		AssemblerSim.CraftResult.TRAY_FULL:
			return tr(&"CRAFT_OUTPUT_FULL")
	var parts: PackedStringArray = []
	for item_id: StringName in missing:
		parts.append(tr(&"ITEM_AMOUNT").format({
			"count": missing[item_id], "item": tr(_config.find_item(item_id).name_key),
		}))
	return tr(&"CRAFT_MISSING").format({"items": ", ".join(parts)})
