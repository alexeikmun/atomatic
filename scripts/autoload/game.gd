extends Node
## Owns the running simulation, drives it from the frame loop and keeps it on
## disk.

## Something about saving went wrong. The text is a translation key.
signal save_problem_found(text_key: StringName)

const CONFIG: GameConfig = preload("res://data/game_config.tres")
const SAVE_PATH: String = "user://save.json"
const AUTOSAVE_SECONDS: float = 30.0
## Godot reports a leak if the game closes before its audio thread has let go of
## every sound.
const _SECONDS_TO_FALL_SILENT: float = 0.1
## Plays with another save: godot --path . -- --save=user://other.json
const _SAVE_ARGUMENT: String = "--save="

var simulation: Simulation = Simulation.new(CONFIG, randi())
## What went wrong while loading, or empty.
var load_problem: StringName = &""

var _save_file: SaveFile
var _seconds_since_save: float = 0.0
var _is_failing: bool = false


func _ready() -> void:
	# Tests and other scripts that run the tree must not touch the player's save.
	if get_tree().get_script() == null:
		get_tree().auto_accept_quit = false
		start_saving(_chosen_path())
		_give_debug_coins()


## Saves first, so nothing that happens afterwards can lose the game.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()
		_close()


func _process(delta: float) -> void:
	simulation.advance(delta)
	_seconds_since_save += delta
	if _seconds_since_save >= AUTOSAVE_SECONDS:
		save()


## Closing the window ends here too.
func _exit_tree() -> void:
	save()


## Without the scene there is nothing left that plays sounds.
func _close() -> void:
	var scene: Node = get_tree().current_scene
	if scene != null:
		scene.queue_free()
	await get_tree().create_timer(_SECONDS_TO_FALL_SILENT).timeout
	get_tree().quit()


## Continues the game in this file, if there is one, and keeps saving to it.
func start_saving(path: String) -> void:
	_save_file = SaveFile.new(path)
	var state: Dictionary = _save_file.read()
	if not state.is_empty():
		simulation = Simulation.new(CONFIG, randi())
		simulation.load_state(state)
	match _save_file.read_result:
		SaveFile.ReadResult.USED_BACKUP:
			load_problem = &"SAVE_USED_BACKUP"
		SaveFile.ReadResult.UNREADABLE:
			load_problem = &"SAVE_UNREADABLE"
		_:
			load_problem = &""


## Starts over, and keeps the old game as a copy next to the save. Whoever shows
## the simulation must show the new one. Returns false, and changes nothing, if
## the copy cannot be made.
func start_new_game() -> bool:
	if _save_file != null:
		var error: Error = _save_file.write(simulation.save_state())
		if error == OK:
			error = _save_file.keep_copy()
		if error != OK:
			push_warning("Could not keep a copy of the game: %s" % error_string(error))
			save_problem_found.emit(&"NEW_GAME_FAILED")
			return false
	simulation = Simulation.new(CONFIG, randi())
	_give_debug_coins()
	load_problem = &""
	save()
	return true


func save() -> void:
	_seconds_since_save = 0.0
	if _save_file == null:
		return
	var error: Error = _save_file.write(simulation.save_state())
	if error != OK:
		push_warning("Could not save the game: %s" % error_string(error))
	# Said once, not every time it is tried again.
	if error != OK and not _is_failing:
		save_problem_found.emit(&"SAVE_FAILED")
	_is_failing = error != OK


## Not for tests and other scripts, which count on a real new game.
func _give_debug_coins() -> void:
	if not OS.is_debug_build() or not is_inside_tree() or get_tree().get_script() != null:
		return
	var wanted: BigNumber = BigNumber.from_float(CONFIG.debug_coins)
	if not simulation.wallet.can_afford(wanted):
		simulation.wallet.earn(wanted.minus(simulation.wallet.coins))


func _chosen_path() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(_SAVE_ARGUMENT):
			return argument.trim_prefix(_SAVE_ARGUMENT)
	return SAVE_PATH
