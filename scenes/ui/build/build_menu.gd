class_name BuildMenu
extends Control
## Every machine of one category as a grid of cards, above its button. It
## scrolls when there are many, and always stays on the screen.

signal offer_chosen(offer: ShopOfferDef)

const _POP_SECONDS: float = 0.12
const _HOTKEY_COUNT: int = 9

@export var card_scene: PackedScene
@export var max_columns: int = 4
## Tallest list of cards before it scrolls. The rest of the room stays visible.
@export var max_list_height: float = 380.0
## Space to the edges of the screen, and to the button below.
@export var margin: float = 12.0

var _simulation: Simulation
var _button: Control
var _cards: Array[BuildCard] = []
var _hovered: BuildCard = null

@onready var _box: PanelContainer = %Box
@onready var _scroll: ScrollContainer = %Scroll
@onready var _grid: GridContainer = %Grid
@onready var _details: BuildDetails = %Details


func _ready() -> void:
	hide()
	_details.hide()
	_grid.minimum_size_changed.connect(_fit)
	_details.minimum_size_changed.connect(_place_details)
	resized.connect(_fit)
	_scroll.get_v_scroll_bar().value_changed.connect(_place_details.unbind(1))


func bind(simulation: Simulation) -> void:
	_simulation = simulation


func open(category: BuildCategoryDef, button: Control) -> void:
	_clear()
	_button = button
	var offers: Array[ShopOfferDef] = _simulation.config.offers_in(category.id)
	_grid.columns = clampi(offers.size(), 1, max_columns)
	for offer: ShopOfferDef in offers:
		var card: BuildCard = card_scene.instantiate() as BuildCard
		_grid.add_child(card)
		_cards.append(card)
		var number: int = _cards.size()
		card.show_offer(offer, _simulation.shop, number if number <= _HOTKEY_COUNT else 0)
		card.pressed.connect(offer_chosen.emit.bind(offer))
		card.mouse_entered.connect(_show_details.bind(card))
		card.mouse_exited.connect(_hide_details.bind(card))
	show()
	_scroll.scroll_vertical = 0
	_fit()
	UiMotion.pop_in(_box, _POP_SECONDS)


## Keeps the cards until the next time. Without them, the click that chose one
## would go on to the room and place the machine at once.
func close() -> void:
	hide()
	_hovered = null
	_details.hide()


func has_point(point: Vector2) -> bool:
	return visible and _box.get_global_rect().has_point(point)


## Chooses a card by its number, starting from 0.
func choose(index: int) -> void:
	if index >= _cards.size():
		return
	if _cards[index].disabled:
		UiMotion.bump(_cards[index])
	else:
		offer_chosen.emit(_cards[index].offer)


func refresh() -> void:
	for card: BuildCard in _cards:
		card.refresh()


func _clear() -> void:
	_hovered = null
	_details.hide()
	for card: BuildCard in _cards:
		_grid.remove_child(card)
		card.queue_free()
	_cards.clear()


## Sizes the list to its cards and puts the menu above the middle of its button.
func _fit() -> void:
	if not visible:
		return
	var button_area: Rect2 = _button.get_global_rect()
	var bottom: float = button_area.position.y - margin * 2.0
	var frame: Vector2 = _box.get_theme_stylebox(&"panel").get_minimum_size()
	var cards: Vector2 = _grid.get_combined_minimum_size()
	var height: float = minf(cards.y, minf(max_list_height, bottom - margin - frame.y))
	var bar_width: float = _scroll.get_v_scroll_bar().get_combined_minimum_size().x \
			+ _scroll.get_theme_constant(&"scrollbar_h_separation") if height < cards.y else 0.0
	_scroll.custom_minimum_size = Vector2(cards.x + bar_width, height)
	_box.size = _scroll.custom_minimum_size + frame
	_box.position = Vector2(
			clampf(button_area.get_center().x - _box.size.x * 0.5, margin, size.x - margin - _box.size.x),
			bottom - _box.size.y)
	_place_details()


func _show_details(card: BuildCard) -> void:
	_hovered = card
	_details.show_machine(card.offer.machine)
	_details.show()
	_place_details()


func _hide_details(card: BuildCard) -> void:
	if _hovered == card:
		_hovered = null
		_details.hide()


## Beside the menu, so it never covers a card, level with the hovered one.
func _place_details() -> void:
	if _hovered == null:
		return
	_details.reset_size()
	var x: float = _box.position.x + _box.size.x + margin
	if x + _details.size.x > size.x - margin:
		x = _box.position.x - margin - _details.size.x
	var lowest: float = _box.position.y + _box.size.y - _details.size.y
	_details.position = Vector2(clampf(x, margin, size.x - margin - _details.size.x),
			maxf(margin, minf(_hovered.global_position.y, lowest)))
