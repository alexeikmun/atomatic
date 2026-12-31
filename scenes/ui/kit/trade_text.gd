class_name TradeText
## Texts about the trader's visits.


static func countdown(seconds: float) -> String:
	var whole: int = ceili(seconds)
	@warning_ignore("integer_division")
	return _tr(&"COUNTDOWN").format({"minutes": whole / 60, "seconds": "%02d" % (whole % 60)})


## Without a decimal point if it is a whole number.
static func factor(trader: TraderDef) -> String:
	return String.num(trader.offer_multiplier, 1).trim_suffix(".0")


## Shows on a slot what he pays for the item, or that he does not want it. Null
## stands for an empty slot.
static func mark_slot(slot: ItemSlot, item: ItemDef, trader: TraderSim) -> void:
	slot.set_dimmed(item != null and not item.is_sellable)
	if item == null:
		slot.show_trade("", "")
		return
	if not item.is_sellable:
		slot.show_trade("", "")
		slot.tooltip_text = "%s\n%s" % [_tr(item.name_key), _tr(&"BAY_NO_CRUMBS")]
		return
	var is_offer: bool = item == trader.current_offer
	slot.show_trade(price(item), badge(trader.definition) if is_offer else "")
	slot.tooltip_text = "%s\n%s" % [_tr(item.name_key), _tr(&"SLOT_KEYS")]


## What he normally pays for one.
static func price(item: ItemDef) -> String:
	return NumberFormatter.format(BigNumber.from_float(item.sell_value))


static func badge(trader: TraderDef) -> String:
	return _tr(&"OFFER_FACTOR").format({"factor": factor(trader)})


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
