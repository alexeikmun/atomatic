class_name BuildCard
extends GameButton
## One machine for sale: its icon, name, price and how many are owned.

const _DISABLED_ALPHA: float = 0.45

var offer: ShopOfferDef

var _shop: Shop

@onready var _content: Control = %Content
@onready var _key: Label = %Key
@onready var _owned: Label = %Owned
@onready var _icon: TextureRect = %Icon
@onready var _name: Label = %Name
@onready var _price: Label = %Price
@onready var _missing: Label = %Missing
@onready var _faded: Array[CanvasItem] = [_owned, _icon, _name, %Cost, %KeyCap]


func _ready() -> void:
	super()
	_content.minimum_size_changed.connect(_fit_content)
	_fit_content()


## A key of 0 means that no number selects it.
func show_offer(new_offer: ShopOfferDef, shop: Shop, key: int) -> void:
	offer = new_offer
	_shop = shop
	_key.text = str(key)
	(%KeyCap as Control).visible = key > 0
	_icon.texture = offer.machine.icon
	_name.text = offer.machine.name_key
	refresh()


func refresh() -> void:
	_price.text = NumberFormatter.format(_shop.next_cost(offer))
	_owned.text = tr(&"BUILD_OWNED").format({"count": _shop.owned_count(offer.machine.id)})
	disabled = not _shop.can_afford(offer)
	for part: CanvasItem in _faded:
		part.modulate.a = _DISABLED_ALPHA if disabled else 1.0
	# Its line stays when it is empty, so nothing moves under the mouse.
	_missing.text = tr(&"BUILD_MISSING_COINS").format({
		"amount": NumberFormatter.format(_shop.missing_coins(offer)),
	}) if disabled else " "


## A button only makes room for its own text and icon, not for its children.
func _fit_content() -> void:
	custom_minimum_size = _content.get_combined_minimum_size() \
			+ get_theme_stylebox(&"normal").get_minimum_size()
