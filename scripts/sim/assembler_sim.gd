class_name AssemblerSim
extends SimMachine
## Stores quarks and crafts them into nucleons, which wait in a tray.

signal craft_started(recipe_id: StringName, seconds: float)
signal craft_finished(item_id: StringName, count: int)

enum CraftResult { OK, UNKNOWN_RECIPE, BUSY, MISSING_INPUTS, TRAY_FULL }

var definition: AssemblerDef
var inputs: ItemBuffer
var tray: ItemBuffer
var _active_recipe: RecipeDef = null
var _craft_ticks_left: int = 0


func _init(new_definition: AssemblerDef, ticks_per_second: int) -> void:
	super(new_definition, ticks_per_second)
	definition = new_definition
	inputs = ItemBuffer.with_limits(definition.input_storage)
	tray = ItemBuffer.with_shared_limit(definition.tray_capacity)


func tick() -> void:
	_advance_craft()


func input_storage() -> ItemBuffer:
	return inputs


func input_items() -> Array[ItemDef]:
	var items: Array[ItemDef] = []
	for limit: ItemAmount in definition.input_storage:
		items.append(limit.item)
	return items


func output_storage() -> ItemBuffer:
	return tray


func output_items() -> Array[ItemDef]:
	var items: Array[ItemDef] = []
	for recipe: RecipeDef in definition.recipes:
		if not items.has(recipe.output.item):
			items.append(recipe.output.item)
	return items


func is_tray_full() -> bool:
	return tray.total() >= tray.capacity()


## How many of each input are lacking for a recipe. Empty if none are.
func missing_inputs(recipe: RecipeDef) -> Dictionary[StringName, int]:
	var missing: Dictionary[StringName, int] = {}
	for input: ItemAmount in recipe.inputs:
		var lacking: int = input.count - inputs.count(input.item.id)
		if lacking > 0:
			missing[input.item.id] = lacking
	return missing


func is_crafting() -> bool:
	return _active_recipe != null


## From 0 to 1; 0 when idle.
func craft_progress() -> float:
	if _active_recipe == null:
		return 0.0
	return 1.0 - float(_craft_ticks_left) / _to_ticks(_active_recipe.craft_time)


## What craft() would return right now. A full tray is reported before missing
## inputs, because more quarks would not help.
func check_craft(recipe_id: StringName) -> CraftResult:
	var recipe: RecipeDef = _find_recipe(recipe_id)
	if recipe == null:
		return CraftResult.UNKNOWN_RECIPE
	if is_crafting():
		return CraftResult.BUSY
	if tray.free_space(recipe.output.item.id) < recipe.output.count:
		return CraftResult.TRAY_FULL
	if not missing_inputs(recipe).is_empty():
		return CraftResult.MISSING_INPUTS
	return CraftResult.OK


## Uses the inputs now. The output reaches the tray after craft_time, or
## right away if it is 0.
func craft(recipe_id: StringName) -> CraftResult:
	var result: CraftResult = check_craft(recipe_id)
	if result != CraftResult.OK:
		return result
	var recipe: RecipeDef = _find_recipe(recipe_id)
	for input: ItemAmount in recipe.inputs:
		inputs.remove(input.item.id, input.count)
	_active_recipe = recipe
	_craft_ticks_left = _to_ticks(recipe.craft_time)
	craft_started.emit(recipe.id, recipe.craft_time)
	if _craft_ticks_left == 0:
		_finish_craft()
	return result


func save_state() -> Dictionary:
	var data: Dictionary = {"inputs": inputs.save_state(), "tray": tray.save_state()}
	if _active_recipe != null:
		data["recipe"] = String(_active_recipe.id)
		data["craft_ticks_left"] = _craft_ticks_left
	return data


func load_state(data: Dictionary, config: GameConfig) -> void:
	inputs.load_state(SaveReader.get_dictionary(data, "inputs"), config)
	tray.load_state(SaveReader.get_dictionary(data, "tray"), config)
	_active_recipe = _find_recipe(StringName(SaveReader.get_text(data, "recipe")))
	if _active_recipe != null:
		_craft_ticks_left = clampi(SaveReader.get_int(data, "craft_ticks_left"),
				0, _to_ticks(_active_recipe.craft_time))
		if _craft_ticks_left == 0:
			_finish_craft()


func _advance_craft() -> void:
	if _active_recipe == null:
		return
	_craft_ticks_left -= 1
	if _craft_ticks_left <= 0:
		_finish_craft()


func _finish_craft() -> void:
	var output: ItemAmount = _active_recipe.output
	_active_recipe = null
	_craft_ticks_left = 0
	# Nothing else fills the tray during a craft, so the space is still free.
	tray.add(output.item.id, output.count)
	craft_finished.emit(output.item.id, output.count)


func _find_recipe(recipe_id: StringName) -> RecipeDef:
	for recipe: RecipeDef in definition.recipes:
		if recipe.id == recipe_id:
			return recipe
	return null
