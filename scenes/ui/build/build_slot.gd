class_name BuildSlot
extends GameButton
## One machine for sale: its icon, name, price and hotkey.

const _DISABLED_ALPHA: float = 0.45

var offer: ShopOfferDef

var _shop: Shop

@onready var _content: Control = %Content
@onready var _key: Label = %Key
@onready var _icon: TextureRect = %Icon
@onready var _name: Label = %Name
@onready var _price: Label = %Price
@onready var _missing: StatusPill = %Missing


func _ready() -> void:
	super()
	_content.minimum_size_changed.connect(_fit_content)
	_fit_content()
	mouse_entered.connect(_update_missing)
	mouse_exited.connect(_missing.hide)


func show_offer(new_offer: ShopOfferDef, shop: Shop, key: int) -> void:
	offer = new_offer
	_shop = shop
	_key.text = str(key)
	_icon.texture = offer.machine.icon
	_name.text = offer.machine.name_key
	refresh()


func refresh() -> void:
	_price.text = NumberFormatter.format(_shop.next_cost(offer))
	disabled = not _shop.can_afford(offer)
	_content.modulate.a = _DISABLED_ALPHA if disabled else 1.0
	_update_missing()


## A normal tooltip would cover the price, so this one sits above the slot.
func _update_missing() -> void:
	_missing.visible = disabled and is_hovered()
	if _missing.visible:
		_missing.show_status(tr(&"BUILD_MISSING_COINS").format({
			"amount": NumberFormatter.format(_shop.missing_coins(offer)),
		}), true)


## A button only makes room for its own text and icon, not for its children.
func _fit_content() -> void:
	custom_minimum_size = _content.get_combined_minimum_size() \
			+ get_theme_stylebox(&"normal").get_minimum_size()
