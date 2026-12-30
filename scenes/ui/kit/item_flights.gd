class_name ItemFlights
extends Control
## Shows items flying to where they went. Purely visual.

const _MAX_ICONS: int = 5
const _ICON_SIZE: float = 32.0
const _SECONDS: float = 0.38
const _STAGGER: float = 0.035
const _ARC_HEIGHT: float = 70.0
# A burst looks like the coins of a sale. Speeds in UI units per second.
const _MAX_BURST: int = 12
const _BURST_STAGGER: float = 0.05
const _POP_SECONDS: float = 0.5
const _POP_SPEED_MIN: Vector2 = Vector2(-150.0, -420.0)
const _POP_SPEED_MAX: Vector2 = Vector2(150.0, -310.0)
const _GRAVITY: float = 850.0

@export var icon_scene: PackedScene


func fly(item: ItemDef, amount: int, from: Vector2, to: Vector2) -> void:
	for i: int in mini(amount, _MAX_ICONS):
		var icon: ItemIcon = _add_icon(item)
		var tween: Tween = icon.create_tween()
		tween.tween_interval(i * _STAGGER)
		tween.tween_callback(icon.show)
		tween.tween_method(_place.bind(icon, from, to), 0.0, 1.0, _SECONDS) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_callback(icon.queue_free)


## Items pop out of a machine first, then fly one after another. The callback
## runs each time one arrives.
func burst(item: ItemDef, amount: int, from: Vector2, to: Vector2, on_arrival: Callable) -> void:
	for i: int in mini(amount, _MAX_BURST):
		var icon: ItemIcon = _add_icon(item)
		var speed: Vector2 = Vector2(randf_range(_POP_SPEED_MIN.x, _POP_SPEED_MAX.x),
				randf_range(_POP_SPEED_MIN.y, _POP_SPEED_MAX.y))
		var tween: Tween = icon.create_tween()
		tween.tween_interval(i * _BURST_STAGGER)
		tween.tween_callback(icon.show)
		tween.tween_method(_place_popping.bind(icon, from, speed), 0.0, _POP_SECONDS, _POP_SECONDS)
		tween.tween_method(_place_flying.bind(icon, _popped(from, speed, _POP_SECONDS), to),
				0.0, 1.0, _SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_callback(icon.queue_free)
		tween.tween_callback(on_arrival)


func _add_icon(item: ItemDef) -> ItemIcon:
	var icon: ItemIcon = icon_scene.instantiate() as ItemIcon
	add_child(icon)
	icon.size = Vector2.ONE * _ICON_SIZE
	icon.show_item(item)
	icon.hide()
	icon.offset_transform_enabled = true
	return icon


func _popped(from: Vector2, speed: Vector2, seconds: float) -> Vector2:
	return from + speed * seconds + Vector2.DOWN * _GRAVITY * seconds * seconds * 0.5


func _place_popping(seconds: float, icon: ItemIcon, from: Vector2, speed: Vector2) -> void:
	icon.position = _popped(from, speed, seconds) - icon.size * 0.5
	icon.offset_transform_scale = Vector2.ONE * minf(1.0, 0.2 + seconds * 6.0)


func _place_flying(progress: float, icon: ItemIcon, from: Vector2, to: Vector2) -> void:
	icon.position = from.lerp(to, progress) - icon.size * 0.5
	icon.offset_transform_scale = Vector2.ONE * lerpf(1.0, 0.6, progress)


func _place(progress: float, icon: ItemIcon, from: Vector2, to: Vector2) -> void:
	var arc: Vector2 = Vector2.UP * sin(progress * PI) * _ARC_HEIGHT
	icon.position = from.lerp(to, progress) + arc - icon.size * 0.5
	icon.offset_transform_scale = Vector2.ONE * lerpf(1.0, 0.6, progress)
