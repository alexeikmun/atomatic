class_name TraderPanel
extends GamePanel
## The trader's side of a trade: who he is, when he comes or goes, what is in
## his bay and what he will pay for it.

## A type in the bay was clicked. Null if there is none of it.
signal stack_picked(stack: StackDrag)
signal move_requested(stack: StackDrag, choice: MoveAmount.Choice)
signal take_all_pressed
## He should pay now and go.
signal sell_pressed
## The content may need another height.
signal content_changed

const _NOTICE_SECONDS: float = 4.0
const _METER_SPEED: float = 10.0

@export var slot_scene: PackedScene
@export var locked_icon: Texture2D
@export var unlocked_icon: Texture2D
@export var time_icon: Texture2D

var _simulation: Simulation
var _trader: TraderSim
var _storage: ItemBuffer
var _slots: Dictionary[StringName, ItemSlot] = {}
var _notice_left: float = 0.0
var _shown_status: String = ""

@onready var _body: Control = $Body
@onready var _line: Label = %Line
@onready var _status: StatusPill = %Status
@onready var _grid: GridContainer = %Grid
@onready var _meter: MeterBar = %Meter
@onready var _load: Label = %Load
@onready var _offer_icon: ItemIcon = %OfferIcon
@onready var _offer: Label = %Offer
@onready var _offer_badge: Control = %OfferBadge
@onready var _offer_factor: Label = %OfferFactor
@onready var _value: CountingLabel = %Value
@onready var _notice: Label = %Notice
@onready var _take_all: Button = %TakeAllButton
@onready var _sell: Button = %SellButton
@onready var _note: Label = %Note


func _ready() -> void:
	super()
	_take_all.pressed.connect(take_all_pressed.emit)
	_sell.pressed.connect(sell_pressed.emit)
	_body.minimum_size_changed.connect(content_changed.emit)


func _process(delta: float) -> void:
	if not visible or _trader == null:
		return
	_refresh_status()
	_meter.progress = lerpf(_meter.progress, _fullness(), 1.0 - exp(-_METER_SPEED * delta))
	if _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			_notice.text = ""


func bind(simulation: Simulation) -> void:
	_simulation = simulation
	_trader = simulation.trader
	_storage = _trader.bay.storage
	_trader.locks_changed.connect(refresh)
	for item: ItemDef in _trader.bay.input_items():
		var slot: ItemSlot = slot_scene.instantiate() as ItemSlot
		_grid.add_child(slot)
		slot.accepts = func(data: StackDrag) -> bool: return _can_drop_data(Vector2.ZERO, data)
		slot.stack_dropped.connect(_receive)
		slot.clicked.connect(func() -> void: stack_picked.emit(slot.drag))
		slot.move_requested.connect(_on_slot_move_requested.bind(item.id))
		slot.lock_pressed.connect(_on_lock_pressed.bind(item.id))
		_slots[item.id] = slot


func content_height() -> float:
	return _body.get_combined_minimum_size().y


func slot_rect(item_id: StringName) -> Rect2:
	return _slots[item_id].get_global_rect()


## Marks the slot of this item, or none.
func show_picked(item_id: StringName) -> void:
	for id: StringName in _slots:
		_slots[id].is_selected = id == item_id


## Tells the player something for a moment.
func say(text: String) -> void:
	_notice.text = text
	_notice_left = _NOTICE_SECONDS
	UiMotion.bump(_notice)


## For when something else happened since.
func clear_notice() -> void:
	_notice.text = ""
	_notice_left = 0.0


## Numbers run to their new value, except when the panel has just opened.
func refresh(is_instant: bool = false) -> void:
	for item: ItemDef in _trader.bay.input_items():
		_refresh_slot(_slots[item.id], item)
	_load.text = tr(&"COUNT_OF_CAPACITY").format(
			{"count": _storage.total(), "capacity": _storage.capacity()})
	_value.show_number(_trader.load_value(), is_instant)
	_take_all.disabled = _storage.total() == 0
	_refresh_sell()
	_line.text = tr(&"TRADER_LINE_HERE" if _trader.is_docked() else &"TRADER_LINE_AWAY")
	_refresh_offer()
	_refresh_status()
	if is_instant:
		_meter.progress = _fullness()
		clear_notice()


func _refresh_slot(slot: ItemSlot, item: ItemDef) -> void:
	var count: int = _storage.count(item.id)
	slot.show_item(item, str(count), count == 0)
	slot.drag = StackDrag.from_machine(item.id, _trader.bay, true) if count > 0 else null
	TradeText.mark_slot(slot, item, _trader)
	var is_locked: bool = _trader.is_locked(item.id)
	slot.show_lock(is_locked, true, locked_icon if is_locked else unlocked_icon)


## The button says what he pays, and the note what is missing or what else works.
func _refresh_sell() -> void:
	var is_empty: bool = _storage.total() == 0
	_sell.disabled = is_empty
	_sell.text = tr(&"SELL") if is_empty else tr(&"SELL_FOR").format(
			{"value": NumberFormatter.format(_trader.load_value())})
	if not _trader.is_docked():
		_note.text = tr(&"SELL_NOTE_AWAY")
	else:
		_note.text = tr(&"SELL_NOTE_EMPTY" if is_empty else &"SELL_NOTE_LOADED")


## The one that counts now, or else the next one.
func _refresh_offer() -> void:
	var item: ItemDef = _trader.current_offer
	var key: StringName = &"OFFER_THIS_VISIT"
	if item == null:
		item = _trader.next_offer
		key = &"OFFER_NEXT_VISIT"
	_offer.text = tr(key).format(
			{"offer": tr(&"OFFER_NONE") if item == null else tr(item.name_key)})
	_offer_icon.visible = item != null
	_offer_badge.visible = item != null
	if item != null:
		_offer_icon.show_item(item)
		_offer_factor.text = TradeText.badge(_trader.definition)


func _refresh_status() -> void:
	var text: String = tr(&"TRADER_DOCKED" if _trader.is_docked() else &"TRADER_ARRIVES").format(
			{"time": TradeText.countdown(_trader.seconds_left())})
	if text != _shown_status:
		_shown_status = text
		_status.show_status(text, not _trader.is_docked(),
				null if _trader.is_docked() else time_icon)


func _fullness() -> float:
	return float(_storage.total()) / maxi(1, _storage.capacity())


func _on_slot_move_requested(choice: MoveAmount.Choice, item_id: StringName) -> void:
	if _slots[item_id].drag != null:
		move_requested.emit(_slots[item_id].drag, choice)


func _on_lock_pressed(item_id: StringName) -> void:
	_trader.set_locked(item_id, not _trader.is_locked(item_id))


## Also takes what he does not buy, only to say so.
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var drag: StackDrag = data as StackDrag
	return drag != null and drag.machine == null


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_receive(data as StackDrag)


## Dragging moves the whole slot.
func _receive(drag: StackDrag) -> void:
	move_requested.emit(drag, MoveAmount.Choice.ALL)
