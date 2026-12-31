class_name BuildMenu
extends Control
## The machines of one category as a row of cards, above its button. It is as
## wide as its cards, and scrolls sideways when they do not fit on the screen.

signal offer_chosen(offer: ShopOfferDef)
signal tube_chosen

const _POP_SECONDS: float = 0.12
const _HOTKEY_COUNT: int = 9

@export var card_scene: PackedScene
## Space to the edges of the screen.
@export var margin: float = 12.0
## Between the pointer and the bar below.
@export var gap: float = 3.0

var _simulation: Simulation
var _category: BuildCategoryDef
## Whether the open menu has the card for tubes.
var _has_tube: bool = false
var _button: Control
## The bar the button is on.
var _bar: Control
var _cards: Array[BuildCard] = []
var _hovered: BuildCard = null

@onready var _popup: Control = %Popup
@onready var _box: PanelContainer = %Box
@onready var _pointer: MenuPointer = %Pointer
@onready var _icon: TextureRect = %Icon
@onready var _title: Label = %Title
@onready var _scroll: ScrollContainer = %Scroll
@onready var _list: Control = %List
@onready var _row: HBoxContainer = %Row
@onready var _details: BuildDetails = %Details
@onready var _thumbnails: MachineThumbnails = %Thumbnails


func _ready() -> void:
	hide()
	_details.hide()
	_list.minimum_size_changed.connect(_fit)
	_details.minimum_size_changed.connect(_place_details)
	resized.connect(_fit)
	_scroll.get_h_scroll_bar().value_changed.connect(_place_details.unbind(1))
	_thumbnails.rendered.connect(_on_picture_rendered)


## Takes the picture of every machine it can show from its scene.
func bind(simulation: Simulation, machine_scenes: Dictionary[StringName, PackedScene]) -> void:
	_simulation = simulation
	var machines: Array[MachineDef] = simulation.config.locked_machines.duplicate()
	for offer: ShopOfferDef in simulation.config.layout.offers:
		machines.append(offer.machine)
	_thumbnails.render_all(machines, machine_scenes)


func open(category: BuildCategoryDef, button: Control, bar: Control) -> void:
	_clear()
	_category = category
	_button = button
	_bar = bar
	_icon.texture = category.icon
	_title.text = category.name_key
	_has_tube = _offers_tube()
	if _has_tube:
		_add_tube_card()
	for offer: ShopOfferDef in _simulation.visible_offers(category.id):
		var card: BuildCard = _add_card()
		if not _simulation.is_unlocked(offer.machine):
			var needed: ResearchNodeDef = _simulation.research.tree.find_node(
					offer.machine.needed_research)
			card.show_locked(offer.machine, _key_of_last_card())
			card.tooltip_text = tr(&"BUILD_NEEDS_RESEARCH").format({"name": tr(needed.name_key)})
			card.show_picture(_thumbnails.picture_of(offer.machine.id))
			continue
		card.show_offer(offer, _simulation.shop, _key_of_last_card())
		card.show_picture(_thumbnails.picture_of(offer.machine.id))
		card.pressed.connect(offer_chosen.emit.bind(offer))
		card.mouse_entered.connect(_show_details.bind(card))
		card.mouse_exited.connect(_hide_details.bind(card))
	for machine: MachineDef in _simulation.config.locked_in(category.id):
		var card: BuildCard = _add_card()
		card.show_locked(machine, _key_of_last_card())
		card.show_picture(_thumbnails.picture_of(machine.id))
	show()
	_scroll.scroll_horizontal = 0
	_fit()
	UiMotion.pop_in(_popup, _POP_SECONDS)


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
		_cards[index].pressed.emit()


func refresh() -> void:
	# Its research may finish while the menu is open.
	var offers: Array[ShopOfferDef] = _simulation.visible_offers(_category.id)
	var unlocked: int = offers.filter(func(offer: ShopOfferDef) -> bool:
		return _simulation.is_unlocked(offer.machine)).size()
	if _has_tube != _offers_tube() or unlocked != _cards.filter(
			func(card: BuildCard) -> bool: return card.offer != null).size():
		open(_category, _button, _bar)
		return
	for card: BuildCard in _cards:
		card.refresh()
	if _hovered != null and _hovered.offer != null:
		_details.show_missing(_simulation.shop.missing_coins(_hovered.offer))


func _offers_tube() -> bool:
	return _simulation.tubes_unlocked and _simulation.config.tube.category_id == _category.id


func _add_tube_card() -> void:
	var card: BuildCard = _add_card()
	card.show_tube(_simulation.config.tube, _key_of_last_card())
	card.pressed.connect(tube_chosen.emit)
	card.mouse_entered.connect(_show_details.bind(card))
	card.mouse_exited.connect(_hide_details.bind(card))


func _add_card() -> BuildCard:
	var card: BuildCard = card_scene.instantiate() as BuildCard
	_row.add_child(card)
	_cards.append(card)
	return card


func _key_of_last_card() -> int:
	return _cards.size() if _cards.size() <= _HOTKEY_COUNT else 0


func _clear() -> void:
	_hovered = null
	_details.hide()
	for card: BuildCard in _cards:
		_row.remove_child(card)
		card.queue_free()
	_cards.clear()


func _on_picture_rendered(machine_id: StringName) -> void:
	for card: BuildCard in _cards:
		if card.machine != null and card.machine.id == machine_id:
			card.show_picture(_thumbnails.picture_of(machine_id))


## Sizes the box to its cards, and puts it above its button with the pointer
## aimed at the button's middle.
func _fit() -> void:
	if not visible:
		return
	var target: Rect2 = _button.get_global_rect()
	var bar_top: float = _bar.global_position.y
	# Everything around the list: borders and margins.
	var frame: float = _box.get_combined_minimum_size().x - _scroll.get_combined_minimum_size().x
	var cards: Vector2 = _list.get_combined_minimum_size()
	var width: float = minf(cards.x, size.x - margin * 2.0 - frame)
	var bar_height: float = _scroll.get_h_scroll_bar().get_combined_minimum_size().y \
			if width < cards.x else 0.0
	_scroll.custom_minimum_size = Vector2(width, cards.y + bar_height)
	_popup.size = _box.get_combined_minimum_size()
	_box.size = _popup.size
	_popup.position = Vector2(
			clampf(target.get_center().x - _popup.size.x * 0.5, margin,
					size.x - margin - _popup.size.x),
			bar_top - gap - _pointer.size.y - _popup.size.y)
	# One pixel up, to cover the border.
	_pointer.position = Vector2(
			target.get_center().x - _popup.position.x - _pointer.size.x * 0.5,
			_popup.size.y - 1.0)
	_place_details()


func _show_details(card: BuildCard) -> void:
	_hovered = card
	if card.offer == null:
		_details.show_tube(_simulation.config.tube)
	else:
		_details.show_machine(card.machine)
		_details.show_missing(_simulation.shop.missing_coins(card.offer))
	_details.show()
	_place_details()


func _hide_details(card: BuildCard) -> void:
	if _hovered == card:
		_hovered = null
		_details.hide()


## Above the menu and its hovered card, so it never covers a card.
func _place_details() -> void:
	if _hovered == null:
		return
	_details.reset_size()
	var middle: float = _hovered.get_global_rect().get_center().x
	_details.position = Vector2(
			clampf(middle - _details.size.x * 0.5, margin, size.x - margin - _details.size.x),
			maxf(margin, _popup.position.y - margin * 0.5 - _details.size.y))
