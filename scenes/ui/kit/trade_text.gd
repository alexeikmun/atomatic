class_name TradeText
## Texts about the trader's visits.


static func countdown(seconds: float) -> String:
	var whole: int = ceili(seconds)
	@warning_ignore("integer_division")
	return _tr(&"COUNTDOWN").format({"minutes": whole / 60, "seconds": "%02d" % (whole % 60)})


## The offer may be null.
static func offer(item: ItemDef, trader: TraderDef) -> String:
	if item == null:
		return _tr(&"OFFER_NONE")
	return _tr(&"OFFER_ITEM").format({
		"item": _tr(item.name_key), "factor": factor(trader)})


## Without a decimal point if it is a whole number.
static func factor(trader: TraderDef) -> String:
	return String.num(trader.offer_multiplier, 1).trim_suffix(".0")


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
