class_name ResearchText
## Turns the effects of research into numbers the player knows from the machines.


## The value of an effect with this much bonus from research.
static func effect_value(effect: ResearchEffectDef, bonus: int) -> String:
	var generator: GeneratorDef = effect.machine as GeneratorDef
	var assembler: AssemblerDef = effect.machine as AssemblerDef
	match effect.kind:
		ResearchEffectDef.Kind.SPAWN_RATE:
			var rate: float = (1.0 + bonus / 100.0) / generator.spawn_interval
			return _tr(&"RATE_PER_SECOND").format({"value": String.num(rate, 2)})
		ResearchEffectDef.Kind.DOUBLE_SPAWN:
			return _tr(&"PERCENT").format({"value": bonus})
		ResearchEffectDef.Kind.SLIDER_RANGE:
			if bonus == 0:
				return _tr(&"EFFECT_LOCKED")
			return _tr(&"PERCENT_RANGE").format({"from": 50 - bonus, "to": 50 + bonus})
		ResearchEffectDef.Kind.INPUT_CAPACITY:
			if effect.machine is LoadingBayDef:
				return str((effect.machine as LoadingBayDef).capacity + bonus)
			return str(assembler.input_storage[0].count + bonus)
		ResearchEffectDef.Kind.OUTPUT_CAPACITY:
			return str(bonus + (generator.storage[0].count if generator != null \
					else assembler.tray_capacity))
		ResearchEffectDef.Kind.AUTO_CRAFT:
			return craft_pace(float(bonus) if bonus > 0 else assembler.craft_interval)
		ResearchEffectDef.Kind.HOSE_LENGTH:
			return _tr(&"METERS").format({"value": roundi(effect.space.hose_length + bonus)})
		ResearchEffectDef.Kind.DRILL_SPEED:
			return _tr(&"RATE_PER_SECOND").format({"value": String.num(
					(1.0 + bonus / 100.0) / effect.space.drill_interval, 2)})
		ResearchEffectDef.Kind.VISIT_INTERVAL:
			return _tr(&"SECONDS").format(
					{"value": roundi(effect.trader.visit_interval - bonus)})
	return ""


static func craft_pace(seconds: float) -> String:
	return _tr(&"EFFECT_EVERY").format({"seconds": String.num(seconds, 1).trim_suffix(".0")})


static func level(current: int, highest: int) -> String:
	return _tr(&"RESEARCH_LEVEL").format({"level": current, "max": highest})


static func completed(node: ResearchNodeDef, new_level: int) -> String:
	var key: StringName = &"RESEARCH_TOAST_LEVEL" if node.max_level > 1 else &"RESEARCH_TOAST"
	return _tr(key).format({"name": _tr(node.name_key), "level": new_level})


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
