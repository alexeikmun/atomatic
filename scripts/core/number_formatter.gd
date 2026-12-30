class_name NumberFormatter
## Turns a BigNumber into short, readable text such as "12.5K" or "3.20e45".
## Digits are cut, not rounded, so the player never sees more than they own.

## Translation keys for thousands, millions, billions and trillions.
const _SUFFIX_KEYS: Array[StringName] = [
	&"NUMBER_THOUSANDS", &"NUMBER_MILLIONS", &"NUMBER_BILLIONS", &"NUMBER_TRILLIONS",
]
const _SMALLEST_PLAIN_EXPONENT: int = -2


static func format(number: BigNumber) -> String:
	if number.is_zero():
		return "0"
	if number.is_negative():
		return "-" + format(number.negated())
	var group: int = floori(number.exponent / 3.0)
	if number.exponent < _SMALLEST_PLAIN_EXPONENT or group > _SUFFIX_KEYS.size():
		return "%.2fe%d" % [_cut(number.mantissa, 2), number.exponent]
	if group <= 0:
		return _trimmed(number.to_float(), 2)
	var digits_before_point: int = number.exponent - group * 3
	var scaled: float = number.mantissa * pow(10.0, digits_before_point)
	var text: String = _trimmed(scaled, 2 - digits_before_point)
	return String(TranslationServer.translate(_SUFFIX_KEYS[group - 1])) \
			.format({"value": text})


static func _cut(value: float, decimals: int) -> float:
	var scale: float = pow(10.0, decimals)
	# The tiny offset stops 1.15 (stored as 1.1499...) from becoming 1.14.
	return floorf(value * scale + 1.0e-6) / scale


static func _trimmed(value: float, decimals: int) -> String:
	return String.num(_cut(value, decimals), decimals).trim_suffix(".0")
