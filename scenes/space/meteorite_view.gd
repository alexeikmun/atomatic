class_name MeteoriteView
extends Node3D
## Shows one meteorite. It cracks and shrinks while it empties, then bursts.

signal crack_clicked

const _BUMPS: int = 7
const _DENTS: int = 5
const _QUARKS: int = 7
const _CRACKS: int = 9
const _CRACK_PIECES: int = 4
const _SHRINK_SPEED: float = 6.0
const _ARRIVE_SECONDS: float = 2.5
const _ARRIVE_FROM: Vector3 = Vector3(14.0, -12.0, -6.0)
const _BURST_SECONDS: float = 1.2
const _CLICK_MARGIN: float = 0.15

@export var bump_mesh: Mesh
@export var crack_mesh: Mesh
@export var rock: Material
@export var light_rock: Material
@export var dark_rock: Material
@export var quark_materials: Array[Material] = []

var meteorite: Meteorite

var _cracks: Array[Node3D] = []
var _shown_left: int = -1
var _radius: float = 0.0
var _spin: Vector3
## Still far away while it arrives.
var _away: Vector3 = Vector3.ZERO
var _click_shape: SphereShape3D = SphereShape3D.new()

@onready var _rock: Node3D = %Rock
@onready var _target: MeteoriteTarget = %Target
@onready var _glow: Node3D = %Glow
@onready var _glow_target: Interactable = %GlowTarget
@onready var _chunks: CPUParticles3D = %Chunks


func _ready() -> void:
	_set_glow(false)
	_glow_target.interacted.connect(crack_clicked.emit)
	(%TargetShape as CollisionShape3D).shape = _click_shape


func bind(new_meteorite: Meteorite, space: SpaceSim) -> void:
	meteorite = new_meteorite
	_target.meteorite = meteorite
	_target.space = space
	_radius = meteorite.radius()
	# The same meteorite always looks the same.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(meteorite.spot)
	_spin = Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(0.05, 0.16), 0.0)
	_build(rng)


## Comes from far away instead of just being there.
func arrive() -> void:
	_away = _ARRIVE_FROM
	create_tween().tween_property(self, ^"_away", Vector3.ZERO, _ARRIVE_SECONDS) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## The place comes from the simulation, in local space.
func show_state(place: Vector3, delta: float) -> void:
	position = place + _away
	_radius = lerpf(_radius, meteorite.radius(), 1.0 - exp(-_SHRINK_SPEED * delta))
	_rock.scale = Vector3.ONE * _radius
	_rock.rotation += _spin * delta
	_click_shape.radius = _radius + _CLICK_MARGIN
	_target.label_height = _radius + 0.35
	if _glow.visible:
		_place_glow()
	if meteorite.left != _shown_left:
		_shown_left = meteorite.left
		var emptied: float = 1.0 - float(meteorite.left) / meteorite.start_amount
		for i: int in _cracks.size():
			_cracks[i].visible = emptied > float(i) / _cracks.size()
		_target.hint_changed.emit()


func target() -> MeteoriteTarget:
	return _target


## The reach of the hose is different now.
func refresh_label() -> void:
	_target.hint_changed.emit()


func show_glow(is_open: bool) -> void:
	_set_glow(is_open)
	if is_open:
		_place_glow()


## Flies apart, then removes itself.
func burst() -> void:
	_set_glow(false)
	_target.queue_free()
	_rock.hide()
	_chunks.scale_amount_min = _radius * 0.25
	_chunks.scale_amount_max = _radius * 0.6
	_chunks.emitting = true
	create_tween().tween_callback(queue_free).set_delay(_BURST_SECONDS)


func _set_glow(is_open: bool) -> void:
	_glow.visible = is_open
	(%GlowShape as CollisionShape3D).disabled = not is_open


## Always on the side the player sees.
func _place_glow() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var direction: Vector3 = global_position.direction_to(camera.global_position)
	_glow.position = direction * _radius
	_glow.look_at(camera.global_position)
	var beat: float = 1.0 + 0.16 * sin(Time.get_ticks_msec() * 0.012)
	(%GlowLook as Node3D).scale = Vector3.ONE * beat


## Everything has the size of a meteorite with a radius of 1.
func _build(rng: RandomNumberGenerator) -> void:
	_add(bump_mesh, rock, Transform3D(Basis.from_scale(Vector3.ONE * 0.9), Vector3.ZERO))
	for i: int in _BUMPS:
		var direction: Vector3 = _direction(rng)
		var size: float = rng.randf_range(0.36, 0.55)
		_add(bump_mesh, light_rock if i % 3 == 0 else rock,
				Transform3D(Basis.from_scale(Vector3.ONE * size), direction * (1.0 - size)))
	for i: int in _DENTS:
		var size: float = rng.randf_range(0.12, 0.24)
		_add(bump_mesh, dark_rock, _on_surface(_direction(rng), 0.93) \
				* Transform3D(Basis.from_scale(Vector3(size, 0.07, size)), Vector3.ZERO))
	for i: int in _QUARKS:
		_add(bump_mesh, quark_materials[i % quark_materials.size()], Transform3D(
				Basis.from_scale(Vector3.ONE * rng.randf_range(0.09, 0.13)), _direction(rng) * 0.95))
	for i: int in _CRACKS:
		_cracks.append(_add_crack(rng))


## A zigzag over the surface.
func _add_crack(rng: RandomNumberGenerator) -> Node3D:
	var crack: Node3D = Node3D.new()
	_rock.add_child(crack)
	var from: Vector3 = _direction(rng)
	var heading: Vector3 = from.cross(_direction(rng)).normalized()
	for i: int in _CRACK_PIECES:
		var turned: Vector3 = heading.rotated(from, 0.7 if i % 2 == 0 else -0.7)
		var to: Vector3 = (from + turned * 0.3).normalized()
		var middle: Vector3 = (from + to).normalized() * 0.99
		var along: Vector3 = (to - from).normalized()
		var piece: MeshInstance3D = _add(crack_mesh, dark_rock, Transform3D(
				Basis(along.cross(middle.normalized()), along, middle.normalized()), middle))
		piece.reparent(crack, false)
		from = to
	return crack


func _add(mesh: Mesh, material: Material, place: Transform3D) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.transform = place
	_rock.add_child(instance)
	return instance


func _on_surface(direction: Vector3, distance: float) -> Transform3D:
	var side: Vector3 = direction.cross(
			Vector3.UP if absf(direction.y) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(side, direction, side.cross(direction)), direction * distance)


func _direction(rng: RandomNumberGenerator) -> Vector3:
	return Vector3(rng.randfn(), rng.randfn(), rng.randfn() + 0.001).normalized()
