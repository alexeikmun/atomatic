class_name SaveFile
extends RefCounted
## Keeps a game on disk. The previous save stays as a backup, so a crash or a
## full disk in the middle of writing cannot lose both.

enum ReadResult {
	OK,
	NO_SAVE,
	USED_BACKUP,  ## The last save was missing or damaged.
	UNREADABLE,  ## There were files, but none could be used.
}

## Raise it when old saves need to be converted.
const VERSION: int = 1

## What the last read() found.
var read_result: ReadResult = ReadResult.NO_SAVE

var _path: String
var _backup_path: String
var _temporary_path: String


func _init(path: String) -> void:
	_path = path
	_backup_path = path + ".backup"
	_temporary_path = path + ".tmp"


## The files change places only after the new one is complete.
func write(state: Dictionary) -> Error:
	var file: FileAccess = FileAccess.open(_temporary_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var is_stored: bool = file.store_string(
			JSON.stringify({"version": VERSION, "state": state}, "", true, true))
	file.close()
	if not is_stored:
		return ERR_FILE_CANT_WRITE
	if FileAccess.file_exists(_path):
		var error: Error = DirAccess.rename_absolute(_path, _backup_path)
		if error != OK:
			return error
	return DirAccess.rename_absolute(_temporary_path, _path)


## Returns the last state that can be read, or an empty dictionary. Files that
## cannot be read are renamed, so that saving again does not destroy them.
func read() -> Dictionary:
	var has_files: bool = FileAccess.file_exists(_path) or FileAccess.file_exists(_backup_path)
	var state: Dictionary = _read_or_set_aside(_path)
	if not state.is_empty():
		read_result = ReadResult.OK
		return state
	state = _read_or_set_aside(_backup_path)
	if not state.is_empty():
		read_result = ReadResult.USED_BACKUP
	else:
		read_result = ReadResult.UNREADABLE if has_files else ReadResult.NO_SAVE
	return state


## Keeps a dated copy next to the save, which nothing here ever changes. To play
## it again, give it the name of the save. Returns an error if there is no save.
func keep_copy() -> Error:
	if not FileAccess.file_exists(_path):
		return ERR_FILE_NOT_FOUND
	var stamp: String = Time.get_datetime_string_from_system().replace("T", "_").replace(":", "-")
	var base: String = "%s_%s" % [_path.get_basename(), stamp]
	var copy: String = "%s.%s" % [base, _path.get_extension()]
	var number: int = 2
	while FileAccess.file_exists(copy):
		copy = "%s_%d.%s" % [base, number, _path.get_extension()]
		number += 1
	return DirAccess.copy_absolute(_path, copy)


func _read_or_set_aside(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		var version: int = SaveReader.get_int(json.data, "version")
		var state: Dictionary = SaveReader.get_dictionary(json.data, "state")
		if version >= 1 and version <= VERSION and not state.is_empty():
			return state
	DirAccess.rename_absolute(path, "%s.%d.unreadable" % [path, Time.get_unix_time_from_system()])
	return {}
