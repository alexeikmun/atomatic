class_name GlowPulse
extends Panel
## A soft light around its parent that shines once. Purely visual.

const _RISE_SECONDS: float = 0.12
const _FALL_SECONDS: float = 0.75


func _ready() -> void:
	modulate.a = 0.0


func pulse() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"modulate:a", 1.0, _RISE_SECONDS)
	tween.tween_property(self, ^"modulate:a", 0.0, _FALL_SECONDS) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
