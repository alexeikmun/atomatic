extends SceneTree
## Runs every tests/test_*.gd file and exits with code 1 if anything fails:
## godot --headless --path . --script res://tests/run_tests.gd

const TEST_DIR: String = "res://tests"

var _errors: ErrorCounter = ErrorCounter.new()
var _passed: int = 0
var _failed: int = 0
var _checks: int = 0


func _initialize() -> void:
	# From then on, nodes that a test adds to the root are ready at once.
	await process_frame
	OS.add_logger(_errors)
	TranslationServer.set_locale("en")
	for file_name: String in DirAccess.get_files_at(TEST_DIR):
		if file_name.begins_with("test_") and file_name.ends_with(".gd") \
				and file_name != "test_case.gd":
			_run_file(file_name)
	print("\n%d passed, %d failed, %d checks" % [_passed, _failed, _checks])
	OS.remove_logger(_errors)
	quit(1 if _failed > 0 or _passed == 0 else 0)


func _run_file(file_name: String) -> void:
	print("\n", file_name)
	var script: GDScript = load(TEST_DIR.path_join(file_name)) as GDScript
	if script == null or not script.can_instantiate():
		_failed += 1
		print("  FAIL  could not load the file")
		return
	for method: Dictionary in script.get_script_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_"):
			_run_test(script, method_name)


func _run_test(script: GDScript, method_name: String) -> void:
	var test: TestCase = script.new() as TestCase
	var errors_before: int = _errors.count
	test.call(method_name)
	var problems: PackedStringArray = test.failures.duplicate()
	if _errors.count > errors_before:
		problems.append("raised %d error(s)" % (_errors.count - errors_before))
	if test.checks == 0:
		problems.append("checked nothing")
	_checks += test.checks
	if problems.is_empty():
		_passed += 1
		print("  pass  ", method_name)
		return
	_failed += 1
	print("  FAIL  ", method_name)
	for problem: String in problems:
		print("        ", problem)
