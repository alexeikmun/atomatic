class_name AssemblerSim
extends SimMachine
## Stores quarks and crafts them into nucleons, which wait in a tray.

signal craft_started(recipe_id: StringName, seconds: float)
signal craft_finished(item_id: StringName, count: int)

enum CraftResult { OK, UNKNOWN_RECIPE, BUSY, MISSING_INPUTS, TRAY_FULL }

var definition: AssemblerDef
var inputs: ItemBuffer
var tray: ItemBuffer
var _in_transit: Array[TransitItem] = []
var _active_recipe: RecipeDef = null
var _craft_ticks_left: int = 0


func _init(new_definition: AssemblerDef, ticks_per_second: int) -> void:
	super(new_definition, ticks_per_second)
	definition = new_definition
	inputs = ItemBuffer.new(definition.input_capacity, ItemBuffer.Limit.PER_ITEM)
	tray = ItemBuffer.new(definition.tray_capacity, ItemBuffer.Limit.TOTAL)


func tick() -> void:
	_advance_transit()
	_advance_craft()


## Sends one item through the tube. It holds a place in storage while it
## travels. Returns false if there is no room.
func send(item_id: StringName, transit_ticks: int) -> bool:
	if not has_room(item_id):
		return false
	if transit_ticks <= 0:
		inputs.add(item_id)
	else:
		_in_transit.append(TransitItem.new(item_id, transit_ticks))
	return true


## Whether one more item fits, counting those still travelling.
func has_room(item_id: StringName) -> bool:
	return inputs.free_space(item_id) > in_transit_count(item_id)


func is_tray_full() -> bool:
	return tray.total() >= tray.capacity


## How many of each input are lacking for a recipe. Empty if none are.
func missing_inputs(recipe: RecipeDef) -> Dictionary[StringName, int]:
	var missing: Dictionary[StringName, int] = {}
	for input: ItemAmount in recipe.inputs:
		var lacking: int = input.count - inputs.count(input.item.id)
		if lacking > 0:
			missing[input.item.id] = lacking
	return missing


func in_transit_count(item_id: StringName) -> int:
	var found: int = 0
	for item: TransitItem in _in_transit:
		if item.item_id == item_id:
			found += 1
	return found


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


## Travelling items are saved as if they had already arrived.
func save_state() -> Dictionary:
	var stored: Dictionary = inputs.save_state()
	for item: TransitItem in _in_transit:
		var key: String = String(item.item_id)
		stored[key] = SaveReader.get_int(stored, key) + 1
	var data: Dictionary = {"inputs": stored, "tray": tray.save_state()}
	if _active_recipe != null:
		data["recipe"] = String(_active_recipe.id)
		data["craft_ticks_left"] = _craft_ticks_left
	return data


func load_state(data: Dictionary, config: GameConfig) -> void:
	_in_transit.clear()
	inputs.load_state(SaveReader.get_dictionary(data, "inputs"), config)
	tray.load_state(SaveReader.get_dictionary(data, "tray"), config)
	_active_recipe = _find_recipe(StringName(SaveReader.get_text(data, "recipe")))
	if _active_recipe != null:
		_craft_ticks_left = clampi(SaveReader.get_int(data, "craft_ticks_left"),
				0, _to_ticks(_active_recipe.craft_time))
		if _craft_ticks_left == 0:
			_finish_craft()


func _advance_transit() -> void:
	var travelling: Array[TransitItem] = []
	for item: TransitItem in _in_transit:
		item.ticks_left -= 1
		if item.ticks_left > 0:
			travelling.append(item)
		else:
			inputs.add(item.item_id)
	_in_transit = travelling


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
