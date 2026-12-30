class_name CraftPanel
extends GamePanel
## An assembler's inputs, live picture, recipes and output.

@export var card_scene: PackedScene

var _simulation: Simulation
var _assembler: AssemblerSim
var _cards: Array[RecipeCard] = []
var _refresh_queued: bool = false

@onready var _inputs: StorageSection = %Inputs
@onready var _output: StorageSection = %Output
@onready var _preview: MachinePreview = %Preview
@onready var _status: StatusPill = %Status
@onready var _card_box: VBoxContainer = %Cards


func _ready() -> void:
	super()
	_output.items_taken.connect(items_taken.emit)


func open(simulation: Simulation, assembler: AssemblerSim, view: MachineView) -> void:
	_simulation = simulation
	if assembler != _assembler:
		_show_assembler(assembler)
	_inputs.show_machine(simulation, assembler)
	_output.show_machine(simulation, assembler)
	_preview.show_machine(view)
	_refresh()
	show()
	UiMotion.pop_in(self)
	_cards[0].focus_button()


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
	for card: RecipeCard in _cards:
		card.queue_free()
	_cards.clear()
	_assembler = assembler
	_assembler.inputs.changed.connect(_queue_refresh)
	_assembler.tray.changed.connect(_queue_refresh)
	_assembler.craft_started.connect(_on_craft_event)
	_assembler.craft_finished.connect(_on_craft_event)
	for recipe: RecipeDef in assembler.definition.recipes:
		var card: RecipeCard = card_scene.instantiate() as RecipeCard
		_card_box.add_child(card)
		card.setup(assembler, recipe, _simulation.config)
		_cards.append(card)


func _on_craft_event(_id: StringName, _amount: float) -> void:
	_queue_refresh()


## One craft changes several things, so update once at the end of the frame.
func _queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	for card: RecipeCard in _cards:
		card.refresh()
	_refresh_status()


func _refresh_status() -> void:
	if _assembler.is_crafting():
		_status.show_status(tr(&"CRAFT_BUSY"), false)
	elif _assembler.is_tray_full():
		_status.show_status(tr(&"STATUS_OUTPUT_FULL"), true)
	elif _assembler.definition.recipes.any(_can_craft):
		_status.show_status(tr(&"STATUS_READY"), false)
	else:
		_status.show_status(tr(&"STATUS_NEEDS_QUARKS"), true)


func _can_craft(recipe: RecipeDef) -> bool:
	return _assembler.check_craft(recipe.id) == AssemblerSim.CraftResult.OK
