class_name ErrorCounter
extends Logger
## Counts engine and script errors, so a test that crashes cannot pass.

var count: int = 0


func _log_error(
		_function: String, _file: String, _line: int, _code: String, _rationale: String,
		_editor_notify: bool, _error_type: int, _backtraces: Array[ScriptBacktrace]
) -> void:
	count += 1
