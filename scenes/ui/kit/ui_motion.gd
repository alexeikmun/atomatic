class_name UiMotion
## Small shared UI animations. They only change how a control is drawn, so
## layout and clicks are not affected.

const POP_SECONDS: float = 0.16
const _POP_SCALE: float = 0.9
const _SQUASH_SCALE: Vector2 = Vector2(1.04, 0.88)
const _RELEASE_SECONDS: float = 0.18
const _BUMP_SCALE: float = 1.12
const _BUMP_SECONDS: float = 0.16
const _SHAKE: Array[float] = [5.0, -5.0, 3.5, -3.0, 1.5, 0.0]
const _SHAKE_SECONDS: float = 0.045
## Scale and seconds.
const _BOUNCE: Array[Array] = [[Vector2(1.14, 0.78), 0.08], [Vector2(0.92, 1.16), 0.12],
		[Vector2(1.04, 0.95), 0.1], [Vector2.ONE, 0.12]]


## Grows and fades in from the bottom center.
static func pop_in(control: Control, seconds: float = POP_SECONDS) -> void:
	control.offset_transform_enabled = true
	control.offset_transform_pivot_ratio = Vector2(0.5, 1.0)
	control.offset_transform_scale = Vector2.ONE * _POP_SCALE
	control.modulate.a = 0.0
	var tween: Tween = control.create_tween().set_parallel()
	tween.tween_property(control, ^"offset_transform_scale", Vector2.ONE, seconds) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, ^"modulate:a", 1.0, seconds * 0.6)


static func press(control: Control) -> void:
	control.offset_transform_enabled = true
	control.offset_transform_pivot_ratio = Vector2(0.5, 1.0)
	control.offset_transform_scale = _SQUASH_SCALE


static func release(control: Control) -> void:
	control.create_tween().tween_property(
			control, ^"offset_transform_scale", Vector2.ONE, _RELEASE_SECONDS) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## One happy hop: flat, then tall, then normal again.
static func bounce(control: Control) -> void:
	control.offset_transform_enabled = true
	control.offset_transform_pivot_ratio = Vector2(0.5, 1.0)
	var tween: Tween = control.create_tween()
	for step: Array in _BOUNCE:
		tween.tween_property(control, ^"offset_transform_scale", step[0], step[1]) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## A small "no": it trembles sideways.
static func shake(control: Control) -> void:
	control.offset_transform_enabled = true
	var tween: Tween = control.create_tween()
	for x: float in _SHAKE:
		tween.tween_property(control, ^"offset_transform_position", Vector2(x, 0.0), _SHAKE_SECONDS) \
				.set_trans(Tween.TRANS_SINE)


## A quick beat, for something that just received something.
static func bump(control: Control) -> void:
	control.offset_transform_enabled = true
	control.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	control.offset_transform_scale = Vector2.ONE * _BUMP_SCALE
	control.create_tween().tween_property(
			control, ^"offset_transform_scale", Vector2.ONE, _BUMP_SECONDS) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
