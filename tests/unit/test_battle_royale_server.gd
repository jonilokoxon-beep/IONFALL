extends GutTest
## Battle royale wired into the server: no respawns, the toxic zone hurts and
## kills outside the circle, eliminations are permanent, the last survivor wins
## and the match restarts with a fresh roster.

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


func test_mode_is_registered_and_no_respawn() -> void:
	assert_eq(GameMode.IDS[GameMode.BR], "br")
	assert_eq(GameMode.NAME_KEYS.size(), GameMode.IDS.size())
	assert_eq(GameMode.CHIP_KEYS.size(), GameMode.IDS.size())
	assert_eq(world.respawn_ticks, GameMode.NEVER_RESPAWN)
	assert_false(world.friendly_fire)


func test_match_starts_with_every_contestant_alive() -> void:
	_begin()
	assert_eq(server.phase, MatchPhase.PLAYING)
	assert_not_null(server.br_roster)
	assert_eq(server.br_roster.remaining_players(), 4)
	assert_eq(server.br_roster.state, BattleRoyaleRoster.State.ACTIVE)


func test_zone_damages_players_outside_it() -> void:
	_begin()
	var bot_id: int = server.bots.keys()[0]
	var bot: SimPlayer = world.players[bot_id]
	world.teleport(bot, Vector3(5000, 2, 5000))
	bot.state.spawn_protection_ticks = 0
	var before := bot.state.health + bot.state.shield
	_tick(30)
	assert_lt(bot.state.health + bot.state.shield, before, "standing outside the zone hurts")
	var host: SimPlayer = world.players[ServerSession.LOCAL_PLAYER_ID]
	assert_eq(host.state.health, Balance.PLAYER.max_health, "inside the zone: untouched")


func test_zone_kills_are_permanent_and_last_survivor_wins() -> void:
	_begin()
	for id: int in server.bots.keys():
		world.teleport(world.players[id], Vector3(5000, 2, 5000))
	var guard := 0
	while server.phase == MatchPhase.PLAYING and guard < 60 * 60:
		_tick(30)
		guard += 30
	assert_eq(server.phase, MatchPhase.POST_MATCH, "the match ended")
	assert_eq(server.last_winner, ServerSession.LOCAL_PLAYER_ID, "the one inside the zone survives")
	assert_true(world.players[ServerSession.LOCAL_PLAYER_ID].state.alive)
	for id: int in server.bots.keys():
		assert_false(world.players[id].state.alive, "eliminated bots never respawn")
	assert_eq(server.br_roster.placement_by_id[ServerSession.LOCAL_PLAYER_ID], 1)
	_tick(Balance.MODES.post_match_ticks / 2)
	for id: int in server.bots.keys():
		assert_false(world.players[id].state.alive, "still down after the match is over")


func test_new_match_after_results_has_a_fresh_roster() -> void:
	_begin()
	for id: int in server.bots.keys():
		world.teleport(world.players[id], Vector3(5000, 2, 5000))
	var guard := 0
	while server.phase == MatchPhase.PLAYING and guard < 60 * 60:
		_tick(30)
		guard += 30
	_tick(Balance.MODES.post_match_ticks + 5)
	assert_eq(server.phase, MatchPhase.COUNTDOWN, "the next match is counting down")
	assert_null(server.br_roster)
	_tick(Balance.MODES.countdown_ticks + 5)
	assert_eq(server.phase, MatchPhase.PLAYING)
	assert_eq(server.br_roster.remaining_players(), 4, "everyone is back")
	for id: int in world.players:
		assert_true(world.players[id].state.alive)


func test_disconnected_player_is_eliminated() -> void:
	_begin()
	var bot_id: int = server.bots.keys()[0]
	server.remove_bot(bot_id)
	_tick(2)
	assert_eq(server.br_roster.remaining_players(), 3)
	assert_false(bool(server.br_roster.alive_ids[bot_id]))


func test_scaled_phases_fit_the_arena() -> void:
	var phases := BattleRoyaleDirector.scaled_phases(100.0, 0.5)
	assert_eq(phases.size(), BattleRoyaleDirector.DEFAULT_PHASES.size())
	assert_almost_eq(float(phases[0].radius), 62.0, 0.001)
	var prev := 100.0
	for ph: Dictionary in phases:
		assert_lt(float(ph.radius), prev)
		prev = ph.radius
	assert_true(BattleRoyaleDirector.new().configure(Vector2.ZERO, 100.0, phases))


func test_zone_goes_over_the_wire_and_matches_the_server() -> void:
	_begin()
	_tick(20)
	var zone := server.zone_snapshot()
	assert_false(zone.is_empty())
	var snap := Snapshot.new()
	snap.id = 7
	snap.zone = zone
	var back := Snapshot.decode(snap.encode({}, []), {})
	assert_not_null(back)
	assert_eq(back.zone.alive, 4)
	assert_eq(back.zone.phase, zone.phase)
	assert_eq(back.zone.index, zone.index)
	assert_almost_eq(float(back.zone.r), float(zone.r), 0.01)
	assert_almost_eq(float(back.zone.tcx), float(zone.tcx), 0.01)
	var plain := Snapshot.decode(Snapshot.new().encode({}, []), {})
	assert_true(plain.zone.is_empty(), "other modes carry no zone")


func test_other_modes_have_no_zone() -> void:
	var s2 := ServerSession.new()
	s2.game_mode = GameMode.FFA
	add_child_autofree(s2)
	s2.start(-1, SimHarness.MOVEMENT, SimHarness.loadout(), TestArenaLayout.spawn_points())
	assert_true(s2.zone_snapshot().is_empty())
	assert_null(s2.br_roster)
