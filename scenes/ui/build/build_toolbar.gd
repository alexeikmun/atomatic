class_name BuildToolbar
extends Control
## One button per build category, at the bottom of the screen. Each opens a menu
## with its machines. Next to them, one button opens the research window and
## another leaves the ship. While something is being placed, a hint above the bar
## says what a click would do.

signal offer_chosen(offer: ShopOfferDef)
signal tube_chosen
signal menu_toggled(is_open: bool)
signal research_pressed
signal space_pressed

const _REASONS: Dictionary[BuildRules.Result, StringName] = {
	BuildRules.Result.OK: &"BUILD_OK",
	BuildRules.Result.UNKNOWN_MACHINE: &"BUILD_UNKNOWN",
	BuildRules.Result.LOCKED: &"BUILD_LOCKED",
	BuildRules.Result.FIXED: &"BUILD_FIXED",
	BuildRules.Result.NOT_ENOUGH_COINS: &"BUILD_NOT_ENOUGH_COINS",
	BuildRules.Result.OUTSIDE_ROOM: &"BUILD_OUTSIDE_ROOM",
	BuildRules.Result.OVERLAP: &"BUILD_OVERLAP",
	BuildRules.Result.ON_ALIEN: &"BUILD_ON_ALIEN",
	BuildRules.Result.ACCESS_BLOCKED: &"BUILD_ACCESS_BLOCKED",
	BuildRules.Result.BLOCKS_ACCESS: &"BUILD_BLOCKS_ACCESS",
	BuildRules.Result.UNREACHABLE: &"BUILD_UNREACHABLE",
}
const _HOTKEY_COUNT: int = 9

@export var button_scene: PackedScene

var _buttons: Array[CategoryButton] = []
## The category of the open menu, or null.
var _open: BuildCategoryDef = null
## The machine being bought, or null.
var _placing: ShopOfferDef = null
var _is_connecting: bool = false
var _simulation: Simulation
## Categories that appeared while something covered the bar.
var _to_greet: Array[CategoryButton] = []
## The research window hides the bar.
var _is_covered: bool = false
var _refresh_queued: bool = false

@onready var _bar: Control = %Bar
@onready var _row: HBoxContainer = %Categories
@onready var _research_button: ResearchButton = %ResearchButton
@onready var _space_button: SpaceButton = %SpaceButton
@onready var _menu: BuildMenu = %Menu
@onready var _hint: Control = %Hint
@onready var _status: StatusPill = %Status
@onready var _keys: Label = %Keys


func _ready() -> void:
	_hint.hide()
	_menu.offer_chosen.connect(_on_offer_chosen)
	_menu.tube_chosen.connect(_on_tube_chosen)
	_research_button.pressed.connect(research_pressed.emit)
	_space_button.pressed.connect(_on_space_pressed)


func bind(simulation: Simulation, machine_scenes: Dictionary[StringName, PackedScene]) -> void:
	_simulation = simulation
	_menu.bind(simulation, machine_scenes)
	_research_button.bind(simulation.research)
	for category: BuildCategoryDef in simulation.config.used_build_categories():
		var button: CategoryButton = button_scene.instantiate() as CategoryButton
		_row.add_child(button)
		_buttons.append(button)
		button.show_category(category, _buttons.size() if _buttons.size() <= _HOTKEY_COUNT else 0,
				category.id != simulation.config.tube.category_id
				and simulation.config.offers_in(category.id).is_empty())
		button.visible = simulation.is_category_unlocked(category.id)
		button.pressed.connect(_toggle.bind(button))
		_show_new(button)
	simulation.wallet.changed.connect(_queue_refresh)
	simulation.research.levels_changed.connect(_queue_refresh)
	simulation.research.levels_changed.connect(_show_unlocked)
	simulation.machine_added.connect(_queue_refresh.unbind(1))
	simulation.machine_removed.connect(_queue_refresh.unbind(1))


## A click anywhere else only closes the menu, so nothing else may get it. Other
## buttons and the wheel still control the camera.
func _input(event: InputEvent) -> void:
	if _open == null or not event.is_action_pressed(&"select"):
		return
	var point: Vector2 = (event as InputEventMouseButton).position
	if not _menu.has_point(point) and not _bar.get_global_rect().has_point(point):
		get_viewport().set_input_as_handled()
		close_menu()


