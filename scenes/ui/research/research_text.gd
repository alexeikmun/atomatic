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
		ResearchEffectDef.Kind.UNLOCK_TUBES, ResearchEffectDef.Kind.SPLITTER_FILTERS:
			return _tr(&"EFFECT_UNLOCKED" if bonus > 0 else &"EFFECT_LOCKED")
	return ""


static func craft_pace(seconds: float) -> String:
	return _tr(&"EFFECT_EVERY").format({"seconds": String.num(seconds, 1).trim_suffix(".0")})


static func level(current: int, highest: int) -> String:
	return _tr(&"RESEARCH_LEVEL").format({"level": current, "max": highest})


## Why it cannot start right now, or empty. Of several missing requirements, it
## names the first.
static func refusal(node: ResearchNodeDef, research: ResearchSim) -> String:
	match research.check(node.id):
		ResearchSim.Result.MAX_LEVEL:
			return _tr(&"RESEARCH_MAX_LEVEL")
		ResearchSim.Result.LOCKED:
			return requirement(research.missing_requirements(node)[0], research)
		ResearchSim.Result.BUSY:
			return _tr(&"RESEARCH_BUSY").format({"name": _tr(research.active.name_key)})
		ResearchSim.Result.NOT_ENOUGH_COINS:
			return _tr(&"BUILD_MISSING_COINS").format(
					{"amount": NumberFormatter.format(research.missing_coins(node))})
	return ""


static func requirement(needed: ResearchRequirement, research: ResearchSim) -> String:
	var node: ResearchNodeDef = research.tree.find_node(needed.node_id)
	var key: StringName = &"RESEARCH_NEEDS_NODE" if node.shows_levels() else &"RESEARCH_NEEDS_UNLOCK"
	return _tr(key).format({"name": _tr(node.name_key), "level": needed.level})


## What kind of research it is, and the level if it has any.
static func type(node: ResearchNodeDef, current_level: int) -> String:
	if not node.is_known:
		return _tr(&"RESEARCH_UNKNOWN")
	if not node.shows_levels():
		return _tr(&"RESEARCH_TYPE_FACILITY")
	return _tr(&"RESEARCH_TYPE_UPGRADE").format({"level": level(current_level, node.max_level)})


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
