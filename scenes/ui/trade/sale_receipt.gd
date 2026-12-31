class_name SaleReceipt
extends PanelContainer
## What the trader took on his last visit and what he paid. It goes away by
## itself.

const _SHOW_SECONDS: float = 6.0
const _FADE_SECONDS: float = 0.4

@export var row_scene: PackedScene

var _tween: Tween

@onready var _rows: Container = %Rows
@onready var _bonus: Control = %Bonus
@onready var _bonus_value: Label = %BonusValue
@onready var _total: Label = %Total


func _ready() -> void:
	hide()


## An empty visit needs no receipt.
func show_sale(sale: TraderSale, config: GameConfig) -> void:
	if sale.total() == 0:
		return
	for row: Node in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for item_id: StringName in sale.counts:
		var item: ItemDef = config.find_item(item_id)
		var row: Control = row_scene.instantiate() as Control
		_rows.add_child(row)
		(row.get_node(^"%Icon") as ItemIcon).show_item(item)
		(row.get_node(^"%Name") as Label).text = tr(&"ITEM_AMOUNT").format(
				{"count": sale.counts[item_id], "item": tr(item.name_key)})
		(row.get_node(^"%Value") as Label).text = NumberFormatter.format(
				BigNumber.from_float(item.sell_value * sale.counts[item_id]))
	_bonus.visible = not sale.bonus.is_zero()
	_bonus_value.text = "+" + NumberFormatter.format(sale.bonus)
	_total.text = NumberFormatter.format(sale.earned)
	reset_size()
	if _tween != null:
		_tween.kill()
	show()
	UiMotion.pop_in(self)
	_tween = create_tween()
	_tween.tween_interval(_SHOW_SECONDS)
	_tween.tween_property(self, ^"modulate:a", 0.0, _FADE_SECONDS)
	_tween.tween_callback(hide)
