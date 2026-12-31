class_name CraftIndicator
extends GameButton
## Small progress of crafting by hand, for when the inventory is closed.

## Hidden by whoever shows the same thing bigger.
var is_covered: bool = false:
	set(value):
		is_covered = value
		_refresh()

var _hand: HandCrafter

@onready var _icon: ItemIcon = %Icon
@onready var _ring: ProgressRing = %Ring
@onready var _count: Label = %Count
@onready var _alert: Control = %Alert


func _process(_delta: float) -> void:
	if visible and _hand != null:
		_ring.progress = _hand.progress()


func bind(simulation: Simulation) -> void:
	_hand = simulation.hand
	_hand.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = _hand != null and _hand.active != null and not is_covered
	if not visible:
		return
	var item: ItemDef = _hand.active.output.item
	_icon.show_item(item)
	_alert.visible = _hand.is_blocked()
	# With the current one, so it counts down to the last.
	_count.text = str(_hand.waiting_count() + 1)
	tooltip_text = tr(&"HAND_FULL") if _hand.is_blocked() \
			else tr(&"HAND_CRAFTING").format({"item": tr(item.name_key)})
