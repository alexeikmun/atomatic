class_name BigNumber
extends RefCounted
## Immutable number stored as mantissa * 10^exponent, for values far beyond
## what a float can hold.
##
## The mantissa is rounded to 12 decimals after every operation. That keeps
## 13 significant digits and makes small decimal amounts exact, so adding
## 1 coin ten times is really 10 coins and can pay a cost of 10.

const _MANTISSA_SCALE: float = 1.0e12
const _MANTISSA_DECIMALS: int = 12
## Beyond this gap the smaller operand cannot affect the result.
const _MAX_EXPONENT_GAP: int = 14

## Magnitude is in [1, 10), or 0 for zero. Do not modify after creation.
var mantissa: float = 0.0
## Do not modify after creation.
var exponent: int = 0


func _init(from_mantissa: float = 0.0, from_exponent: int = 0) -> void:
	if not is_finite(from_mantissa):
		push_error("BigNumber needs a finite mantissa.")
		return
	mantissa = from_mantissa
	exponent = from_exponent
	_normalize()


static func zero() -> BigNumber:
	return BigNumber.new()


static func from_float(value: float) -> BigNumber:
	return BigNumber.new(value)


## Reads the output of to_save_string(). Returns null if the text is invalid.
static func from_save_string(text: String) -> BigNumber:
	var parts: PackedStringArray = text.split("e")
	if parts.size() != 2 or not parts[0].is_valid_float() or not parts[1].is_valid_int():
		return null
	var parsed: float = parts[0].to_float()
	if not is_finite(parsed):
		return null
	return BigNumber.new(parsed, parts[1].to_int())


## Exact text form for save files, such as "1.25e3".
func to_save_string() -> String:
	return "%se%d" % [String.num(mantissa, _MANTISSA_DECIMALS), exponent]


## Infinite if the value is too large for a float, 0 if it is too small.
func to_float() -> float:
	if exponent >= 0:
		return mantissa * pow(10.0, exponent)
	return mantissa / pow(10.0, -exponent)


func is_zero() -> bool:
	return mantissa == 0.0


func is_negative() -> bool:
	return mantissa < 0.0


func negated() -> BigNumber:
	return BigNumber.new(-mantissa, exponent)


func plus(other: BigNumber) -> BigNumber:
	if is_zero():
		return other
	if other.is_zero():
		return self
	var gap: int = exponent - other.exponent
	if gap < 0:
		return other.plus(self)
	if gap > _MAX_EXPONENT_GAP:
		return self
	return BigNumber.new(mantissa + other.mantissa / pow(10.0, gap), exponent)


func minus(other: BigNumber) -> BigNumber:
	return plus(other.negated())


func times(other: BigNumber) -> BigNumber:
	return BigNumber.new(mantissa * other.mantissa, exponent + other.exponent)


func divided_by(other: BigNumber) -> BigNumber:
	if other.is_zero():
		push_error("BigNumber division by zero.")
		return zero()
	return BigNumber.new(mantissa / other.mantissa, exponent - other.exponent)


## Raises to a whole, non-negative power.
func to_power(power: int) -> BigNumber:
	if power < 0:
		push_error("BigNumber power must not be negative.")
		return zero()
	var result: BigNumber = BigNumber.new(1.0)
	var base: BigNumber = self
	var remaining: int = power
	while remaining > 0:
		if remaining % 2 == 1:
			result = result.times(base)
		remaining = floori(remaining / 2.0)
		if remaining > 0:
			base = base.times(base)
	return result


## Negative if this is smaller than other, 0 if equal, positive if larger.
func compare_to(other: BigNumber) -> int:
	var own_sign: int = signi(roundi(signf(mantissa)))
	var other_sign: int = signi(roundi(signf(other.mantissa)))
	if own_sign != other_sign:
		return own_sign - other_sign
	if exponent != other.exponent:
		return own_sign * signi(exponent - other.exponent)
	return roundi(signf(mantissa - other.mantissa))


func is_equal(other: BigNumber) -> bool:
	return compare_to(other) == 0


func is_at_least(other: BigNumber) -> bool:
	return compare_to(other) >= 0


func _to_string() -> String:
	return to_save_string()


func _normalize() -> void:
	if mantissa == 0.0:
		exponent = 0
		return
	# Lift tiny inputs so the power of ten below stays a normal float.
	if absf(mantissa) < 1.0e-290:
		mantissa *= 1.0e100
		exponent -= 100
	_shift(floori(log(absf(mantissa)) / log(10.0)))
	# log() can be off by one right at powers of ten.
	if absf(mantissa) < 1.0:
		_shift(-1)
	mantissa = roundf(mantissa * _MANTISSA_SCALE) / _MANTISSA_SCALE
	if absf(mantissa) >= 10.0:
		_shift(1)


func _shift(digits: int) -> void:
	if digits >= 0:
		mantissa /= pow(10.0, digits)
	else:
		mantissa *= pow(10.0, -digits)
	exponent += digits
