class_name ExchangeTubeView
extends MachineView
## Sells to the captors. Until milestone 4 adds its panel, a click sells
## everything they buy.

var _simulation: Simulation


func bind(simulation: Simulation, machine: SimMachine) -> void:
	super(simulation, machine)
	_simulation = simulation
	_simulation.inventory.changed.connect(_refresh_hint)
	interactable.interacted.connect(_on_used)
	_refresh_hint()


func _on_used() -> void:
	squash(0.2)
	_simulation.sell_all()


func _refresh_hint() -> void:
	for item_id: StringName in _simulation.inventory.item_ids():
		if _simulation.config.find_item(item_id).is_sellable():
			interactable.hint_key = &""
			return
	interactable.hint_key = &"TUBE_NOTHING_TO_SELL"
