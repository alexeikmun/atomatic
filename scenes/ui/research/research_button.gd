class_name ResearchButton
extends ToolbarButton
## Opens the research window. A ring shows the progress of what is running.

const _RING_COLOR: Color = Color(0.36, 0.91, 1.0)
const _RING_BACK: Color = Color(0.11, 0.1, 0.22, 0.85)

var _research: ResearchSim

@onready var _ring: ProgressRing = %Ring


func bind(research: ResearchSim) -> void:
	_research = research


## The bright ring would vanish on the bright fill.
func set_active(is_active: bool) -> void:
	super(is_active)
	_ring.fill_color = _INK if is_active else _RING_COLOR
	_ring.back_color = Color(_INK, 0.2) if is_active else _RING_BACK
	_ring.queue_redraw()


func _process(_delta: float) -> void:
	if _research == null:
		return
	_ring.visible = _research.active != null
	_ring.progress = _research.progress()
	(_icon as FlaskIcon).is_busy = _ring.visible
