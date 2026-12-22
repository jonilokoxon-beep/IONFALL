extends GutTest
## Map 4, RED CANYON: the layout is sound (spawns, flags, pickups stand on
## free ground), bots can reach every point that matters (including the
## raised mesa and plateaus), the map stays inside its budget, and the
## presentation builds from the same layout.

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
	arena.queue_free()
	nav.queue_free()


func _capsule_clear_at(p: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule
	q.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
	q.collision_mask = Sim.LAYER_WORLD
	return arena.get_world_3d().direct_space_state.intersect_shape(q).is_empty()


func test_the_map_is_large() -> void:
	assert_gte(2.0 * RedCanyonLayout.HALF_X * 2.0 * RedCanyonLayout.HALF_Z, 20000.0, "at least 20,000 square metres of play space")


func test_collision_budget() -> void:
	# Server and Android friendly: a few hundred boxes at most.
	assert_lt(RedCanyonLayout.boxes().size(), 250)
	assert_lt(RedCanyonLayout.decor().size(), 80)


func test_there_are_enough_spawns_per_team_half() -> void:
	var west := 0
	var east := 0
	for t: Transform3D in RedCanyonLayout.spawn_points():
		if t.origin.x < 0.0:
			west += 1
		else:
			east += 1
	assert_eq(west, east, "mirrored")
	assert_gte(west, 8)


func test_spawns_stand_on_free_ground() -> void:
	var space := arena.get_world_3d().direct_space_state
	for t: Transform3D in RedCanyonLayout.spawn_points():
		assert_true(_capsule_clear_at(t.origin), "spawn %s is clear" % t.origin)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(t.origin + Vector3.UP * 0.5, t.origin + Vector3.DOWN, Sim.LAYER_WORLD))
		assert_false(hit.is_empty(), "spawn %s has ground" % t.origin)
		if not hit.is_empty():
			assert_almost_eq(hit.position.y, t.origin.y, 0.15)


func test_every_spawn_reaches_every_other() -> void:
	var spawns := RedCanyonLayout.spawn_points()
	for a in spawns:
		for b in spawns:
			if a == b:
				continue
			var path := nav.path(a.origin, b.origin)
			assert_false(path.is_empty(), "path %s -> %s" % [a.origin, b.origin])
			if not path.is_empty():
				assert_lt(path[-1][0].distance_to(b.origin), 1.5, "path %s -> %s arrives" % [a.origin, b.origin])


func test_bots_reach_the_flags_and_every_pickup() -> void:
	var start := Vector3(-70, 0.1, 5)
	var targets: Array[Vector3] = []
	targets.assign(RedCanyonLayout.flag_bases())
	for spot: Dictionary in RedCanyonLayout.pickup_spots():
		targets.append(spot.position)
	for target in targets:
		var path := nav.path(start, target)
		assert_false(path.is_empty(), "path to %s" % target)
		if not path.is_empty():
			assert_lt(path[-1][0].distance_to(target), 1.5, "arrives at %s" % target)


func test_mesa_plateaus_and_roofs_are_reachable() -> void:
	var tops: Array[Vector3] = [
		Vector3(0, RedCanyonLayout.MESA_TOP, 0),
		Vector3(40, RedCanyonLayout.PLATEAU_TOP, 0), Vector3(-40, RedCanyonLayout.PLATEAU_TOP, 0),
		Vector3(90, RedCanyonLayout.BARRACKS_TOP, 17), Vector3(-90, RedCanyonLayout.BARRACKS_TOP, -17),
	]
	for target in tops:
		var path := nav.path(Vector3(0, 0.1, 40), target)
		assert_false(path.is_empty(), "path to %s" % target)
		if not path.is_empty():
			assert_almost_eq(path[-1][0].y, target.y + 0.4, 0.8, "arrives on top at %s" % target)


func test_flag_bases_stand_on_free_ground() -> void:
	var space := arena.get_world_3d().direct_space_state
	for p: Vector3 in RedCanyonLayout.flag_bases():
		assert_true(_capsule_clear_at(p), "room to stand on base %s" % p)
		var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.1, p + Vector3.UP * 2.5, Sim.LAYER_WORLD))
		assert_true(up.is_empty(), "flag base %s has headroom" % p)


func test_the_layout_is_mirrored_for_the_teams() -> void:
	var a: Array = RedCanyonLayout.flag_bases()
	assert_almost_eq((a[0] as Vector3).x, -(a[1] as Vector3).x, 0.01)
	var west := 0
	var east := 0
	for spot: Dictionary in RedCanyonLayout.pickup_spots():
		if (spot.position as Vector3).x < -1.0:
			west += 1
		elif (spot.position as Vector3).x > 1.0:
			east += 1
	assert_eq(west, east, "pickups mirrored")


func test_nothing_leaves_the_play_space_sideways() -> void:
	# A ray from the middle of each fort to beyond the cliffs must hit rock.
	var space := arena.get_world_3d().direct_space_state
	for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var from := Vector3(0, 8.0, 0) + dir * 5.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 200.0, Sim.LAYER_WORLD))
		assert_false(hit.is_empty(), "boundary %s" % dir)


func test_presentation_builds_merged_meshes_without_collision() -> void:
	var p := Maps.presentation("red_canyon")
	add_child(p)
	var meshes: Array = []
	for c in p.get_children():  # merged terrain only; kit props live under "Props"
		if c is MeshInstance3D:
			meshes.append(c)
	assert_gt(meshes.size(), 0)
	assert_lt(meshes.size(), 20, "geometry is merged into a handful of draw calls")
	assert_not_null(p.get_node_or_null("Props"), "kit props are placed")
	assert_gt(p.get_node("Props").get_child_count(), 20)
	assert_eq(p.find_children("*", "CollisionObject3D", true, false).size(), 0)
	assert_eq(p.find_children("*", "DirectionalLight3D", true, false).size(), 1)
	assert_eq(p.find_children("*", "WorldEnvironment", true, false).size(), 1)
	p.queue_free()
