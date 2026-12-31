class_name TubeMode
extends Node
## Lets the player click the machine where a new tube should end. Machines that
## do not take the item are faded and cannot be clicked.

## Started or stopped.
signal changed
## The player clicked something that does not take the item.
signal refused

@export var pointer: WorldPointer
@export var ship: ShipRoom

## What the tube will carry, or null while this is not active.
var item: ItemDef = null

var _simulation: Simulation
var _source: SimMachine = null
var _targets: Array[SimMachine] = []
var _cancel_click: ClickOrDrag = ClickOrDrag.new(&"build_cancel")


func _ready() -> void:
	pointer.choice_clicked.connect(_on_choice_clicked)


func bind(simulation: Simulation) -> void:
	_simulation = simulation


func is_active() -> bool:
	return item != null


func start(source: SimMachine, new_item: ItemDef) -> void:
	cancel()
	_targets = _simulation.link_targets(source, new_item.id)
	if _targets.is_empty():
		return
	_source = source
	item = new_item
	_set_others_faded(true)
	var choices: Array[Interactable] = []
	for machine: SimMachine in _targets:
		choices.append(ship.view_of(machine).interactable)
	pointer.choices = choices
	changed.emit()


func cancel() -> void:
	if not is_active():
		return
	_set_others_faded(false)
	pointer.choices = []
	item = null
	_source = null
	_targets = []
	_cancel_click.reset()
	changed.emit()


func _input(event: InputEvent) -> void:
	if _cancel_click.is_click(event):
		cancel()


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		return
	if event.is_action_pressed(&"build_cancel"):
		# The camera also needs this one.
		_cancel_click.press()
	elif event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel()


func _on_choice_clicked(target: Interactable) -> void:
	for machine: SimMachine in _targets:
		if ship.view_of(machine).interactable == target:
			_connect_to(machine)
			return
	refused.emit()


func _connect_to(target: SimMachine) -> void:
	var source: SimMachine = _source
	var item_id: StringName = item.id
	cancel()
	# Before the squash, which moves the ends for a moment.
	if _simulation.add_link(source, item_id, target) != null:
		ship.view_of(source).squash()
		ship.view_of(target).squash()


func _set_others_faded(is_faded: bool) -> void:
	for machine: SimMachine in _simulation.machines():
		if machine != _source and not _targets.has(machine):
			ship.view_of(machine).set_faded(is_faded)
