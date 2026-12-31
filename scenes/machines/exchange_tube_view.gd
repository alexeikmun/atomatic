class_name ExchangeTubeView
extends MachineView
## Sells to the trader, who passes by in his own ship. Until it has a panel, a
## click sells everything he buys.

## The trader paid, and the coins come out here.
signal paid(earned: BigNumber, from: Vector3)

var _simulation: Simulation

@onready var _coin_outlet: Marker3D = %CoinOutlet


func bind(simulation: Simulation, machine: SimMachine) -> void:
	super(simulation, machine)
	_simulation = simulation
	_simulation.inventory.changed.connect(_refresh_hint)
	_simulation.matter_sold.connect(_on_matter_sold)
	interactable.interacted.connect(_on_used)
	_refresh_hint()


func _on_used() -> void:
	squash(0.2)
	_simulation.sell_all()


func _on_matter_sold(_item_id: StringName, _count: int, earned: BigNumber) -> void:
	paid.emit(earned, _coin_outlet.global_position)


func _refresh_hint() -> void:
	for item_id: StringName in _simulation.inventory.item_ids():
		if _simulation.config.find_item(item_id).is_sellable():
			interactable.hint_key = &"TUBE_READY_TO_SELL"
			return
	interactable.hint_key = &"TUBE_NOTHING_TO_SELL"
