extends TestCase
## Presses the real buttons of the research window: the price on a node and the
## one in the details.

const Look := ResearchPill.Look
const State := ResearchCard.State
const FLOW: StringName = &"quark_flow"
const STORAGE: StringName = &"quark_storage"
const CLUSTERS: StringName = &"quark_clusters"

var _window: ResearchWindow


func test_both_buttons_do_the_same() -> void:
	var states: Array[String] = []
	for is_on_node: bool in [true, false]:
		var simulation: Simulation = _open(1000.0)
		if is_on_node:
			_pill(FLOW).pressed.emit()
		else:
			_card(FLOW).pressed.emit()
			_details_button().pressed.emit()
		check_equal(simulation.research.active.id, FLOW, "on the node %s: it runs" % is_on_node)
		check_number(simulation.wallet.coins, "8.5e2", "and was paid")
		check_equal(_details().node.id, FLOW, "and is selected")
		run_seconds(simulation, 7.0)
		states.append(JSON.stringify(simulation.save_state(), "", true, true))
		_close()
	check_equal(states[0], states[1], "nothing in the game is different")


func test_double_clicks_pay_once() -> void:
	for is_on_node: bool in [true, false]:
		var simulation: Simulation = _open(1000.0)
		_card(FLOW).pressed.emit()
		var button: Button = _pill(FLOW) if is_on_node else _details_button()
		for i: int in 5:
			button.pressed.emit()
		check_number(simulation.wallet.coins, "8.5e2", "on the node %s: paid once" % is_on_node)
		check(not button.visible, "the button is gone at once")
		run_seconds(simulation, 20.0)
		check_equal(simulation.research.level_of(FLOW), 1, "one level")
		check(simulation.research.active == null, "and nothing else started")
		_close()
	var mixed: Simulation = _open(1000.0)
	_pill(FLOW).pressed.emit()
	_details_button().pressed.emit()
	check_number(mixed.wallet.coins, "8.5e2", "one click on each also pays once")
	_close()


func test_a_click_on_the_node_only_selects() -> void:
	var simulation: Simulation = _open(1000.0)
	_card(FLOW).pressed.emit()
	_card(STORAGE).pressed.emit()
	check_equal(_details().node.id, STORAGE, "selected")
	check(simulation.research.active == null, "nothing runs")
	check_number(simulation.wallet.coins, "1e3", "nothing was paid")
	_close()


func test_what_cannot_start_costs_nothing() -> void:
	var simulation: Simulation = _open(120.0)
	check_equal(_card(FLOW).tooltip_text, "Need 30 more", "coins")
	check_equal(_card(CLUSTERS).tooltip_text, "Requires Quark Flow 3", "a requirement")
	for id: StringName in [FLOW, CLUSTERS]:
		check_equal(_pill(id).look, Look.PLAIN, "%s: not inviting" % id)
		check_equal(_pill(id).mouse_default_cursor_shape, Control.CURSOR_ARROW, "%s: no hand" % id)
		_pill(id).pressed.emit()
		check(simulation.research.active == null, "%s: does not start" % id)
	check_number(simulation.wallet.coins, "1.2e2", "nothing was paid")
	_pill(STORAGE).pressed.emit()
	check_equal(_card(FLOW).tooltip_text, "Busy with Bigger Tubes", "another one runs")
	_pill(FLOW).pressed.emit()
	check_equal(simulation.research.active.id, STORAGE, "and goes on")
	check_number(simulation.wallet.coins, "2e1", "paid only for that")
	_close()


