class_name ResearchTree
extends Control
## The nodes of one tab and the tubes between them.

signal node_chosen(node: ResearchNodeDef)
## Its price was clicked.
signal start_requested(node: ResearchNodeDef)
## The mouse is over another node now. Null if it is over none.
signal node_hovered(node: ResearchNodeDef)

## Distance from one column or row to the next.
const _STEP: Vector2 = Vector2(300.0, 176.0)
## Tubes that leave the same node start this far apart.
const _PORT_GAP: float = 30.0
## Free space around all the nodes.
const _MARGIN: float = 14.0
const _SMALLEST: float = 0.6

@export var card_scene: PackedScene
@export var link_scene: PackedScene

var _research: ResearchSim
var _cards: Dictionary[StringName, ResearchCard] = {}
var _links: Array[ResearchLink] = []

@onready var _board: Control = %Board


func _ready() -> void:
	resized.connect(_center)


func bind(research: ResearchSim) -> void:
	_research = research


func show_tab(tab: ResearchTabDef) -> void:
	for child: Node in _board.get_children():
		_board.remove_child(child)
		child.queue_free()
	_cards.clear()
	_links.clear()
	var nodes: Array[ResearchNodeDef] = _research.tree.nodes_in(tab.id)
	for node: ResearchNodeDef in nodes:
		_add_card(node)
	for node: ResearchNodeDef in nodes:
		for requirement: ResearchRequirement in node.requirements:
			_add_link(requirement, node)
	_center()


func select(node: ResearchNodeDef) -> void:
	for card: ResearchCard in _cards.values():
		card.set_selected(card.node == node)


func refresh(is_animated: bool) -> void:
	for card: ResearchCard in _cards.values():
		card.refresh()
	for link: ResearchLink in _links:
		link.show_met(_research.is_met(link.requirement), is_animated)


## Where the price of a node is on the screen.
func price_position(node: ResearchNodeDef) -> Vector2:
	return _cards[node.id].price_position()


## The coins for it arrived.
func receive(node: ResearchNodeDef) -> void:
	if _cards.has(node.id):
		_cards[node.id].receive()


func refuse(node: ResearchNodeDef) -> void:
	_cards[node.id].refuse()


## Light runs from a finished node through its tubes. False if it is not in this
## tab.
func celebrate(node: ResearchNodeDef) -> bool:
	if not _cards.has(node.id):
		return false
	_cards[node.id].celebrate()
	for link: ResearchLink in _links:
		if link.requirement.node_id == node.id:
			link.pulse()
	return true


func _add_card(node: ResearchNodeDef) -> void:
	var card: ResearchCard = card_scene.instantiate() as ResearchCard
	_board.add_child(card)
	card.position = node.position * _STEP
	card.size = card.custom_minimum_size
	card.show_node(node, _research)
	card.pressed.connect(node_chosen.emit.bind(node))
	card.start_requested.connect(start_requested.emit.bind(node))
	card.hover_changed.connect(_on_hover_changed)
	_cards[node.id] = card


func _add_link(requirement: ResearchRequirement, node: ResearchNodeDef) -> void:
	var from: Rect2 = _cards[requirement.node_id].get_rect()
	var to: Rect2 = _cards[node.id].get_rect()
	# Its place among the tubes that leave the same node, from top to bottom.
	var starts: Array[ResearchNodeDef] = _research.tree.nodes.filter(
			func(other: ResearchNodeDef) -> bool:
				return other.requirements.any(func(needed: ResearchRequirement) -> bool:
					return needed.node_id == requirement.node_id))
	starts.sort_custom(func(a: ResearchNodeDef, b: ResearchNodeDef) -> bool:
		return a.position.y < b.position.y)
	var port: float = (starts.find(node) - (starts.size() - 1) * 0.5) * _PORT_GAP
	var link: ResearchLink = link_scene.instantiate() as ResearchLink
	_board.add_child(link)
	# Under the cards.
	_board.move_child(link, 0)
	link.node = node
	link.setup(requirement, Vector2(from.end.x, from.get_center().y + port),
			Vector2(to.position.x, to.get_center().y), not node.is_known)
	_links.append(link)


func _on_hover_changed() -> void:
	var hovered: ResearchNodeDef = null
	for card: ResearchCard in _cards.values():
		if card.is_under_mouse:
			hovered = card.node
	_mark_missing(hovered)
	node_hovered.emit(hovered)


## Highlights what a node still needs, and the way there.
func _mark_missing(node: ResearchNodeDef) -> void:
	var missing: Array[ResearchRequirement] = []
	if node != null and node.is_known:
		missing = _research.missing_requirements(node)
	for card: ResearchCard in _cards.values():
		card.set_required(missing.any(func(needed: ResearchRequirement) -> bool:
				return needed.node_id == card.node.id))
	for link: ResearchLink in _links:
		link.set_marked(link.node == node and missing.has(link.requirement))


## In the middle, and smaller if it does not fit.
func _center() -> void:
	if _cards.is_empty():
		return
	var area: Rect2 = (_cards.values()[0] as Control).get_rect()
	for card: ResearchCard in _cards.values():
		area = area.merge(card.get_rect())
	var room: Vector2 = (size - Vector2.ONE * _MARGIN * 2.0) / area.size
	_board.scale = Vector2.ONE * clampf(minf(room.x, room.y), _SMALLEST, 1.0)
	_board.position = (size * 0.5 - area.get_center() * _board.scale).round()
