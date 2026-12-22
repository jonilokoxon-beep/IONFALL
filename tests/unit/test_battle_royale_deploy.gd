extends GutTest
## Battle royale deployment: everyone rides the helicopter, may jump inside the
## play area, falls, opens the canopy, lands and gets control; riders who never
## jump are ejected at the end of the route; bots deploy on their own; the zone
## starts once the helicopter is empty.

const Move := PlayerSimState.Move

var server: ServerSession
var world: SimWorld


func before_each() -> void:
	add_child_autofree(SimHarness.make_arena())
	await wait_physics_frames(2)
	server = ServerSession.new()
	server.game_mode = GameMode.BR
	server.br_time_scale = 0.02
	add_child_autofree(server)
	assert_eq(server.start(-1, SimHarness.MOVEMENT, SimHarness.loadout(), TestArenaLayout.spawn_points()), OK)
	world = server.world
	server.max_combatants = 8
	server.add_local_player("Host")
	server.bot_fill = 4
	server.update_bot_fill()


func _tick(n: int = 1) -> void:
	for i in n:
		server._physics_process(0.0)


func _begin() -> void:
	server._set_phase(MatchPhase.COUNTDOWN, world.tick + 2)
	_tick(4)


func _host() -> SimPlayer:
	return world.players[ServerSession.LOCAL_PLAYER_ID]


func _jump_command() -> PlayerCommand:
	var c := PlayerCommand.new()
	c.tick = world.tick
	c.presses = PackedByteArray([0, 0, 0, 0, 0, 0, 0])
	c.presses[PlayerCommand.Action.JUMP] = 1
	return c


func test_everyone_starts_in_the_helicopter() -> void:
	_begin()
	assert_not_null(server.br_deploy)
	assert_eq(server.br_roster.state, BattleRoyaleRoster.State.ACTIVE)
	for id: int in world.players:
		var s: PlayerSimState = world.players[id].state
		assert_eq(s.move_state, Move.TRANSPORT, "player %d rides" % id)
		assert_almost_eq(s.position.y, BattleRoyaleDeployment.ALTITUDE - BattleRoyaleDeployment.CABIN_DROP, 0.01)
	assert_eq(server.br_zone.phase, BattleRoyaleDirector.Phase.WAITING, "the zone waits for the landing")
	var before := _host().state.position
	_tick(60)
	assert_gt(_host().state.position.distance_to(before), 10.0, "the helicopter flies")
	assert_eq(_host().state.move_state, Move.TRANSPORT)


func test_route_is_seeded_and_on_the_wire() -> void:
	_begin()
	var z := server.zone_snapshot()
	assert_false(z.heli.is_empty())
	var again := BattleRoyaleDeployment.from_dict(z.heli)
	assert_eq(again.start_tick, server.br_deploy.start_tick)
	assert_almost_eq(again.position_at(server.br_deploy.start_tick + 100).x, server.br_deploy.position_at(server.br_deploy.start_tick + 100).x, 0.001)
	var snap := Snapshot.new()
	snap.zone = z
	var back := Snapshot.decode(snap.encode({}, []), {})
	assert_not_null(back)
	assert_eq(back.zone.heli.t1, z.heli.t1)
	assert_almost_eq(back.zone.heli.fx, z.heli.fx, 0.001)


func test_host_jumps_falls_glides_and_lands() -> void:
	_begin()
	var guard := 0
	while not server.br_deploy.in_window(world.tick) and guard < 600:
		_tick(1)
		guard += 1
	server.local_command = _jump_command()
	_tick(1)
	server.local_command = null
	assert_eq(_host().state.move_state, Move.FALL, "jumped out")
	var saw_glide := false
	var max_down := 0.0
	guard = 0
	while _host().state.is_deploying() and guard < 3000:
		_tick(1)
		guard += 1
		max_down = maxf(max_down, -_host().state.velocity.y)
		saw_glide = saw_glide or _host().state.move_state == Move.GLIDE
	assert_true(saw_glide, "the canopy opened")
	assert_gt(max_down, 20.0, "free fall is fast")
	assert_false(_host().state.is_deploying(), "touched down or was put back on a spawn")
	assert_gt(_host().state.position.y, -5.0, "never under the map")


func test_jump_outside_the_window_is_refused() -> void:
	_begin()
	assert_false(server.br_deploy.in_window(world.tick), "the route starts outside the play area")
	server.local_command = _jump_command()
	_tick(2)
	server.local_command = null
	assert_eq(_host().state.move_state, Move.TRANSPORT)


func test_whole_match_deployment_ends_with_everybody_landed_and_zone_started() -> void:
	_begin()
	var guard := 0
	while (server.br_deploy != null or _any_deploying()) and guard < 8000:
		_tick(5)
		guard += 5
	assert_null(server.br_deploy, "the helicopter finished")
	assert_false(_any_deploying(), "everybody landed (bots and the ejected host)")
	assert_ne(server.br_zone.phase, BattleRoyaleDirector.Phase.WAITING, "the zone started")
	for id: int in world.players:
		assert_gt(world.players[id].state.position.y, -5.0, "player %d is on the map" % id)
		assert_true(world.players[id].state.alive)


func test_weapons_are_off_in_the_air() -> void:
	_begin()
	var c := PlayerCommand.new()
	c.tick = world.tick
	c.held = PlayerCommand.Held.FIRE
	server.local_command = c
	var mag := _host().state.mag[0]
	_tick(10)
	server.local_command = null
	assert_eq(_host().state.mag[0], mag, "no shots from the helicopter")


func test_a_rider_who_disconnects_does_not_block_the_flight() -> void:
	_begin()
	var bot_id: int = server.bots.keys()[0]
	server.remove_bot(bot_id)
	var guard := 0
	while server.br_deploy != null and guard < 8000:
		_tick(5)
		guard += 5
	assert_null(server.br_deploy)
	assert_false(server.br_roster.alive_ids.get(bot_id, false))


func _any_deploying() -> bool:
	for id: int in world.players:
		if world.players[id].state.is_deploying():
			return true
	return false
