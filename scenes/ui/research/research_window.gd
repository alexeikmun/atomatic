class_name ResearchWindow
extends Control
## The research tree in a large window. The ship keeps working behind it.

signal toggled(is_open: bool)

const _POP_SECONDS: float = 0.16

@export var tab_scene: PackedScene

## Where the player's coins are on the screen.
var coin_source: Callable

var _simulation: Simulation
var _research: ResearchSim
var _tabs: Array[Button] = []
var _tab: ResearchTabDef
var _refresh_queued: bool = false
## The details show it, unless the mouse is over another node.
var _selected: ResearchNodeDef = null

@onready var _window: Control = %Window
@onready var _frame: ResearchFrame = %Frame
@onready var _header: Control = %Header
@onready var _tab_row: HBoxContainer = %Tabs
@onready var _tree: ResearchTree = %Tree
@onready var _details: ResearchDetails = %Details
@onready var _coins: CoinFlights = %CoinFlights
@onready var _denied: AudioStreamPlayer = %Denied


func _ready() -> void:
	hide()
	(%Backdrop as PanelBackdrop).clicked.connect(close)
	(%CloseButton as Button).pressed.connect(close)
	_tree.node_chosen.connect(_select)
	_tree.node_hovered.connect(_preview)
	# The same way for both buttons.
	_tree.start_requested.connect(_start)
	_details.research_requested.connect(_start)
	_header.resized.connect(_fit_title_tab)
	_fit_title_tab()


func bind(simulation: Simulation) -> void:
	_simulation = simulation
	_research = simulation.research
	_tree.bind(_research)
	_details.bind(_research)
	for tab: ResearchTabDef in _research.tree.tabs:
		var button: Button = tab_scene.instantiate() as Button
		_tab_row.add_child(button)
		button.text = tab.name_key
		button.pressed.connect(_show_tab.bind(tab))
		_tabs.append(button)
	simulation.wallet.changed.connect(_queue_refresh)
	simulation.machine_added.connect(func(_machine: SimMachine) -> void: _queue_refresh())
	_research.started.connect(func(_node: ResearchNodeDef) -> void: _queue_refresh())
	_research.levels_changed.connect(_queue_refresh)
	_research.completed.connect(_on_completed)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"toggle_research"):
		get_viewport().set_input_as_handled()
		toggle()
	elif visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


## Without a node, it shows what is running, or else what was looked at last.
func open(node: ResearchNodeDef = null) -> void:
	if visible:
		return
	show()
	if node == null:
		node = _research.active
	if node == null:
		node = _selected
	_show_tab(_tab_of(node) if node != null else _research.tree.tabs[0], node)
	UiMotion.pop_in(_window, _POP_SECONDS)
	toggled.emit(true)


func close() -> void:
	if visible:
		hide()
		toggled.emit(false)


func _show_tab(tab: ResearchTabDef, node: ResearchNodeDef = null) -> void:
	_tab = tab
	for i: int in _tabs.size():
		_tabs[i].set_pressed_no_signal(_research.tree.tabs[i] == tab)
	_tree.show_tab(tab)
	_tree.refresh(false)
	_select(node if node != null else _research.tree.nodes_in(tab.id)[0])


func _tab_of(node: ResearchNodeDef) -> ResearchTabDef:
	for tab: ResearchTabDef in _research.tree.tabs:
		if tab.id == node.tab_id:
			return tab
	return null


func _select(node: ResearchNodeDef) -> void:
	_selected = node
	_tree.select(node)
	_details.show_node(node)


## Null goes back to the selected one.
func _preview(node: ResearchNodeDef) -> void:
	_details.show_node(_selected if node == null else node)


## Only the simulation decides if it can start, and it only charges once.
func _start(node: ResearchNodeDef) -> void:
	if _research.active == node:
		# The second click of a double click.
		return
	_select(node)
	var cost: BigNumber = _research.next_cost(node)
	if _research.start(node.id) != ResearchSim.Result.OK:
		_tree.refuse(node)
		_denied.play()
		return
	# At once, so the next click finds the new state.
	_refresh()
	if coin_source.is_valid():
		_coins.fly(cost, coin_source.call(), _tree.price_position(node), _tree.receive.bind(node))


func _on_completed(node: ResearchNodeDef, _level: int) -> void:
	if visible:
		_refresh()
		if not _tree.celebrate(node):
			# It is in another tab.
			UiMotion.bump(_tabs[_research.tree.tabs.find(_tab_of(node))])


## Selling many things at once still updates it only once.
func _queue_refresh() -> void:
	if visible and not _refresh_queued:
		_refresh_queued = true
		_refresh.call_deferred()


func _refresh() -> void:
	_refresh_queued = false
	_tree.refresh(true)
	_details.refresh()


func _fit_title_tab() -> void:
	_frame.tab_width = _header.position.x + _header.size.x
