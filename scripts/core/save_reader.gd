class_name SaveReader
## Reads values from parsed JSON, falling back when they are missing or have
## the wrong type, so a damaged save cannot crash the simulation.


static func get_int(data: Dictionary, key: String, fallback: int = 0) -> int:
	var value: Variant = data.get(key)
	if value is int:
		return value
	if value is float and is_finite(value):
		return roundi(value)
	return fallback


static func get_bool(data: Dictionary, key: String, fallback: bool = false) -> bool:
	var value: Variant = data.get(key)
	return value if value is bool else fallback


static func get_float(data: Dictionary, key: String, fallback: float = 0.0) -> float:
	var value: Variant = data.get(key)
	if value is int or (value is float and is_finite(value)):
		return value
	return fallback


static func get_text(data: Dictionary, key: String, fallback: String = "") -> String:
	var value: Variant = data.get(key)
	if value is String or value is StringName:
		return String(value)
	return fallback


static func get_dictionary(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}


## Numbers in an array; anything else is skipped.
static func get_ints(data: Dictionary, key: String) -> Array[int]:
	var result: Array[int] = []
	var value: Variant = data.get(key)
	if value is Array:
		for entry: Variant in value:
			if entry is int or (entry is float and is_finite(entry)):
				result.append(roundi(entry))
	return result


## Texts in an array; anything else is skipped.
static func get_texts(data: Dictionary, key: String) -> Array[String]:
	var result: Array[String] = []
	var value: Variant = data.get(key)
	if value is Array:
		for entry: Variant in value:
			if entry is String or entry is StringName:
				result.append(String(entry))
	return result


## Entries of an array that are dictionaries; anything else is skipped.
static func get_dictionaries(data: Dictionary, key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var value: Variant = data.get(key)
	if value is Array:
		for entry: Variant in value:
			if entry is Dictionary:
				result.append(entry)
	return result
