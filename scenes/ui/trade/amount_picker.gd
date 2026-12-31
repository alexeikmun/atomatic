class_name AmountPicker
extends PanelContainer
## Three small buttons above a slot: one, half or all of it.

signal chosen(choice: MoveAmount.Choice)

## Above the slot, so its badge stays visible.
const _GAP: float = 6.0
const _SCREEN_MARGIN: float = 6.0


func _ready() -> void:
	hide()
	(%One as Button).pressed.connect(chosen.emit.bind(MoveAmount.Choice.ONE))
	(%Half as Button).pressed.connect(chosen.emit.bind(MoveAmount.Choice.HALF))
	(%All as Button).pressed.connect(chosen.emit.bind(MoveAmount.Choice.ALL))


func show_over(slot: Rect2) -> void:
	reset_size()
	var place: Vector2 = Vector2(slot.get_center().x - size.x * 0.5,
			slot.position.y - size.y - _GAP)
	place.x = clampf(place.x, _SCREEN_MARGIN, get_viewport_rect().size.x - size.x - _SCREEN_MARGIN)
	global_position = place
	if not visible:
		show()
		UiMotion.pop_in(self)
