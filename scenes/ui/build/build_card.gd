class_name BuildCard
extends GameButton
## One machine in the build menu: its picture, name, recipe and price. A locked
## one only shows its outline.

const _DIMMED: float = 0.45
const _OUTLINE_COLOR: Color = Color(0.09, 0.08, 0.17)
const _PRICE_COLOR: Color = Color(1.0, 0.965, 0.902)
const _EXPENSIVE_COLOR: Color = Color(1.0, 0.6, 0.36)
const _RAISED: Vector2 = Vector2(0.0, -3.0)
const _RAISE_SECONDS: float = 0.08

## The machine that is hinted at, or the one for sale. Null for the tube.
var machine: MachineDef
## Null if it is locked, or free.
var offer: ShopOfferDef = null

var _shop: Shop

@onready var _picture: TextureRect = %Picture
@onready var _name: Label = %Name
@onready var _owned: Label = %Owned
@onready var _owned_badge: Control = %OwnedBadge
@onready var _recipe: RecipeRow = %Recipe
@onready var _price: Label = %Price
@onready var _dimmed_parts: Array[CanvasItem] = [_picture, _name, _owned_badge, %RecipeBox,
		%Coin, %KeyCap]


func _ready() -> void:
	super()
	mouse_entered.connect(_update_raised)
	mouse_exited.connect(_update_raised)


## A key of 0 means that no number selects it.
func show_offer(new_offer: ShopOfferDef, shop: Shop, key: int) -> void:
	offer = new_offer
	machine = offer.machine
	_shop = shop
	_show_key(key)
	_name.text = machine.name_key
	_recipe.show_machine(machine)
	refresh()


## Only what research can unlock has a name.
func show_locked(new_machine: MachineDef, key: int) -> void:
	machine = new_machine
	_show_key(key)
	_name.text = &"BUILD_LOCKED_NAME" if machine.needed_research.is_empty() else machine.name_key
	_name.modulate.a = _DIMMED
	_picture.self_modulate = _OUTLINE_COLOR
	(%RecipeBox as CanvasItem).modulate.a = 0.0
	_owned_badge.hide()
	(%Cost as Control).hide()
	(%Padlock as Control).show()
	(%SmallPadlock as Control).show()
	disabled = true


## It costs nothing and there is no limit, so it only says what it can carry.
func show_tube(tube: TubeDef, key: int) -> void:
	_show_key(key)
	_name.text = tube.name_key
	_picture.texture = tube.icon
	_recipe.show_text(tr(&"RATE_PER_SECOND").format({"value": String.num(tube.items_per_second, 1)}))
	_owned_badge.hide()
	(%Coin as Control).hide()
	_price.text = tr(&"BUILD_FREE")


## Null while it is still being made.
func show_picture(picture: Texture2D) -> void:
	_picture.texture = picture


func refresh() -> void:
	if offer == null:
		return
	var owned: int = _shop.owned_count(machine.id)
	_owned.text = tr(&"BUILD_OWNED").format({"count": owned})
	_owned_badge.visible = owned > 0
	var cost: BigNumber = _shop.next_cost(offer)
	(%Coin as Control).visible = not cost.is_zero()
	_price.text = tr(&"BUILD_FREE") if cost.is_zero() else NumberFormatter.format(cost)
	disabled = not _shop.can_afford(offer)
	_price.add_theme_color_override(&"font_color", _EXPENSIVE_COLOR if disabled else _PRICE_COLOR)
	for part: CanvasItem in _dimmed_parts:
		part.modulate.a = _DIMMED if disabled else 1.0
	_update_raised()


func _show_key(key: int) -> void:
	(%Key as Label).text = str(key)
	(%KeyCap as Control).visible = key > 0


## Only how it is drawn moves, so the mouse cannot fall off its edge.
func _update_raised() -> void:
	var target: Vector2 = _RAISED if is_hovered() and not disabled else Vector2.ZERO
	if offset_transform_position != target:
		offset_transform_enabled = true
		create_tween().tween_property(self, ^"offset_transform_position", target, _RAISE_SECONDS) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
