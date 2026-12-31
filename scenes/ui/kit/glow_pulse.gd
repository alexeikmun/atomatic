class_name GlowPulse
extends Panel
## A soft light around its parent. It shines once, or as long as it is lit. Purely
## visual.

const _RISE_SECONDS: float = 0.12
const _FALL_SECONDS: float = 0.75
## How bright it is while lit.
const _LIT: float = 0.6

var is_lit: bool = false:
	set(value):
		if value != is_lit:
			is_lit = value
			_restart().tween_property(self, ^"modulate:a", _LIT if is_lit else 0.0, _RISE_SECONDS)

var _tween: Tween


func _ready() -> void:
	modulate.a = 0.0


func pulse() -> void:
	var tween: Tween = _restart()
	tween.tween_property(self, ^"modulate:a", 1.0, _RISE_SECONDS)
	tween.tween_property(self, ^"modulate:a", _LIT if is_lit else 0.0, _FALL_SECONDS) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _restart() -> Tween:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	return _tween
