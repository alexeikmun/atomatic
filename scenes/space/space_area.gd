class_name SpaceArea
extends Node3D
## Shows the area outside the ship, and turns clicks and keys there into what
## the player wants. The simulation decides everything else.

signal hovered_changed(target: Interactable)
signal quarks_mined(item: ItemDef, count: int, from: Vector3)

## The camera may go anywhere over it.
const _VIEW_SIZE: Vector2 = Vector2(80.0, 80.0)

@export var meteorite_scene: PackedScene

## Whether the player may move and turn the camera.
var controls_enabled: bool = false:
	set(value):
		controls_enabled = value
		_camera.controls_enabled = value
## Whether the mouse works here.
var pointer_enabled: bool = false:
	set(value):
		pointer_enabled = value
		_pointer.enabled = value

var _simulation: Simulation
var _space: SpaceSim
var _views: Dictionary[Meteorite, MeteoriteView] = {}

@onready var alien: SpaceAlien = %Alien
@onready var _camera: FollowCamera = %SpaceCamera
@onready var _pointer: WorldPointer = %SpacePointer
@onready var _marker: DestinationMarker = %Marker
@onready var _hose: HoseView = %Hose
@onready var _hatch: Node3D = %HoseStart
@onready var _drill_sound: DrillSound = %DrillSound
@onready var _float_sound: FloatSound = %FloatSound
@onready var _quark_pop: QuarkPop = %QuarkPop
@onready var _meteorites: Node3D = %Meteorites


func _ready() -> void:
	hide()
	_pointer.enabled = false
	_pointer.floor_height = global_position.y
	_marker.height = global_position.y
	_camera.fit_room(_VIEW_SIZE)
	_pointer.hovered_changed.connect(hovered_changed.emit)
	_pointer.target_clicked.connect(_on_target_clicked)
	_pointer.floor_clicked.connect(_on_floor_clicked)


func bind(simulation: Simulation) -> void:
	_simulation = simulation
	_space = simulation.space
	for meteorite: Meteorite in _space.field.meteorites:
		_add_view(meteorite)
	_space.field.added.connect(_on_added)
	_space.field.burst.connect(_on_burst)
	_space.hose_tightened.connect(_on_hose_tightened)
	_space.drill.crack_changed.connect(_on_crack_changed)
	_space.drill.quarks_mined.connect(_on_quarks_mined)
	_space.upgraded.connect(_on_upgraded)


## Shows this place instead of the ship.
func enter() -> void:
	show()
	_show_state(0.0)
	_camera.snap()
	_camera.make_current()


func leave() -> void:
	hide()
	_marker.hide()
	_drill_sound.silence()
	_float_sound.silence()


func lift_view(meters: float) -> void:
	_camera.lift = meters


func _process(delta: float) -> void:
	if visible and _space != null:
		_show_state(delta)


func _physics_process(_delta: float) -> void:
	if not visible or _space == null:
		return
	var input: Vector2 = Vector2.ZERO
	if controls_enabled:
		input = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back") \
				.rotated(-_camera.global_rotation.y)
	_space.steering = input


## Between the last two steps, so it moves smoothly at any frame rate.
func _show_state(delta: float) -> void:
	var fraction: float = _simulation.step_fraction()
	for meteorite: Meteorite in _views:
		_views[meteorite].show_state(_place(meteorite.position(1.0 - fraction)), delta)
	var drilled: Meteorite = _space.drill.target
	alien.show_state(_place(_space.previous_position.lerp(_space.position, fraction)),
			_space.velocity, drilled != null,
			Vector3.ZERO if drilled == null else _place(drilled.position()),
			_space.drill.extra_pace, delta)
	_float_sound.show_state(_space.velocity.length() / _space.definition.move_speed, delta)
	_drill_sound.show_state(drilled != null, _space.drill.extra_pace, delta)
	_hose.show_between(_hose.to_local(_hatch.global_position), _hose.to_local(alien.hose_end()),
			_space.hose_length, delta)


## Meters from the hatch, on the plane where everything floats.
func _place(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)


func _add_view(meteorite: Meteorite) -> MeteoriteView:
	var view: MeteoriteView = meteorite_scene.instantiate() as MeteoriteView
	_meteorites.add_child(view)
	view.bind(meteorite, _space)
	view.position = _place(meteorite.position())
	view.crack_clicked.connect(_space.drill.hit_crack)
	_views[meteorite] = view
	return view


func _on_added(meteorite: Meteorite) -> void:
	_add_view(meteorite).arrive()


func _on_burst(meteorite: Meteorite) -> void:
	_views[meteorite].burst()
	_views.erase(meteorite)


func _on_target_clicked(target: Interactable) -> void:
	if target is MeteoriteTarget:
		_space.mine((target as MeteoriteTarget).meteorite)
	else:
		target.interact()


func _on_floor_clicked(point: Vector3) -> void:
	var local: Vector3 = to_local(point)
	_marker.show_at(to_global(_place(_space.float_to(Vector2(local.x, local.z)))))


func _on_hose_tightened(_speed: float) -> void:
	_hose.shake()
	alien.pull()


func _on_crack_changed() -> void:
	for meteorite: Meteorite in _views:
		_views[meteorite].show_glow(
				_space.drill.is_crack_open and meteorite == _space.drill.target)


func _on_quarks_mined(item_id: StringName, count: int) -> void:
	alien.kick()
	_quark_pop.pop(count)
	quarks_mined.emit(_simulation.config.find_item(item_id), count,
			to_global(_place(_space.drill.target.position())))


func _on_upgraded() -> void:
	for view: MeteoriteView in _views.values():
		view.refresh_label()
