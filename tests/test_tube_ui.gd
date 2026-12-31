extends TestCase


func test_every_refusal_has_a_reason() -> void:
	for result: LinkNetwork.Result in LinkNetwork.Result.values():
		var text: String = TubeText.refusal(result)
		check_equal(text.is_empty(), result == LinkNetwork.Result.OK, "reason %d" % result)
		check(not text.begins_with("TUBE_"), "reason %d has text" % result)


func test_ports_say_what_they_take() -> void:
	var assembler: MachineDef = definition_of(CONFIG, ASSEMBLER)
	check_equal(TubeText.port(assembler.find_port(&"up_in")), "Input: Up quark", "one item")
	check_equal(TubeText.port(assembler.find_port(&"out")), "Output: Proton, Neutron", "two")
	var storage: MachineDef = definition_of(CONFIG, &"storage_tier_1")
	check_equal(TubeText.port(storage.find_port(&"in")), "Input: anything", "all of them")


func test_tubes_arch_above_the_machines() -> void:
	for to: Vector3 in [Vector3(4.0, 2.0, 0.0), Vector3(0.3, 2.0, 0.0), Vector3(-9.0, 1.9, 5.0)]:
		var from: Vector3 = Vector3(0.0, 2.0, 0.0)
		var curve: Curve3D = TubeShape.curve_between(from, to, 0)
		var lowest: float = INF
		var highest: float = -INF
		for point: Vector3 in curve.get_baked_points():
			lowest = minf(lowest, point.y)
			highest = maxf(highest, point.y)
		check(lowest >= minf(from.y, to.y) - 0.01, "never below its ends")
		check(highest > maxf(from.y, to.y) + 0.8, "an arch")
		check(TubeShape.build(curve).get_aabb().size.y > highest - lowest, "with a mesh around it")


## Its height must not be measured before the text knows its width.
func test_a_long_toast_stays_small() -> void:
	var toast: Toast = (load("res://scenes/ui/kit/toast.tscn") as PackedScene).instantiate() as Toast
	(Engine.get_main_loop() as SceneTree).root.add_child(toast)
	toast.show_problem(null, "Not enough room for all of these items. ".repeat(4))
	check(toast.size.y < 140.0 and toast.size.x < 560.0, "long: %s" % toast.size)
	toast.show_done(null, "Done")
	check(toast.size.y < 60.0 and toast.size.x < 160.0, "short: %s" % toast.size)
	toast.free()
