extends GutTest
## RED CANYON: connected sectors, collision, objectives and bot traversal.

var arena: Node3D
var nav: BotNavigation


func before_all() -> void:
	arena = Maps.gameplay("red_canyon")
	add_child(arena)
	await wait_physics_frames(2)
	nav = BotNavigation.new()
	add_child(nav)
	await nav.build(arena)


func after_all() -> void:
	if is_instance_valid(arena):
		arena.queue_free()
	if is_instance_valid(nav):
		nav.queue_free()


func test_red_canyon_is_in_the_playable_map_registry() -> void:
	assert_true(Maps.PLAYABLE.has("red_canyon"))
	assert_true(ResourceLoader.exists(Maps.LIST.red_canyon.gameplay))
	assert_true(ResourceLoader.exists(Maps.LIST.red_canyon.presentation))


func test_world_has_large_connected_battlefield_and_structures() -> void:
	var boxes := RedCanyonLayout.boxes()
	assert_gt(boxes[0][2].x, 250.0, "world width must be a large battlefield")
	assert_gt(boxes[0][2].z, 200.0, "world depth must be a large battlefield")
	var structures := 0
	for b in boxes:
		if int(b[0]) == RedCanyonLayout.Kind.STRUCTURE:
			structures += 1
	assert_gte(structures, 40, "named sectors need actual explorable structures")
	assert_gte(RedCanyonLayout.rocks().size(), 10, "map needs layered natural cover")


func test_spawn_points_have_clear_capsule_space_and_ground() -> void:
	var space := arena.get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	for t: Transform3D in RedCanyonLayout.spawn_points():
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = capsule
		q.transform = Transform3D(Basis(), t.origin + Vector3.UP)
		q.collision_mask = Sim.LAYER_WORLD
		assert_eq(space.intersect_shape(q).size(), 0, "spawn %s is clear" % t.origin)
		var ray := PhysicsRayQueryParameters3D.create(t.origin + Vector3.UP * 0.5, t.origin + Vector3.DOWN, Sim.LAYER_WORLD)
		var hit := space.intersect_ray(ray)
		assert_false(hit.is_empty(), "spawn %s has ground" % t.origin)
		if not hit.is_empty():
			assert_almost_eq(hit.position.y, t.origin.y, 0.15)


func test_every_spawn_is_reachable_from_every_other() -> void:
	assert_true(nav.ready_for_queries, "bot navigation finished baking")
	var spawns := RedCanyonLayout.spawn_points()
	for a in spawns:
		for b in spawns:
			if a == b:
				continue
			var path := nav.path(a.origin, b.origin)
			assert_false(path.is_empty(), "path %s -> %s" % [a.origin, b.origin])
			if not path.is_empty():
				assert_lt(path[-1][0].distance_to(b.origin), 1.5, "path arrives at %s" % b.origin)


func test_low_mesas_are_present_in_the_baked_navigation_mesh() -> void:
	assert_true(nav.ready_for_queries, "bot navigation finished baking")
	for target in [Vector3(-38, 1.3, -28), Vector3(38, 1.3, 28)]:
		var nearest := nav.closest_point(target)
		assert_lt(nearest.distance_to(target), 0.9, "mesa top %s is navigable" % target)


func test_flag_bases_have_ground_and_headroom() -> void:
	var space := arena.get_world_3d().direct_space_state
	for p: Vector3 in RedCanyonLayout.flag_bases():
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN, Sim.LAYER_WORLD))
		assert_false(hit.is_empty(), "flag base %s has ground" % p)
		if not hit.is_empty():
			assert_almost_eq(hit.position.y, p.y, 0.05)
		var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.1, p + Vector3.UP * 2.5, Sim.LAYER_WORLD))
		assert_true(up.is_empty(), "flag base %s has headroom")
