extends Node3D
## Wires the simulation, the world and the UI together.

const _DEBUG_SPEED_SCENE: String = "res://scenes/debug/debug_speed.tscn"

@onready var _ship: ShipRoom = %ShipRoom
@onready var _player: Player = %Player
@onready var _camera: FollowCamera = %FollowCamera
@onready var _pointer: WorldPointer = %WorldPointer
@onready var _ui: CanvasLayer = %UI
@onready var _hover_label: HoverLabel = %HoverLabel
@onready var _coin_counter: CoinCounter = %CoinCounter
@onready var _visits: VisitCounter = %VisitCounter
@onready var _panels: PanelLayer = %PanelLayer
@onready var _coin_shower: CoinShower = %CoinShower
@onready var _build: BuildMode = %BuildMode
@onready var _tubes: TubeMode = %TubeMode
@onready var _tube_menu: TubeMenu = %TubeMenu
@onready var _toolbar: BuildToolbar = %BuildToolbar
@onready var _research: ResearchWindow = %ResearchWindow
@onready var _research_moment: ResearchMoment = %ResearchMoment
@onready var _indicator: CraftIndicator = %CraftIndicator
@onready var _toast: Toast = %Toast
@onready var _receipt: SaleReceipt = %SaleReceipt
@onready var _goals: GoalsCard = %GoalsCard
@onready var _menu: GameMenu = %GameMenu
@onready var _marker: DestinationMarker = %DestinationMarker
@onready var _space: SpaceArea = %SpaceArea
@onready var _airlock: Airlock = %Airlock


func _ready() -> void:
	var simulation: Simulation = Game.simulation
	_camera.fit_room(simulation.grid.size_in_meters())
	_pointer.hovered_changed.connect(_hover_label.show_target)
	_pointer.target_clicked.connect(_on_target_clicked)
	_pointer.floor_clicked.connect(_on_floor_clicked)
	_coin_counter.bind(simulation.wallet)
	_visits.bind(simulation, _coin_counter)
	_visits.pressed.connect(_on_trader_pressed)
	simulation.trader.arrived.connect(_on_trader_arrived)
	simulation.trader.left.connect(_on_trader_left)
	_coin_shower.target = _coin_counter.coin_position
	_coin_shower.coin_arrived.connect(_coin_counter.bump)
	_panels.bind(simulation, _player)
	_panels.open_changed.connect(_on_panels_open_changed)
	_panels.inventory_toggled.connect(_on_inventory_toggled)
	_panels.lift_changed.connect(_on_lift_changed)
	_panels.move_requested.connect(_build.start_moving)
	_build.bind(simulation)
	_build.changed.connect(_on_build_changed)
	_build.result_changed.connect(_toolbar.show_result)
	_build.insertion_offered.connect(_toolbar.show_insertion)
	_build.refused.connect(_toolbar.show_refused)
	_tubes.bind(simulation)
	_tubes.changed.connect(_on_tubes_changed)
	_tube_menu.bind(simulation)
	_tube_menu.toggled.connect(_update_pointer.unbind(1))
	simulation.network.removal_refused.connect(_on_removal_refused)
	simulation.network.items_returned.connect(_on_tube_items_returned)
	simulation.network.strays_returned.connect(_on_strays_returned)
	_toolbar.bind(simulation, _ship.machine_scenes)
	_toolbar.offer_chosen.connect(_build.start_building)
	_toolbar.tube_chosen.connect(_tubes.start)
	_toolbar.menu_toggled.connect(_on_build_menu_toggled)
	_toolbar.research_pressed.connect(_research.toggle)
	_research.bind(simulation)
	_research.coin_source = _coin_counter.coin_position
	_research.toggled.connect(_on_research_toggled)
	_research_moment.bind(simulation)
	_indicator.bind(simulation)
	_indicator.pressed.connect(_panels.toggle_inventory)
	_space.bind(simulation)
	_space.hovered_changed.connect(_hover_label.show_target)
	_space.quarks_mined.connect(_panels.show_collected)
	simulation.space.drilling_stopped.connect(_on_drilling_stopped)
	_toolbar.space_pressed.connect(_on_space_pressed)
	_goals.bind(simulation)
	_menu.toggled.connect(_on_menu_toggled)
	_menu.new_game_requested.connect(_on_new_game_requested)
	simulation.hand.blocked.connect(_on_hand_blocked)
	simulation.hand.ran_out.connect(_on_hand_ran_out)
	_ship.machine_used.connect(_on_machine_used)
	_ship.move_requested.connect(_build.start_moving)
	_ship.show_simulation(simulation)
	_place_player(simulation)
	simulation.leftovers_collected.connect(_on_leftovers_collected)
	Game.save_problem_found.connect(_show_save_problem)
	if not Game.load_problem.is_empty():
		_show_save_problem(Game.load_problem)
	if OS.is_debug_build():
		_ui.add_child((load(_DEBUG_SPEED_SCENE) as PackedScene).instantiate())