func test_states_follow_the_coins() -> void:
	var simulation: Simulation = _open(100.0)
	check_equal(_card(FLOW).state, State.TOO_EXPENSIVE, "too expensive")
	simulation.wallet.earn(BigNumber.from_float(50.0))
	_window._refresh()
	check_equal(_pill(FLOW).look, Look.READY, "now it can start")
	check_equal(_card(FLOW).tooltip_text, "", "without an excuse")
	simulation.wallet.try_spend(BigNumber.from_float(1.0))
	_window._refresh()
	check_equal(_pill(FLOW).look, Look.PLAIN, "and now it cannot")
	simulation.wallet.earn(BigNumber.from_float(1000.0))
	_window._refresh()
	_pill(FLOW).pressed.emit()
	check_equal(_card(FLOW).state, State.ACTIVE, "running")
	check_equal(_pill(STORAGE).look, Look.PLAIN, "the others know at once")
	run_seconds(simulation, 20.0)
	check_equal(_pill(STORAGE).look, Look.READY, "until it is done")
	_close()


func test_the_price_never_changes_its_size() -> void:
	_open(1000.0)
	for language: String in ["Research", "Investigar esta tecnología ahora mismo"]:
		var translation: Translation = Translation.new()
		translation.locale = "en"
		translation.add_message(&"RESEARCH_START", language)
		TranslationServer.add_translation(translation)
		for id: StringName in [FLOW, STORAGE]:
			var pill: ResearchPill = _pill(id)
			var sizes: Array[Rect2] = []
			for look: Look in [Look.READY, Look.INVITING, Look.PLAIN]:
				pill.show_price("12.5K", Color.WHITE, look)
				sizes.append(pill.get_rect())
				check(pill.get_combined_minimum_size().x <= pill.size.x, "%s: its text fits" % id)
			check(sizes[0] == sizes[1] and sizes[1] == sizes[2], "%s: the same size" % id)
			check(sizes[0].size.x <= _card(id).size.x, "%s: not wider than its node" % id)
		TranslationServer.remove_translation(translation)
	_close()


func test_hovering_previews_and_points_at_what_is_missing() -> void:
	_open(1000.0)
	_card(FLOW).pressed.emit()
	_hover(CLUSTERS, true)
	check_equal(_details().node.id, CLUSTERS, "a preview")
	check(_card(FLOW)._required.visible, "what it needs is marked")
	check(not _card(STORAGE)._required.visible, "and nothing else")
	var marked: Array[ResearchLink] = _tree()._links.filter(
			func(link: ResearchLink) -> bool: return link._is_marked)
	check(marked.size() == 1 and marked[0].node.id == CLUSTERS, "with the tube to it")
	_hover(CLUSTERS, false)
	check_equal(_details().node.id, FLOW, "back to the selected one")
	check(not _card(FLOW)._required.visible, "nothing is marked")
	_hover(STORAGE, true)
	check_equal(_pill(STORAGE).look, Look.INVITING, "it can start")
	_hover(STORAGE, false)
	check_equal(_pill(STORAGE).look, Look.READY, "as before")
	_close()


## A window with this many coins, and the research before the three nodes done.
func _open(coins: float) -> Simulation:
	var simulation: Simulation = Simulation.new(CONFIG, SEED)
	simulation.research.grant(&"quark_generator")
	simulation.wallet.earn(BigNumber.from_float(coins))
	_window = (load("res://scenes/ui/research/research_window.tscn") as PackedScene) \
			.instantiate() as ResearchWindow
	(Engine.get_main_loop() as SceneTree).root.add_child(_window)
	_window.bind(simulation)
	_window.open()
	return simulation


func _close() -> void:
	_window.free()


## As if the mouse came or left.
func _hover(id: StringName, is_over: bool) -> void:
	_card(id).is_under_mouse = is_over
	_card(id).refresh()
	_card(id).hover_changed.emit()


func _tree() -> ResearchTree:
	return _window.get_node(^"%Tree") as ResearchTree


func _card(id: StringName) -> ResearchCard:
	return _tree()._cards[id]


func _pill(id: StringName) -> ResearchPill:
	return _card(id)._pill


func _details() -> ResearchDetails:
	return _window.get_node(^"%Details") as ResearchDetails


func _details_button() -> Button:
	return _details()._button
