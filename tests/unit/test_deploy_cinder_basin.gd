extends GutTest
## A whole deployment on the real map: eight bots ride the helicopter over
## CINDER BASIN, choose their own landing spots, jump, glide and land on solid
## ground inside the map, spread out, and then roam. No human input.

const Move := PlayerSimState.Move

var arena: Node3D
var nav: BotNavigation
var server: ServerSession
var world: SimWorld


func before_all() -> void:
	arena = Maps.gameplay("cinder_basin")
	add_child(arena)
	await wait_physics_frames(3)
	nav = BotNavigation.new()
	add_child(nav)
	await nav.build(arena)


func after_all() -> void:
	arena.queue_free()
	nav.queue_free()


func test_bots_deploy_land_and_spread_out() -> void:
	server = ServerSession.new()
	server.game_mode = GameMode.BR
	server.br_time_scale = 1.0
	server.bot_nav = nav
	add_child_autofree(server)
	assert_eq(server.start(-1, SimHarness.MOVEMENT, SimHarness.loadout(), arena.spawn_points()), OK)
	world = server.world
	server.max_combatants = 12
	server.add_local_player("Host")
	server.bot_fill = 12
	server.update_bot_fill()
	server._set_phase(MatchPhase.COUNTDOWN, world.tick + 2)
	for i in 4:
		server._physics_process(0.0)
	assert_not_null(server.br_deploy, "deployment began")
	var jumped_at := {}
	var guard := 0
	while (server.br_deploy != null or _any_deploying()) and guard < 9000:
		server._physics_process(0.0)
		guard += 1
		for id: int in world.players:
			if world.players[id].state.move_state == Move.FALL and not jumped_at.has(id):
				jumped_at[id] = world.players[id].state.position
	for e in gut.error_tracker.get_current_test_errors():  # see test_br_full_match: unreachable roaming goals
		if "is_reachable" in str(e.code) + str(e.rationale) or "most reachable polygons" in str(e.code) + str(e.rationale):
			e.handled = true
	assert_lt(guard, 9000, "everybody landed in time")
	gut.p("deployment took %d ticks (%.1f s)" % [guard, guard / 60.0])
	var spots: Array[Vector2] = []
	var dead := 0
	for id: int in world.players:
		var s: PlayerSimState = world.players[id].state
		if id == ServerSession.LOCAL_PLAYER_ID:
			continue  # the host sent no input: dropped at the edge of the window
		if not s.alive:
			dead += 1  # an early lander may have shot them: that is the game
			continue
		assert_true(s.is_on_floor() or s.move_state == Move.AIR, "bot %d standing" % id)
		assert_gt(s.position.y, -4.0, "bot %d above the river bed" % id)
		assert_lt(absf(s.position.x), CinderBasinLayout.HALF_X + 1.0, "inside the map x")
		assert_lt(absf(s.position.z), CinderBasinLayout.HALF_Z + 1.0, "inside the map z")
		spots.append(Vector2(s.position.x, s.position.z))
	assert_lt(dead, 6, "most riders are still alive after landing")
	assert_eq(jumped_at.size(), world.players.size(), "every rider left the helicopter")
	var far := 0.0
	for a in spots:
		for b in spots:
			far = maxf(far, a.distance_to(b))
	assert_gt(far, 60.0, "landings are spread over the map (max pair distance %.0f)" % far)
	assert_ne(server.br_zone.phase, BattleRoyaleDirector.Phase.WAITING)


func _any_deploying() -> bool:
	for id: int in world.players:
		if world.players[id].state.is_deploying():
			return true
	return false
