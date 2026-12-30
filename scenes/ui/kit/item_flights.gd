class_name ItemFlights
extends Control
## Shows taken items flying to where they went. Purely visual.

const _MAX_ICONS: int = 5
const _ICON_SIZE: float = 32.0
const _SECONDS: float = 0.38
const _STAGGER: float = 0.035
const _ARC_HEIGHT: float = 70.0

@export var icon_scene: PackedScene


func fly(item: ItemDef, amount: int, from: Vector2, to: Vector2) -> void:
	for i: int in mini(amount, _MAX_ICONS):
		var icon: ItemIcon = icon_scene.instantiate() as ItemIcon
		add_child(icon)
		icon.size = Vector2.ONE * _ICON_SIZE
		icon.show_item(item)
		icon.hide()
		var tween: Tween = icon.create_tween()
		tween.tween_interval(i * _STAGGER)
		tween.tween_callback(icon.show)
		tween.tween_method(_place.bind(icon, from, to), 0.0, 1.0, _SECONDS) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_callback(icon.queue_free)


func _place(progress: float, icon: ItemIcon, from: Vector2, to: Vector2) -> void:
	var arc: Vector2 = Vector2.UP * sin(progress * PI) * _ARC_HEIGHT
	icon.position = from.lerp(to, progress) + arc - icon.size * 0.5
	icon.offset_transform_enabled = true
	icon.offset_transform_scale = Vector2.ONE * lerpf(1.0, 0.6, progress)
