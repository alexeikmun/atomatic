class_name ExchangeTubeView
extends MachineView
## Stand-in until milestone 4. It only bounces when used.


func bind(simulation: Simulation, machine: SimMachine) -> void:
	super(simulation, machine)
	interactable.interacted.connect(squash.bind(0.2))
