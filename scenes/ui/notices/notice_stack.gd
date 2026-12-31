class_name NoticeStack
extends Control
## A column of cards at the edge of the screen, the newest at the top. It keeps
## away from every visible control in the group "keep_clear". Cards without a
## place wait for one, and their time only runs while they can be read.

const _KEEP_CLEAR: StringName = &"keep_clear"
## To the edge of the screen, and between a card and anything else.
const _MARGIN: float = 14.0
const _GAP: float = 10.0
## Weights per second for the smooth movement.
const _MOVE_SPEED: float = 13.0
## Closer than this, a card has arrived.
const _ARRIVED: float = 3.0
## Between two cards that come in, so they can be told apart.
const _ENTER_SECONDS: float = 0.14
## Texts need this many frames to find their height.
const _LAYOUT_FRAMES: int = 2
## The stack only stays at a side where this many cards fit.
const _WANTED_CARDS: int = 2

@export var card_scene: PackedScene

var _settings: NoticeDef
## From top to bottom.
var _shown: Array[NoticeCard] = []
## The next one to come in is the first.
var _waiting: Array[NoticeCard] = []
var _leaving: Array[NoticeCard] = []
var _side: FreeSpot.Edge = FreeSpot.Edge.RIGHT
var _area: Rect2
var _until_next: float = 0.0


func setup(settings: NoticeDef) -> void:
	_settings = settings


func push(notice: Notice) -> void:
	var card: NoticeCard = card_scene.instantiate() as NoticeCard
	add_child(card)
	card.show_notice(notice)
	card.position = Vector2(size.x + _MARGIN, 0.0)
	card.opened.connect(_open.bind(notice))
	card.closed.connect(_close.bind(notice))
	_waiting.append(card)


## Takes away every card of a group, for when the player has seen it elsewhere.
func dismiss(group: StringName) -> void:
	for cards: Array[NoticeCard] in [_shown, _waiting]:
		for card: NoticeCard in cards.duplicate():
			if card.notice.group == group:
				_remove(card)


func _process(delta: float) -> void:
	if _shown.is_empty() and _waiting.is_empty() and _leaving.is_empty():
		_side = FreeSpot.Edge.RIGHT
		return
	for card: NoticeCard in _waiting:
		card.frames += 1
	_find_area()
	_send_back_what_does_not_fit()
	_until_next -= delta
	if _can_enter():
		_enter()
	_run_time(delta)
	_move(1.0 - exp(-_MOVE_SPEED * delta))


func _find_area() -> void:
	var taken: Array[Rect2] = []
	for node: Node in get_tree().get_nodes_in_group(_KEEP_CLEAR):
		var control: Control = node as Control
		if control != null and control.is_visible_in_tree():
			taken.append(control.get_global_rect())
	var cards: Array[NoticeCard] = _shown + _waiting
	var needed: float = 0.0
	for i: int in mini(cards.size(), _WANTED_CARDS):
		needed += cards[i].size.y + (_GAP if i > 0 else 0.0)
	var width: float = cards[0].size.x if not cards.is_empty() else _area.size.x
	var spot: FreeSpot = FreeSpot.find(
			get_viewport_rect().grow(-_MARGIN), taken, width, needed, _GAP, _side)
	_area = spot.area
	if spot.side != _side:
		_side = spot.side
		# They come in again from the other edge, not across the screen.
		for card: NoticeCard in _shown:
			card.position.x = _hidden_x(card)


func _send_back_what_does_not_fit() -> void:
	while _shown.size() > FreeSpot.fitting(
			_heights(_shown), _area.size.y, _GAP, _settings.max_visible):
		var card: NoticeCard = _shown.pop_back()
		card.position.x = _hidden_x(card)
		_waiting.push_front(card)


func _can_enter() -> bool:
	if _waiting.is_empty() or _until_next > 0.0 or _waiting[0].frames < _LAYOUT_FRAMES:
		return false
	var cards: Array[NoticeCard] = [_waiting[0]]
	cards.append_array(_shown)
	return FreeSpot.fitting(_heights(cards), _area.size.y, _GAP, _settings.max_visible) == cards.size()


func _enter() -> void:
	var card: NoticeCard = _waiting.pop_front()
	card.reset_size()
	card.position = Vector2(_hidden_x(card), _area.position.y)
	_shown.push_front(card)
	_until_next = _ENTER_SECONDS


## Looking at one of them stops the time of all.
func _run_time(delta: float) -> void:
	if _shown.any(func(card: NoticeCard) -> bool: return card.is_under_mouse()):
		return
	for card: NoticeCard in _shown.duplicate():
		if absf(card.position.x - _area.position.x) < _ARRIVED and card.advance(delta, _settings.seconds):
			_remove(card)


func _move(weight: float) -> void:
	var y: float = _area.position.y
	for card: NoticeCard in _shown:
		card.position = card.position.lerp(Vector2(_area.position.x, y), weight)
		y += card.size.y + _GAP
	for card: NoticeCard in _leaving.duplicate():
		card.position.x = lerpf(card.position.x, _hidden_x(card), weight)
		if absf(card.position.x - _hidden_x(card)) < _ARRIVED:
			_leaving.erase(card)
			card.queue_free()


func _remove(card: NoticeCard) -> void:
	_waiting.erase(card)
	if _shown.has(card):
		_shown.erase(card)
		_leaving.append(card)
		card.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	else:
		card.queue_free()


func _open(notice: Notice) -> void:
	_close(notice)
	if notice.on_opened.is_valid():
		notice.on_opened.call()


func _close(notice: Notice) -> void:
	for card: NoticeCard in _shown.duplicate():
		if card.notice == notice:
			_remove(card)


## Just outside the edge that the stack is at.
func _hidden_x(card: NoticeCard) -> float:
	return size.x + _MARGIN if _side == FreeSpot.Edge.RIGHT else -card.size.x - _MARGIN


func _heights(cards: Array[NoticeCard]) -> Array[float]:
	var heights: Array[float] = []
	for card: NoticeCard in cards:
		heights.append(card.size.y)
	return heights
