class_name CountingLabel
extends Label
## A number that runs up or down to its new value instead of jumping.

const _SECONDS: float = 0.35

var _shown: float = 0.0
var _tween: Tween


func show_number(number: BigNumber, is_instant: bool = false) -> void:
	if _tween != null:
		_tween.kill()
	var target: float = number.to_float()
	if is_instant or is_equal_approx(target, _shown):
		_finish(number)
		return
	_tween = create_tween()
	_tween.tween_method(_show, _shown, target, _SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# The exact value, because a float cannot hold every number.
	_tween.tween_callback(_finish.bind(number))


func _show(value: float) -> void:
	_shown = value
	text = NumberFormatter.format(BigNumber.from_float(roundf(value)))


func _finish(number: BigNumber) -> void:
	_shown = number.to_float()
	text = NumberFormatter.format(number)