## Esc closes whatever is open first, and only then gets here.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_menu.open()


## A machine may stand where the alien starts.
func _place_player(simulation: Simulation) -> void:
	var start: Vector2 = Vector2(_player.position.x, _player.position.z)
	var spot: Vector2 = BuildRules.nearest_free_spot(start, simulation.footprints(),
			simulation.grid, simulation.config.layout.alien_radius)
	_player.position = Vector3(spot.x, _player.position.y, spot.y)


## Stops placing and connecting.
func _put_tools_away() -> void:
	_build.cancel()
	_tubes.cancel()
	_tube_menu.close()


func _on_target_clicked(target: Interactable) -> void:
	if target is TubeTarget:
		_tube_menu.open(target as TubeTarget)
	elif target.is_remote:
		_player.stop()
		target.interact()
	else:
		_player.use(target)


func _on_floor_clicked(point: Vector3) -> void:
	_marker.show_at(_player.walk_to(point))


func _show_save_problem(text_key: StringName) -> void:
	_toast.show_problem(null, tr(text_key))


func _on_machine_used(machine: SimMachine) -> void:
	var view: MachineView = _ship.view_of(machine)
	_panels.open_machine(machine, view)
	if _panels.is_open():
		_camera.frame(view.global_position)


func _on_trader_pressed() -> void:
	if not _airlock.is_playing:
		_panels.toggle_trader()


## The research window hides the button that shows him.
func _on_trader_arrived() -> void:
	if _research.visible:
		_toast.show_done(_visits.trader_icon, tr(&"TRADER_ARRIVED"))


## The coins come from whoever sold the load.
func _on_trader_left(sale: TraderSale) -> void:
	_receipt.show_sale(sale, Game.simulation.config)
	if not sale.earned.is_zero():
		_coin_shower.burst(sale.earned, _panels.carrier.global_position + Vector3.UP)


func _on_leftovers_collected(machine: SimMachine, item_id: StringName, count: int) -> void:
	if not Game.simulation.space.is_outside:
		_panels.show_collected(Game.simulation.config.find_item(item_id), count,
				_ship.view_of(machine).outlet_position())


func _on_panels_open_changed(is_open: bool) -> void:
	_toolbar.close_menu()
	_toolbar.visible = not is_open
	if is_open:
		_put_tools_away()
		_research.close()
	else:
		_camera.stop_framing()
	_update_controls()


func _on_research_toggled(is_open: bool) -> void:
	_toolbar.show_research_open(is_open)
	_visits.is_covered = is_open
	if is_open:
		_toolbar.close_menu()
		_put_tools_away()
		_panels.close_all()
	_update_controls()


func _on_inventory_toggled(is_open: bool) -> void:
	_indicator.is_covered = is_open


## With the inventory open, the crafting bar says it.
func _on_hand_blocked() -> void:
	if not _panels.is_inventory_open():
		_toast.show_problem(null, "%s. %s" % [
				tr(&"HAND_FULL"), HandText.full_advice(Game.simulation)])