## Numbers choose a card in the open menu, or open a menu.
func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo():
		return
	if _open != null and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close_menu()
		return
	if event.is_action_pressed(&"toggle_space"):
		get_viewport().set_input_as_handled()
		_on_space_pressed()
		return
	for i: int in _HOTKEY_COUNT:
		if event.is_action_pressed(StringName("build_slot_%d" % (i + 1))):
			get_viewport().set_input_as_handled()
			if _open != null:
				_menu.choose(i)
			elif i < _buttons.size() and _buttons[i].visible and not _buttons[i].disabled:
				_toggle(_buttons[i])
			return


func show_research_open(is_open: bool) -> void:
	_research_button.set_active(is_open)
	_is_covered = is_open
	_greet_new()


func celebrate_research() -> void:
	_research_button.celebrate()


## How many finished researches the player has not looked at.
func show_unseen_research(count: int) -> void:
	_research_button.show_unseen(count)


## Nothing can be built outside.
func show_outside(is_outside: bool) -> void:
	_space_button.show_outside(is_outside)
	for button: CategoryButton in _buttons:
		button.set_unavailable(&"SPACE_NO_BUILDING" if is_outside else &"")


func is_menu_open() -> bool:
	return _open != null


func close_menu() -> void:
	if _open != null:
		_open = null
		_menu.close()
		_update_buttons()
		menu_toggled.emit(false)


## Pass null for both to show that nothing is being placed.
func show_placing(offer: ShopOfferDef, moved: SimMachine) -> void:
	_placing = offer
	_update_buttons()
	_hint.visible = offer != null or moved != null
	_keys.text = tr(&"BUILD_KEYS") if offer != null else tr(&"BUILD_MOVE_KEYS")


## Tells what to click while tubes are connected.
func show_connecting(is_active: bool, has_first_end: bool) -> void:
	_is_connecting = is_active
	_update_buttons()
	_hint.visible = is_active
	_status.show_status(tr(&"TUBE_CHOOSE_END" if has_first_end else &"TUBE_CHOOSE_START"), false)
	_keys.text = tr(&"TUBE_KEYS_END" if has_first_end else &"TUBE_KEYS_START")


func show_result(result: BuildRules.Result) -> void:
	_status.show_status(tr(_REASONS[result]), result != BuildRules.Result.OK)


## The click would also put it into a tube.
func show_insertion() -> void:
	_status.show_status(tr(&"BUILD_INTO_TUBE"), false)


func show_refused() -> void:
	UiMotion.bump(_status)


func _on_space_pressed() -> void:
	_space_button.set_active(false)
	space_pressed.emit()


func _toggle(button: CategoryButton) -> void:
	if _open == button.category:
		close_menu()
		return
	_open = button.category
	if not _simulation.seen_categories.has(_open.id):
		_simulation.seen_categories.append(_open.id)
		_show_new(button)
	menu_toggled.emit(true)
	_menu.open(_open, button, _bar)
	_update_buttons()


func _on_offer_chosen(offer: ShopOfferDef) -> void:
	close_menu()
	offer_chosen.emit(offer)


func _on_tube_chosen() -> void:
	close_menu()
	tube_chosen.emit()


## Categories can appear when a research finishes.
func _show_unlocked() -> void:
	for button: CategoryButton in _buttons:
		if not button.visible and _simulation.is_category_unlocked(button.category.id):
			button.show()
			_show_new(button)
			_to_greet.append(button)
	_greet_new()


func _greet_new() -> void:
	if _is_covered or not is_visible_in_tree():
		return
	for button: CategoryButton in _to_greet:
		button.greet()
	_to_greet.clear()


## Only what research unlocked can be new.
func _show_new(button: CategoryButton) -> void:
	button.show_new(button.category.id == _simulation.config.tube.category_id
			and not _simulation.seen_categories.has(button.category.id))


## Highlights the open category, or the one of what is being placed.
func _update_buttons() -> void:
	var active_id: StringName = &""
	if _open != null:
		active_id = _open.id
	elif _placing != null:
		active_id = _placing.machine.category_id
	elif _is_connecting:
		active_id = _simulation.config.tube.category_id
	for button: CategoryButton in _buttons:
		button.show_state(button.category.id == active_id, _open != null)


## Selling many things at once still updates the cards only once.
func _queue_refresh() -> void:
	if _open != null and not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	_menu.refresh()
