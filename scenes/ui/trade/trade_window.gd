class_name TradeWindow
extends Node
## Trading with the trader: his panel and the inventory, side by side. They open
## and close together. This turns clicks into moves and shows what happened; the
## simulation decides what is possible.

@export var trader_panel: TraderPanel
@export var inventory_panel: InventoryPanel
@export var picker: AmountPicker
@export var flights: ItemFlights
@export var pop: QuarkPop

var _simulation: Simulation
var _trader: TraderSim
## The stack that the three buttons are for, or null.
var _picked: StackDrag = null
## Set when something moved, because the slots are only up to date later.
var _refresh_queued: bool = false


func _ready() -> void:
	trader_panel.closed.connect(close)
	trader_panel.stack_picked.connect(_pick)
	trader_panel.move_requested.connect(_move)
	trader_panel.take_all_pressed.connect(_take_all_back)
	trader_panel.sell_pressed.connect(_sell)
	trader_panel.content_changed.connect(_match_heights)
	inventory_panel.closed.connect(close)
	inventory_panel.stack_picked.connect(_pick)
	inventory_panel.move_requested.connect(_move)
	inventory_panel.left_behind.connect(_on_left_in_bay)
	inventory_panel.load_all_pressed.connect(_load_all)
	picker.chosen.connect(func(choice: MoveAmount.Choice) -> void: _move(_picked, choice))


func bind(simulation: Simulation) -> void:
	_simulation = simulation
	_trader = simulation.trader
	trader_panel.bind(simulation)
	_trader.left.connect(_on_left)
	_trader.arrived.connect(_on_arrived)
	_trader.bay.storage.changed.connect(_queue_refresh)
	_simulation.inventory.changed.connect(_queue_refresh)
	_simulation.deposit_did_not_fit.connect(_on_deposit_did_not_fit)


func is_open() -> bool:
	return trader_panel.visible


func open() -> void:
	for panel: GamePanel in [trader_panel, inventory_panel]:
		if not panel.visible:
			panel.show()
			UiMotion.pop_in(panel)
	inventory_panel.mode = InventoryPanel.Mode.TRADING
	trader_panel.refresh(true)
	_match_heights()
	# He does not leave while the player is trading.
	_trader.is_waiting = true


func close() -> void:
	if _trader == null or not _trader.is_waiting:
		return
	_trader.is_waiting = false
	_cancel_drag()
	_pick(null)
	inventory_panel.custom_minimum_size.y = 0.0
	trader_panel.close()
	inventory_panel.close()


## Both are as high as the one that needs more.
func _match_heights() -> void:
	if not is_open():
		return
	var height: float = maxf(trader_panel.content_height(), inventory_panel.content_height())
	trader_panel.custom_minimum_size.y = height
	inventory_panel.custom_minimum_size.y = height


## Clicking the same stack again, or an empty slot, puts the buttons away.
func _pick(stack: StackDrag) -> void:
	if stack != null and _picked != null and _is_same(stack, _picked):
		stack = null
	_picked = stack
	_show_picked()


func _is_same(a: StackDrag, b: StackDrag) -> bool:
	return a.item_id == b.item_id and a.machine == b.machine and a.slot_index == b.slot_index


func _show_picked() -> void:
	if _picked != null and _count(_picked) == 0:
		_picked = null
	inventory_panel.picked_slot = -1 if _picked == null else _picked.slot_index
	trader_panel.show_picked(&"" if _picked == null or _picked.machine == null else _picked.item_id)
	if _picked == null or not _is_movable(_picked):
		picker.hide()
		return
	picker.show_over(_rect_of(_picked))


func _is_movable(stack: StackDrag) -> bool:
	return _trader.is_docked() and _simulation.config.find_item(stack.item_id).is_sellable


## How many are in the stack right now.
func _count(stack: StackDrag) -> int:
	if stack.machine != null:
		return stack.machine.input_storage().count(stack.item_id)
	return _simulation.inventory.slot(stack.slot_index).count(stack.item_id)


func _rect_of(stack: StackDrag) -> Rect2:
	if stack.machine != null:
		return trader_panel.slot_rect(stack.item_id)
	return inventory_panel.slot_rect(stack.slot_index)


func _move(stack: StackDrag, choice: MoveAmount.Choice) -> void:
	if not is_open() or stack == null:
		return
	trader_panel.clear_notice()
	var item: ItemDef = _simulation.config.find_item(stack.item_id)
	var amount: int = MoveAmount.of(choice, _count(stack))
	var from: Vector2 = _rect_of(stack).get_center()
	if stack.machine != null:
		_take_back(item, amount, from)
	elif not item.is_sellable:
		trader_panel.say(tr(&"BAY_NO_CRUMBS"))
	elif not _trader.is_docked():
		trader_panel.say(tr(&"TRADER_NOT_HERE"))
	else:
		_fly(item, _simulation.deposit(_trader.bay, item.id, stack.slot_index, amount),
				from, trader_panel.slot_rect(item.id).get_center())


## Returns how many did not fit in the inventory.
func _take_back(item: ItemDef, amount: int, from: Vector2) -> int:
	var taken: int = _simulation.take_back(_trader.bay, item.id, -1, amount)
	_fly(item, taken, from, inventory_panel.position_of(item.id))
	if taken < amount:
		_on_left_in_bay(amount - taken)
	return amount - taken


func _take_all_back() -> void:
	trader_panel.clear_notice()
	var stayed: int = 0
	for item: ItemDef in _trader.bay.input_items():
		stayed += _take_back(item, _trader.bay.storage.count(item.id),
				trader_panel.slot_rect(item.id).get_center())
	if stayed > 0:
		_on_left_in_bay(stayed)


## He pays at once and leaves. The window closes, so the coins and the receipt
## can be seen.
func _sell() -> void:
	_trader.send_off()
	close()


func _load_all() -> void:
	trader_panel.clear_notice()
	var before: Dictionary[ItemDef, int] = {}
	var from: Dictionary[ItemDef, Vector2] = {}
	for item: ItemDef in _trader.items_to_sell():
		before[item] = _trader.bay.storage.count(item.id)
		from[item] = inventory_panel.position_of(item.id)
	_simulation.deposit_all(_trader.bay)
	for item: ItemDef in before:
		_fly(item, _trader.bay.storage.count(item.id) - before[item], from[item],
				trader_panel.slot_rect(item.id).get_center())


func _fly(item: ItemDef, count: int, from: Vector2, to: Vector2) -> void:
	if count > 0:
		pop.pop(count)
		flights.fly(item, count, from, to)


func _on_deposit_did_not_fit(machine: SimMachine, count: int) -> void:
	if is_open() and machine == _trader.bay:
		trader_panel.say(tr(&"BAY_DID_NOT_FIT").format({"count": count}))


func _on_left_in_bay(count: int) -> void:
	if is_open():
		trader_panel.say(tr(&"INVENTORY_DID_NOT_FIT").format({"count": count}))


func _on_arrived() -> void:
	if is_open():
		trader_panel.refresh()
		_queue_refresh()


## What is being dragged may have left with him. Dropping it would move nothing,
## but the player should see that at once.
func _on_left(_sale: TraderSale) -> void:
	if is_open():
		_cancel_drag()
		_pick(null)
		trader_panel.refresh()


func _cancel_drag() -> void:
	if get_viewport().gui_get_drag_data() is StackDrag:
		get_viewport().gui_cancel_drag()


func _queue_refresh() -> void:
	if is_open() and not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	trader_panel.refresh()
	_show_picked()
