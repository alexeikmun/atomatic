class_name SplitterRow
extends PanelContainer
## One output of a Splitter in its panel: where it goes, how fast, and what may
## pass. Its arrow points the way the output does on screen.

const _DIMMED: float = 0.35
const _REFRESH_SECONDS: float = 0.25

@export var chip_scene: PackedScene
@export var idle_icon: Texture2D

var _simulation: Simulation
var _splitter: SplitterSim
var _port: PortDef
var _view: MachineView
var _chips: Dictionary[StringName, Button] = {}
var _seconds_to_refresh: float = 0.0

@onready var _arrow: TextureRect = %Arrow
@onready var _target: Label = %Target
@onready var _rate: Label = %Rate
@onready var _status: StatusPill = %Status
@onready var _filters: Control = %Filters
@onready var _any: Button = %Any
@onready var _items: Container = %Items


func _ready() -> void:
	_any.pressed.connect(_on_any_pressed)
	mouse_entered.connect(_light.bind(true))
	mouse_exited.connect(_light.bind(false))


func _process(delta: float) -> void:
	if _view == null or not is_visible_in_tree():
		return
	_point_arrow()
	_seconds_to_refresh -= delta
	if _seconds_to_refresh <= 0.0:
		_refresh()


func show_output(
		simulation: Simulation, splitter: SplitterSim, port: PortDef, view: MachineView
) -> void:
	_simulation = simulation
	_splitter = splitter
	_port = port
	_view = view
	_filters.visible = splitter.has_filters
	for old: Node in _items.get_children():
		_items.remove_child(old)
		old.queue_free()
	_chips.clear()
	for item: ItemDef in simulation.config.items:
		_add_chip(item)
	_refresh()
	refresh_filter()


func refresh_filter() -> void:
	var chosen: Array[StringName] = _splitter.filter_of(_port.id)
	_any.set_pressed_no_signal(chosen.is_empty())
	_any.modulate.a = 1.0 if chosen.is_empty() else _DIMMED
	for item_id: StringName in _chips:
		_chips[item_id].set_pressed_no_signal(chosen.has(item_id))
		_chips[item_id].modulate.a = 1.0 if chosen.has(item_id) else _DIMMED


func stop_lighting() -> void:
	_light(false)
	_view = null


func _add_chip(item: ItemDef) -> void:
	var chip: Button = chip_scene.instantiate() as Button
	_items.add_child(chip)
	chip.tooltip_text = tr(item.name_key)
	(chip.get_node(^"Icon") as ItemIcon).show_item(item)
	chip.toggled.connect(_on_chip_toggled.bind(item.id))
	_chips[item.id] = chip


func _refresh() -> void:
	_seconds_to_refresh = _REFRESH_SECONDS
	var links: Array[LinkSim] = _simulation.network.links_at(_splitter, _port)
	if links.is_empty():
		_target.text = tr(&"SPLITTER_NO_TUBE")
		_rate.text = ""
		_status.show_neutral(tr(&"SPLITTER_UNCONNECTED"), idle_icon)
		return
	var link: LinkSim = links[0]
	_target.text = tr(link.to.footprint.definition.name_key)
	_target.tooltip_text = _target.text
	_rate.text = tr(&"RATE_PER_SECOND").format({"value": String.num(link.rate(), 1)})
	if link.is_blocked:
		_status.show_status(tr(&"SPLITTER_BLOCKED"), true)
	elif link.rate() > 0.0 or not link.parcels().is_empty():
		_status.show_status(tr(&"SPLITTER_FLOWING"), false)
	else:
		_status.show_neutral(tr(&"SPLITTER_IDLE"), idle_icon)


func _point_arrow() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var middle: Vector3 = _view.global_position
	var mouth: Vector3 = _view.mouth_in_world(_port.id)
	mouth.y = middle.y
	_arrow.pivot_offset = _arrow.size * 0.5
	_arrow.rotation = (camera.unproject_position(mouth) - camera.unproject_position(middle)).angle()


## Shows which output on the model it is.
func _light(is_lit: bool) -> void:
	if is_instance_valid(_view):
		_view.port(_port.id).show_light(TubePort.Light.LIT if is_lit else TubePort.Light.NORMAL)


func _on_any_pressed() -> void:
	_splitter.set_filter(_port.id, [] as Array[StringName])


## Without any item, everything may pass again.
func _on_chip_toggled(is_on: bool, item_id: StringName) -> void:
	var chosen: Array[StringName] = _splitter.filter_of(_port.id)
	if is_on:
		chosen.append(item_id)
	else:
		chosen.erase(item_id)
	_splitter.set_filter(_port.id, chosen)
