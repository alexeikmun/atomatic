class_name ItemDetails
extends PanelContainer
## Explains the selected item, crafts with it by hand and discards its stack.

## Seconds before a held button starts repeating, then between steps.
const _FIRST_REPEAT: float = 0.35
const _REPEAT: float = 0.06
## Between this panel and the inventory.
const _GAP: float = 18.0

@export var option_scene: PackedScene

var _simulation: Simulation
var _item: ItemDef
var _slot_index: int = -1
var _recipe: RecipeDef
var _count: int = 1
var _options: Array[RecipeOption] = []
var _is_confirming: bool = false
var _held_step: int = 0
var _repeat_in: float = 0.0
var _refresh_queued: bool = false

@onready var _icon: ItemIcon = %Icon
@onready var _name: Label = %Name
@onready var _owned: Label = %Owned
@onready var _info: Label = %Info
@onready var _coin: Control = %Coin
@onready var _price: Label = %Price
@onready var _discard: Button = %DiscardButton
@onready var _confirm_timer: Timer = %ConfirmTimer
@onready var _recipes: VBoxContainer = %Recipes
@onready var _no_recipes: Label = %NoRecipes
@onready var _crafting: Control = %Crafting
@onready var _minus: Button = %MinusButton
@onready var _plus: Button = %PlusButton
@onready var _max: Button = %MaxButton
@onready var _amount: Label = %Count
@onready var _craft: Button = %CraftButton
@onready var _pointer: SidePointer = %Pointer


func _ready() -> void:
	hide()
	_discard.pressed.connect(_on_discard_pressed)
	_confirm_timer.timeout.connect(_stop_confirming)
	_minus.button_down.connect(_start_step.bind(-1))
	_plus.button_down.connect(_start_step.bind(1))
	for button: Button in [_minus, _plus]:
		button.button_up.connect(_stop_step)
	_max.pressed.connect(_on_max_pressed)
	_craft.pressed.connect(_on_craft_pressed)


func _process(delta: float) -> void:
	if _held_step == 0:
		return
	_repeat_in -= delta
	if _repeat_in <= 0.0:
		_repeat_in = _REPEAT
		_change_count(_held_step)


func bind(simulation: Simulation) -> void:
	_simulation = simulation
	_simulation.inventory.changed.connect(_queue_refresh)
	_simulation.hand.changed.connect(_queue_refresh)


## Shows an item and the stack that can be discarded. Null hides the panel.
func show_item(item: ItemDef, slot_index: int) -> void:
	_stop_confirming()
	_stop_step()
	_slot_index = slot_index
	if item == null:
		_item = null
		hide()
		return
	if item != _item:
		_item = item
		_show_recipes()
	_refresh()
	if not visible:
		show()
		UiMotion.pop_in(self)


## Stands to the right of the inventory, pointing at the middle of a slot.
func place_beside(panel: Rect2, slot_center_y: float) -> void:
	position = Vector2(panel.end.x + _GAP, panel.position.y)
	_pointer.position.y = slot_center_y - global_position.y - _pointer.size.y * 0.5


func _queue_refresh() -> void:
	if visible and not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	if _item == null:
		return
	_icon.show_item(_item)
	_name.text = _item.name_key
	_owned.text = tr(&"DETAILS_OWNED").format({"count": _simulation.inventory.count(_item.id)})
	_info.text = _item.description_key
	_coin.visible = _item.is_sellable
	_price.text = tr(&"DETAILS_NOT_FOR_SALE")
	if _item.is_sellable:
		_price.text = tr(&"DETAILS_SELLS_FOR").format({
			"value": NumberFormatter.format(BigNumber.from_float(_item.sell_value))})
	_refresh_discard()
	for option: RecipeOption in _options:
		option.refresh()
		option.set_pressed_no_signal(option.recipe == _recipe)
	_crafting.visible = _recipe != null
	_refresh_count()
	reset_size()
	# Again once the price knows its width, because it may need a second line.
	reset_size.call_deferred()


func _show_recipes() -> void:
	for option: RecipeOption in _options:
		_recipes.remove_child(option)
		option.queue_free()
	_options.clear()
	_recipe = null
	_count = 1
	for recipe: RecipeDef in _simulation.config.recipes_using(_item.id):
		var option: RecipeOption = option_scene.instantiate() as RecipeOption
		_recipes.add_child(option)
		option.setup(_simulation, recipe)
		option.pressed.connect(_on_option_pressed.bind(recipe))
		_options.append(option)
		# The first one that can be made now, or else the first one.
		if recipe.is_known and (_recipe == null or (_simulation.hand.max_count(_recipe) == 0
				and _simulation.hand.max_count(recipe) > 0)):
			_recipe = recipe
	_no_recipes.visible = _options.is_empty()


func _refresh_count() -> void:
	if _recipe == null:
		return
	var most: int = maxi(1, _simulation.hand.max_count(_recipe))
	_count = clampi(_count, 1, most)
	_amount.text = str(_count)
	_minus.disabled = _count <= 1
	_plus.disabled = _count >= most
	_max.disabled = _count >= most
	_craft.text = tr(&"HAND_CRAFT").format(
			{"time": HandText.duration(_recipe.hand_craft_time * _count)})
	var reason: String = HandText.reason(_simulation, _recipe, _count)
	_craft.disabled = not reason.is_empty()
	_craft.tooltip_text = reason


func _change_count(step: int) -> void:
	_count += step
	_refresh_count()


## The first step happens on the press, the next ones while it is held.
func _start_step(step: int) -> void:
	_held_step = step
	_repeat_in = _FIRST_REPEAT
	_change_count(step)


func _stop_step() -> void:
	_held_step = 0


func _on_max_pressed() -> void:
	_change_count(_simulation.config.hand_queue_limit)


func _on_option_pressed(recipe: RecipeDef) -> void:
	if recipe != _recipe:
		_recipe = recipe
		_count = 1
	_refresh()


func _on_craft_pressed() -> void:
	_simulation.hand.add(_recipe.id, _count)


func _refresh_discard() -> void:
	var stack: InventorySlot = _simulation.inventory.slot(_slot_index)
	var amount: int = 0 if stack == null else stack.count(_item.id)
	_discard.visible = amount > 0
	_discard.theme_type_variation = &"DangerButton" if _is_confirming else &"QuietButton"
	_discard.text = tr(&"DISCARD_CONFIRM" if _is_confirming else &"DISCARD").format(
			{"count": amount})


## Nothing is lost with one click.
func _on_discard_pressed() -> void:
	if not _is_confirming:
		_is_confirming = true
		_confirm_timer.start()
		_refresh_discard()
		return
	_stop_confirming()
	# The slot may hold something else since the last refresh.
	if _simulation.inventory.slot(_slot_index).item_id == _item.id:
		_simulation.discard(_slot_index)


func _stop_confirming() -> void:
	_confirm_timer.stop()
	if _is_confirming:
		_is_confirming = false
		_refresh_discard()
