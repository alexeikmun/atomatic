class_name TraderPanel
extends GamePanel
## What the trader takes with him, what he pays for it and what he offers. Only
## open while he is docked.

var _simulation: Simulation
var _bay: LoadingBaySim
var _trader: TraderSim
## Why the last deposit did not work, or empty.
var _refusal: String = ""

@onready var _load: StorageSection = %Load
@onready var _status: StatusPill = %Status
@onready var _visit_time: Label = %VisitTime
@onready var _value: Label = %Value
@onready var _offers: Label = %Offers


func _ready() -> void:
	super()
	_load.items_taken.connect(items_taken.emit)
	visibility_changed.connect(_update_waiting)
	_load.all_deposited.connect(_on_all_deposited)


func _process(_delta: float) -> void:
	if visible:
		_refresh_visit()


func open(simulation: Simulation) -> void:
	if _bay == null:
		_simulation = simulation
		_trader = simulation.trader
		_bay = _trader.bay
		_bay.storage.changed.connect(_on_load_changed)
		_trader.left.connect(func(_sale: TraderSale) -> void: close())
		_simulation.deposit_did_not_fit.connect(_on_did_not_fit)
	_refusal = ""
	_load.show_machine(simulation, _bay)
	_refresh()
	show()
	UiMotion.pop_in(self)


## Also takes what he does not buy, only to say so.
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var drag: StackDrag = data as StackDrag
	return drag != null and drag.machine == null


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var drag: StackDrag = data as StackDrag
	if _simulation.config.find_item(drag.item_id).is_sellable:
		_simulation.deposit(_bay, drag.item_id, drag.slot_index)
	else:
		_refuse(tr(&"BAY_NO_CRUMBS"))


func _on_all_deposited(count: int) -> void:
	if count > 0:
		return
	for item: ItemDef in _bay.input_items():
		if _simulation.inventory.count(item.id) > 0:
			return
	_refuse(tr(&"BAY_NO_CRUMBS"))


func _on_did_not_fit(machine: SimMachine, count: int) -> void:
	if machine == _bay:
		_refuse(tr(&"BAY_DID_NOT_FIT").format({"count": count}))


func _refuse(reason: String) -> void:
	_refusal = reason
	_refresh_status()
	if visible:
		UiMotion.bump(_status)


func _on_load_changed() -> void:
	_refusal = ""
	_refresh()


func _refresh() -> void:
	_value.text = NumberFormatter.format(_trader.load_value())
	_offers.text = "%s\n%s" % [
			tr(&"OFFER_THIS_VISIT").format({"offer": _offer_text(_trader.current_offer)}),
			tr(&"OFFER_NEXT_VISIT").format({"offer": _offer_text(_trader.next_offer)})]
	_refresh_status()
	_refresh_visit()


func _refresh_status() -> void:
	var free: int = _bay.storage.capacity() - _bay.storage.total()
	if not _refusal.is_empty():
		_status.show_status(_refusal, true)
	elif free == 0:
		_status.show_status(tr(&"BAY_FULL"), true)
	else:
		_status.show_status(tr(&"BAY_FREE").format({"count": free}), false)


## He waits as long as the panel is open.
func _update_waiting() -> void:
	if _trader != null:
		_trader.is_waiting = visible


func _refresh_visit() -> void:
	_visit_time.text = TradeText.countdown(_trader.seconds_left())


func _offer_text(offer: ItemDef) -> String:
	return TradeText.offer(offer, _trader.definition)
