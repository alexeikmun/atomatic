class_name CraftPanel
extends MachinePanel
## Lists an assembler's recipes and its current stock.

@export var card_scene: PackedScene

var _assembler: AssemblerSim
var _cards: Array[RecipeCard] = []
var _refresh_queued: bool = false

@onready var _card_row: HBoxContainer = %Cards
@onready var _tray_label: Label = %TrayLabel


func open(assembler: AssemblerSim, config: GameConfig) -> void:
	if assembler != _assembler:
		_show_assembler(assembler, config)
	_refresh()
	show()
	_cards[0].focus_button()


func _show_assembler(assembler: AssemblerSim, config: GameConfig) -> void:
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
		_card_row.add_child(card)
		card.setup(assembler, recipe, config)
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
	_tray_label.text = tr(&"CRAFT_TRAY").format({
		"count": _assembler.tray.total(), "capacity": _assembler.tray.capacity,
	})
	for card: RecipeCard in _cards:
		card.refresh()
