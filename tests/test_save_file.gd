extends TestCase

const _FOLDER: String = "user://test_saves"
const _PATH: String = "user://test_saves/save.json"
const _STATE: Dictionary = {"tick": 7, "rng_state": "-9007199254740993"}


func test_nothing_saved_yet() -> void:
	_start()
	var file: SaveFile = SaveFile.new(_PATH)
	check(file.read().is_empty(), "no state")
	check_equal(file.read_result, SaveFile.ReadResult.NO_SAVE, "result")
	_clear()


func test_writes_and_reads() -> void:
	_start()
	var file: SaveFile = SaveFile.new(_PATH)
	for tick: int in [1, 2, 3]:
		check_equal(file.write({"tick": tick}), OK, "write %d" % tick)
	check_equal(SaveReader.get_int(file.read(), "tick"), 3, "newest state")
	check_equal(file.read_result, SaveFile.ReadResult.OK, "result")
	check_equal(_files(), PackedStringArray(["save.json", "save.json.backup"]), "files")
	check_equal(file.write(_STATE), OK, "write text")
	check_equal(SaveReader.get_text(file.read(), "rng_state"), _STATE["rng_state"], "big numbers")
	_clear()


func test_damaged_saves_fall_back_to_the_backup() -> void:
	for damage: String in ["", "{\"version\": 1, \"state\": {\"tick\"", "[]", "7",
			"{\"version\": 1}", "{\"version\": 99, \"state\": {\"tick\": 5}}"]:
		_start()
		var file: SaveFile = SaveFile.new(_PATH)
		file.write({"tick": 1})
		file.write({"tick": 2})
		_overwrite(_PATH, damage)
		check_equal(SaveReader.get_int(file.read(), "tick"), 1, "older state after '%s'" % damage)
		check_equal(file.read_result, SaveFile.ReadResult.USED_BACKUP, "result")
		check_equal(file.write({"tick": 3}), OK, "saves again")
		check_equal(SaveReader.get_int(file.read(), "tick"), 3, "and reads it")
		check(_has_kept(damage), "the damaged file is kept")
	_clear()


func test_a_crash_between_the_two_renames_loses_nothing() -> void:
	_start()
	var file: SaveFile = SaveFile.new(_PATH)
	file.write({"tick": 1})
	DirAccess.rename_absolute(_PATH, _PATH + ".backup")
	check_equal(SaveReader.get_int(file.read(), "tick"), 1, "state")
	_clear()


func test_two_damaged_files_start_a_new_game() -> void:
	_start()
	var file: SaveFile = SaveFile.new(_PATH)
	file.write({"tick": 1})
	file.write({"tick": 2})
	_overwrite(_PATH, "x")
	_overwrite(_PATH + ".backup", "y")
	check(file.read().is_empty(), "no state")
	check_equal(file.read_result, SaveFile.ReadResult.UNREADABLE, "result")
	check(_has_kept("x") and _has_kept("y"), "both files are kept")
	_clear()


func test_failing_to_write_is_reported() -> void:
	var file: SaveFile = SaveFile.new("user://no_such_folder/save.json")
	check(file.write(_STATE) != OK, "error")


func test_a_whole_game_survives_the_disk() -> void:
	_start()
	var original: Simulation = new_simulation()
	learn(original, &"quark_flow", 2)
	run_seconds(original, 12.35)
	original.take_all(generator_of(original))
	var file: SaveFile = SaveFile.new(_PATH)
	file.write(original.save_state())
	var restored: Simulation = Simulation.new(CONFIG, SEED + 1)
	restored.load_state(file.read())
	run_seconds(original, 20.0)
	run_seconds(restored, 20.0)
	check_equal(JSON.stringify(restored.save_state()), JSON.stringify(original.save_state()),
			"same game, same future")
	_clear()


func test_a_new_game_keeps_the_old_one() -> void:
	_start()
	var game: Node = (load("res://scripts/autoload/game.gd") as GDScript).new()
	game.start_saving(_PATH)
	game.simulation.wallet.earn(BigNumber.from_float(77.0))
	var old: String = _as_read(game.simulation.save_state())
	check(game.start_new_game(), "starts")
	var copies: Array = Array(_files()).filter(func(name: String) -> bool:
		return name.begins_with("save_") and name.ends_with(".json"))
	check_equal(copies.size(), 1, "one copy")
	check_equal(JSON.stringify(SaveFile.new(_FOLDER.path_join(copies[0])).read()), old, "the copy is the old game")
	check_equal(JSON.stringify(SaveFile.new(_PATH).read()),
			_as_read(game.simulation.save_state()), "the save is the new game")
	check(game.simulation.wallet.coins.is_equal(BigNumber.from_float(CONFIG.starting_coins)),
			"starting coins")
	check(game.start_new_game(), "starts again")
	game.save()
	game.save()
	check_equal(_files().size(), 4, "each new game keeps its own copy")
	check_equal(JSON.stringify(SaveFile.new(_FOLDER.path_join(copies[0])).read()), old, "and never changes it")
	game.free()
	_clear()


func test_no_new_game_without_a_copy() -> void:
	_start()
	var file: SaveFile = SaveFile.new(_PATH)
	check(file.keep_copy() != OK, "nothing to copy is an error")
	check(_files().is_empty(), "and leaves nothing behind")
	_clear()


## JSON has no whole numbers, so a state looks different after reading it.
func _as_read(state: Dictionary) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(state, "", true, true)))


func _files() -> PackedStringArray:
	if not DirAccess.dir_exists_absolute(_FOLDER):
		return []
	return DirAccess.get_files_at(_FOLDER)


func _has_kept(text: String) -> bool:
	for name: String in _files():
		if name.ends_with(".unreadable") \
				and FileAccess.get_file_as_string(_FOLDER.path_join(name)) == text:
			return true
	return false


func _overwrite(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Begins with an empty folder.
func _start() -> void:
	_clear()
	DirAccess.make_dir_recursive_absolute(_FOLDER)


func _clear() -> void:
	for name: String in _files():
		DirAccess.remove_absolute(_FOLDER.path_join(name))
	DirAccess.remove_absolute(_FOLDER)
