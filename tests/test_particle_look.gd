extends TestCase


func test_each_particle_has_one_shared_look() -> void:
	for item: ItemDef in CONFIG.items:
		var look: ParticleLook = ParticleLook.of(item)
		check(look == ParticleLook.of(item), "%s is made once" % item.id)
		check(look.body_mesh != null and look.body_material.shader != null, "%s has a body" % item.id)
		check_equal(look.bubble_material != null, not item.parts.is_empty(),
				"%s: only what is made of others has a bubble" % item.id)


func test_the_parts_stay_inside_the_bubble() -> void:
	var look: ParticleLook = ParticleLook.of(CONFIG.find_item(&"proton"))
	var points: PackedVector3Array = look.body_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for point: Vector3 in points:
		if point.length() > 1.0:
			check(false, "%s is outside" % point)
			return
	check(points.size() > 100, "there are balls")
