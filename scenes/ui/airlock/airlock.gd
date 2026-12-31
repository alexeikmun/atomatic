class_name Airlock
extends ColorRect
## Covers the screen for a moment while the alien leaves or enters the ship.

const _MOVE_SECONDS: float = 0.36
const _CLOSED_SECONDS: float = 0.08
const _OPENING: NodePath = ^"material:shader_parameter/opening"

var is_playing: bool = false


func _ready() -> void:
	hide()


## Calls the function while nothing can be seen, and the other at the end.
func play(while_closed: Callable, when_open: Callable) -> void:
	is_playing = true
	(material as ShaderMaterial).set_shader_parameter(&"size", size)
	show()
	var tween: Tween = create_tween()
	tween.tween_property(self, _OPENING, 0.0, _MOVE_SECONDS).from(1.0) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(while_closed)
	tween.tween_interval(_CLOSED_SECONDS)
	tween.tween_property(self, _OPENING, 1.0, _MOVE_SECONDS) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(_finish)
	tween.tween_callback(when_open)


func _finish() -> void:
	is_playing = false
	hide()