func _on_hand_ran_out(_recipe: RecipeDef, missing: Dictionary[StringName, int]) -> void:
	_toast.show_problem(null, HandText.ran_out(missing, Game.simulation.config))


## Choosing something else puts back what was being placed.
func _on_build_menu_toggled(is_open: bool) -> void:
	if is_open:
		_put_tools_away()
		_research.close()
	_update_pointer()


func _on_build_changed() -> void:
	_toolbar.show_placing(_build.offer, _build.moved_machine)
	_update_pointer()


func _on_tubes_changed() -> void:
	_toolbar.show_connecting(_tubes.is_active(), _tubes.has_first_end())
	_update_pointer()


## The tube menu says it itself.
func _on_removal_refused(_link: LinkSim) -> void:
	if not _tube_menu.is_open():
		_toast.show_problem(null, tr(&"TUBE_NO_ROOM"))


func _on_tube_items_returned(link: LinkSim, item_id: StringName, count: int) -> void:
	_panels.show_collected(Game.simulation.config.find_item(item_id), count,
			_ship.view_of(link.from).outlet_position())


## One message for all of them.
func _on_strays_returned(_splitter: SplitterSim, counts: Dictionary[StringName, int]) -> void:
	var total: int = 0
	for item_id: StringName in counts:
		total += counts[item_id]
	_toast.show_done(null, tr(&"SPLITTER_RETURNED" if total == 1 else &"SPLITTER_RETURNED_PLURAL") \
			.format({"count": total}))


func _on_space_pressed() -> void:
	if _airlock.is_playing:
		return
	_toolbar.close_menu()
	_put_tools_away()
	_research.close()
	_airlock.play(_change_place, _update_controls)
	_update_controls()


## Runs while the airlock covers everything.
func _change_place() -> void:
	var space: SpaceSim = Game.simulation.space
	if space.is_outside:
		space.go_inside()
		_space.leave()
		_camera.make_current()
	else:
		space.go_outside()
		_space.enter()
	_ship.visible = not space.is_outside
	_player.visible = not space.is_outside
	_marker.hide()
	_panels.carrier = _space.alien if space.is_outside else (_player as Node3D)
	_toolbar.show_outside(space.is_outside)


func _on_drilling_stopped(reason: SpaceSim.StopReason) -> void:
	match reason:
		SpaceSim.StopReason.EMPTY:
			_toast.show_done(null, tr(&"DRILL_EMPTY"))
		SpaceSim.StopReason.MOVED:
			_toast.show_done(null, tr(&"DRILL_MOVED"))
		SpaceSim.StopReason.INVENTORY_FULL:
			_toast.show_problem(null, tr(&"DRILL_FULL").format(
					{"advice": HandText.full_advice(Game.simulation)}))


func _on_menu_toggled(_is_open: bool) -> void:
	_update_controls()


## Everything on screen belongs to the old game, so it is all built again.
func _on_new_game_requested() -> void:
	if Game.start_new_game():
		get_tree().reload_current_scene()


## The world ignores the player while a panel or the research window is open.
func _update_controls() -> void:
	var is_free: bool = not _is_covered()
	var is_outside: bool = Game.simulation.space.is_outside
	_player.controls_enabled = is_free and not is_outside
	_camera.controls_enabled = is_free and not is_outside
	_space.controls_enabled = is_free and is_outside
	_update_pointer()


## While placing or connecting, clicks only do that. With a menu open, they only
## close it.
func _update_pointer() -> void:
	var is_free: bool = not _is_covered() and not _build.is_active() \
			and not _tubes.is_active() and not _tube_menu.is_open() \
			and not _toolbar.is_menu_open()
	_pointer.enabled = is_free and not Game.simulation.space.is_outside
	_space.pointer_enabled = is_free and Game.simulation.space.is_outside


func _is_covered() -> bool:
	return _panels.is_open() or _research.visible or _menu.visible \
			or _airlock.is_playing


func _on_lift_changed(meters: float) -> void:
	_camera.lift = meters
	_space.lift_view(meters)
