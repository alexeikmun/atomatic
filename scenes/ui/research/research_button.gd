class_name ResearchButton
extends ToolbarButton
## Opens the research window. While something is researched, it shows its icon
## instead of the flask, in a ring with the progress. A badge tells how many were
## finished since the player last looked.

const _RING_COLOR: Color = Color(0.36, 0.91, 1.0)
const _RING_BACK: Color = Color(0.11, 0.1, 0.22, 0.85)

var _research: ResearchSim
## What the icon stands for now. Null for the flask.
var _shown: ResearchNodeDef
## It finished while the toolbar was hidden.
var _is_celebration_due: bool = false

@onready var _ring: ProgressRing = %Ring
@onready var _flask: Texture2D = _icon.texture
@onready var _glow: GlowPulse = %Glow
@onready var _badge: Control = %Badge
@onready var _unseen: Label = %Unseen


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _is_celebration_due and is_visible_in_tree():
		celebrate()


func bind(research: ResearchSim) -> void:
	_research = research


func celebrate() -> void:
	_is_celebration_due = not is_visible_in_tree()
	if _is_celebration_due:
		return
	UiMotion.bounce(self)
	_glow.pulse()
	(_icon as FlaskIcon).burst()


## 0 when all were seen.
func show_unseen(count: int) -> void:
	_badge.visible = count > 0
	_unseen.text = str(count)
	if count > 0:
		UiMotion.bump(_badge)
	else:
		_is_celebration_due = false


## The bright ring would vanish on the bright fill.
func set_active(is_active: bool) -> void:
	super(is_active)
	_update_icon_color()
	_ring.fill_color = _INK if is_active else _RING_COLOR
	_ring.back_color = Color(_INK, 0.2) if is_active else _RING_BACK
	_ring.queue_redraw()


func _process(_delta: float) -> void:
	if _research == null:
		return
	_ring.visible = _research.active != null
	_ring.progress = _research.progress()
	if _shown != _research.active:
		_show(_research.active)


func _show(node: ResearchNodeDef) -> void:
	_shown = node
	_icon.texture = _flask if node == null else node.icon
	(_icon as FlaskIcon).is_bubbling = node == null
	_update_icon_color()


## Only the flask is still clear in a single dark color.
func _update_icon_color() -> void:
	_icon.self_modulate = _INK if button_pressed and _shown == null else Color.WHITE
