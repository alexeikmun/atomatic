class_name SplitterPanel
extends MachinePanel
## The panel of a Splitter: its three outputs, and a button to take it away.

@export var row_scene: PackedScene

var _simulation: Simulation
var _splitter: SplitterSim
var _rows: Array[SplitterRow] = []

@onready var _list: Container = %Rows
@onready var _remove: Button = %RemoveButton
@onready var _refusal: Label = %Refusal


func _ready() -> void:
	super()
	_remove.pressed.connect(_on_remove_pressed)


func open(simulation: Simulation, splitter: SplitterSim, view: MachineView) -> void:
	_forget()
	_simulation = simulation
	_splitter = splitter
	_splitter.filters_changed.connect(_refresh_filters)
	for port: PortDef in splitter.output_ports():
		var row: SplitterRow = row_scene.instantiate() as SplitterRow
		_list.add_child(row)
		_rows.append(row)
		row.show_output(simulation, splitter, port, view)
	_refusal.hide()
	reset_size()
	show()
	UiMotion.pop_in(self)


func close() -> void:
	_forget()
	super()


func _forget() -> void:
	if _splitter == null:
		return
	_splitter.filters_changed.disconnect(_refresh_filters)
	_splitter = null
	for row: SplitterRow in _rows:
		row.stop_lighting()
		_list.remove_child(row)
		row.queue_free()
	_rows.clear()


func _refresh_filters() -> void:
	for row: SplitterRow in _rows:
		row.refresh_filter()


## If its items fit nowhere, it stays and says why.
func _on_remove_pressed() -> void:
	if _simulation.remove(_splitter):
		close()
		return
	_refusal.show()
	UiMotion.shake(self)
