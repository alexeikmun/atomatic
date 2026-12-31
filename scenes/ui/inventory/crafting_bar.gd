class_name CraftingBar
extends PanelContainer
## What the alien is making by hand, how far it is and how many units wait.

## While something else needs its place.
var is_covered: bool = false:
	set(value):
		is_covered = value
		_queue_refresh()

var _simulation: Simulation
var _hand: HandCrafter
var _refresh_queued: bool = false

@onready var _icon: ItemIcon = %Icon
@onready var _title: Label = %Title
@onready var _alert: Control = %Alert
@onready var _progress: Control = %Progress
@onready var _meter: MeterBar = %Meter
@onready var _percent: Label = %Percent
@onready var _advice: Label = %Advice
@onready var _queue: Control = %Queue
@onready var _waiting: Label = %Waiting
@onready var _cancel: Button = %CancelButton


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_meter.progress = _hand.progress()
		_percent.text = tr(&"PERCENT").format({"value": floori(_meter.progress * 100.0)})


func bind(simulation: Simulation) -> void:
	_simulation = simulation
	_hand = simulation.hand
	_hand.changed.connect(_queue_refresh)
	_simulation.inventory.changed.connect(_queue_refresh)
	_cancel.pressed.connect(_hand.cancel_waiting)
	_refresh()


func _queue_refresh() -> void:
	if not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	visible = _hand.active != null and not is_covered
	if not visible:
		return
	var item: ItemDef = _hand.active.output.item
	var is_blocked: bool = _hand.is_blocked()
	_icon.show_item(item)
	_title.text = tr(&"HAND_FULL") if is_blocked \
			else tr(&"HAND_CRAFTING").format({"item": tr(item.name_key)})
	_title.theme_type_variation = &"StrongWarning" if is_blocked else &"StrongLabel"
	_alert.visible = is_blocked
	_progress.visible = not is_blocked
	_advice.visible = is_blocked
	if is_blocked:
		_advice.text = HandText.full_advice(_simulation)
	_queue.visible = _hand.waiting_count() > 0
	_cancel.visible = _queue.visible
	_waiting.text = tr(&"HAND_WAITING").format({"count": _hand.waiting_count()})
