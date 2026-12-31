class_name ResearchMoment
extends AudioStreamPlayer
## What happens when a research is finished: a chime, a bounce of the toolbar
## button and a card. If the research window is open, the tree shows it instead.

const _GROUP: StringName = &"research"

@export var music: Music
@export var toolbar: BuildToolbar
@export var window: ResearchWindow
@export var stack: NoticeStack

var _research: ResearchSim
var _merge_seconds: float = 0.0
## Finished since the player last looked at the tree. Not saved.
var _unseen: int = 0
var _last_chime: float = -INF


func bind(simulation: Simulation) -> void:
	_research = simulation.research
	_merge_seconds = simulation.config.notices.merge_seconds
	stack.setup(simulation.config.notices)
	_research.completed.connect(_on_completed)
	window.toggled.connect(_on_window_toggled)


func _on_completed(node: ResearchNodeDef, level: int) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var is_alone: bool = now - _last_chime >= _merge_seconds
	if is_alone:
		_last_chime = now
		play()
		music.soften(stream.get_length())
	if window.visible:
		return
	_unseen += 1
	toolbar.show_unseen_research(_unseen)
	if is_alone:
		toolbar.celebrate_research()
	stack.push(_notice(node, level))


func _on_window_toggled(is_open: bool) -> void:
	if is_open:
		_unseen = 0
		toolbar.show_unseen_research(0)
		stack.dismiss(_GROUP)


func _notice(node: ResearchNodeDef, level: int) -> Notice:
	var notice: Notice = Notice.new()
	notice.group = _GROUP
	notice.icon = node.icon
	notice.heading = tr(&"RESEARCH_DONE")
	notice.title = tr(node.name_key)
	if node.max_level > 1:
		notice.detail = ResearchText.level(level, node.max_level)
	notice.text = tr(node.description_key)
	for effect: ResearchEffectDef in node.effects:
		var bonus: int = _research.bonus(effect.machine_id(), effect.kind)
		notice.add_change(tr(effect.label_key), tr(&"EFFECT_CHANGE").format({
			"from": ResearchText.effect_value(effect, bonus - effect.amount_per_level),
			"to": ResearchText.effect_value(effect, bonus)}))
	notice.on_opened = window.open.bind(node)
	return notice
