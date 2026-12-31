class_name TubeView
extends Node3D
## A glass tube between two machines. It shows the items inside, and a warning
## when they cannot go on. Without a link it is only a preview.

const _NEUTRAL: Color = Color(0.8, 0.95, 1.0)
const _BLOCKED: Color = Color(1.0, 0.62, 0.2)
const _ALPHA: float = 0.24
const _BLOCKED_ALPHA: float = 0.42
const _GLOW: float = 0.7
## Items grow while they enter, over this share of the way.
const _ENTER_SHARE: float = 0.1
const _ITEM_RADIUS: float = 0.145
const _POP_SECONDS: float = 0.4
## How often the shown numbers change while hovered.
const _REFRESH_SECONDS: float = 0.5

var is_highlighted: bool = false:
	set(value):
		is_highlighted = value
		_refresh_look()

var _simulation: Simulation
var _link: LinkSim
var _items: TubeItems
var _curve: Curve3D
var _color: Color = _NEUTRAL
## The items on screen, in the order of those inside.
var _shown: Array[ParticleVisual] = []
var _seconds_to_refresh: float = 0.0

@onready var _glass: MeshInstance3D = %Glass
@onready var _material: StandardMaterial3D = _glass.material_override as StandardMaterial3D
@onready var _warning: Sprite3D = %Warning
@onready var target: TubeTarget = %Target


func bind(simulation: Simulation, link: LinkSim, items: TubeItems) -> void:
	_simulation = simulation
	_link = link
	_items = items
	if link.carried.size() == 1:
		_color = link.carried[0].color.lerp(Color.WHITE, 0.35)
	link.blocked_changed.connect(_refresh_look)
	_refresh_look()


## Color for a preview.
func show_color(color: Color) -> void:
	_color = color
	_refresh_look()


## Lays it between two points. The shape for the mouse can wait while the ends
## still move.
func lay(from: Vector3, to: Vector3, lane: int, is_final: bool = true) -> void:
	_curve = TubeShape.curve_between(from, to, lane)
	_glass.mesh = TubeShape.build(_curve)
	_warning.position = _curve.sample_baked(_curve.get_baked_length() * 0.5) + Vector3.UP * 0.05
	if is_final and _link != null:
		target.follow(_curve)


## How far it passes from a point, seen from above.
func floor_distance(point: Vector2) -> float:
	var closest: float = INF
	var before: Vector2 = Vector2.INF
	for place: Vector3 in _curve.get_baked_points():
		var here: Vector2 = Vector2(place.x, place.z)
		if before.is_finite():
			closest = minf(closest, point.distance_to(
					Geometry2D.get_closest_point_to_segment(point, before, here)))
		before = here
	return closest


## Swells for a moment.
func pop() -> void:
	var tween: Tween = create_tween()
	_material.grow = true
	_material.grow_amount = 0.12
	tween.tween_property(_material, ^"grow_amount", 0.0, _POP_SECONDS) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _material.grow = false)


## Call it before freeing the view, or its items are lost to the others.
func release_items() -> void:
	for particle: ParticleVisual in _shown:
		_items.give_back(particle)
	_shown.clear()


func _process(delta: float) -> void:
	if _link == null or not is_visible_in_tree():
		return
	_show_items()
	if is_highlighted:
		_seconds_to_refresh -= delta
		if _seconds_to_refresh <= 0.0:
			_seconds_to_refresh = _REFRESH_SECONDS
			target.hint_changed.emit()


func _show_items() -> void:
	var inside: Array[LinkSim.Parcel] = _link.parcels()
	while _shown.size() > inside.size():
		_items.give_back(_shown.pop_back())
	while _shown.size() < inside.size():
		var particle: ParticleVisual = _items.borrow()
		if particle == null:
			break
		_shown.append(particle)
	var length: float = _curve.get_baked_length()
	var fraction: float = _simulation.step_fraction()
	for i: int in _shown.size():
		_shown[i].show_item(_simulation.config.find_item(inside[i].item_id), _ITEM_RADIUS)
		var progress: float = _link.progress_of(inside[i], fraction)
		_shown[i].position = _curve.sample_baked(progress * length, true)
		_shown[i].scale = Vector3.ONE * clampf(progress / _ENTER_SHARE, 0.3, 1.0)


## Blocked tubes turn orange and show a warning sign.
func _refresh_look() -> void:
	if not is_node_ready():
		return
	var is_blocked: bool = _link != null and _link.is_blocked
	var color: Color = _BLOCKED if is_blocked else _color
	_warning.visible = is_blocked
	_material.albedo_color = Color(color, _BLOCKED_ALPHA if is_blocked else _ALPHA)
	_material.emission_enabled = is_highlighted or _link == null
	_material.emission = color
	_material.emission_energy_multiplier = _GLOW
	if is_highlighted:
		_material.albedo_color.a = 0.6
