class_name CraftPanel
extends MachinePanel
## An assembler's inputs, live picture, product switch, recipe and output.

var _simulation: Simulation
var _assembler: AssemblerSim
var _refresh_queued: bool = false

@onready var _inputs: StorageSection = %Inputs
@onready var _output: StorageSection = %Output
@onready var _preview: MachinePreview = %Preview
@onready var _status: StatusPill = %Status
@onready var _switch: ItemSwitch = %Switch
@onready var _card: RecipeCard = %Card


func _ready() -> void:
	super()
	_output.items_taken.connect(items_taken.emit)
	_output.tube_requested.connect(tube_requested.emit)
	_inputs.items_taken.connect(items_taken.emit)
	_switch.item_chosen.connect(_on_product_chosen)
	_inputs.resized.connect(_match_heights)
	_match_heights()


func open(simulation: Simulation, assembler: AssemblerSim, view: MachineView) -> void:
	_simulation = simulation
	if assembler != _assembler:
		_show_assembler(assembler)
	_inputs.show_machine(simulation, assembler)
	_output.main_item = assembler.selected_recipe.output.item
	_output.show_machine(simulation, assembler)
	_preview.show_machine(view)
	_refresh()
	show()
	UiMotion.pop_in(self)


## Where one of its inputs is on screen.
func position_of(item_id: StringName) -> Vector2:
	return _inputs.position_of(item_id)


## Anywhere on the panel works for quarks from the inventory.
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var drag: StackDrag = data as StackDrag
	return drag != null and drag.machine == null \
			and _assembler.inputs.free_space(drag.item_id) > 0


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var drag: StackDrag = data as StackDrag
	_simulation.deposit(_assembler, drag.item_id, drag.slot_index)


func _show_assembler(assembler: AssemblerSim) -> void:
	if _assembler != null:
		_assembler.inputs.changed.disconnect(_queue_refresh)
		_assembler.tray.changed.disconnect(_queue_refresh)
		_assembler.craft_started.disconnect(_on_craft_event)
		_assembler.craft_finished.disconnect(_on_craft_event)
		_assembler.recipe_changed.disconnect(_queue_refresh)
		_assembler.auto_craft_changed.disconnect(_queue_refresh)
	_assembler = assembler
	_assembler.inputs.changed.connect(_queue_refresh)
	_assembler.tray.changed.connect(_queue_refresh)
	_assembler.craft_started.connect(_on_craft_event)
	_assembler.craft_finished.connect(_on_craft_event)
	_assembler.recipe_changed.connect(_queue_refresh)
	_assembler.auto_craft_changed.connect(_queue_refresh)
	var products: Array[ItemDef] = []
	for recipe: RecipeDef in assembler.definition.recipes:
		products.append(recipe.output.item)
	_switch.show_items(products)
	_card.setup(assembler, _simulation.config)


func _on_product_chosen(index: int) -> void:
	_assembler.select_recipe(_assembler.definition.recipes[index].id)


func _on_craft_event(_id: StringName, _amount: float) -> void:
	_queue_refresh()


## One craft changes several things, so update once at the end of the frame.
func _queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	_switch.select(_assembler.definition.recipes.find(_assembler.selected_recipe))
	_output.main_item = _assembler.selected_recipe.output.item
	_card.refresh()
	_refresh_status()


## Keeps both titles on one line, although the output has fewer rows.
func _match_heights() -> void:
	_output.custom_minimum_size.y = _inputs.size.y


func _refresh_status() -> void:
	var stop: String = CraftText.stop_text(
			_assembler.check_craft(), _assembler.missing_inputs(), _simulation.config)
	if not stop.is_empty():
		_status.show_status(stop, true)
	else:
		_status.show_status(tr(&"STATUS_AUTOMATIC"), false)
