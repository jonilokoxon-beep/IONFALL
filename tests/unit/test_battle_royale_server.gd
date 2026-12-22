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
	server.skip_deployment()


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
	assert_not_null(server.br_deploy, "the second match flies the helicopter too")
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


func test_placement_xp_rewards_the_top_ten_only() -> void:
	assert_eq(ProfileData.br_placement_xp(1), 100)
	assert_eq(ProfileData.br_placement_xp(10), 10)
	assert_eq(ProfileData.br_placement_xp(11), 0)
	assert_eq(ProfileData.br_placement_xp(0), 0)


func test_battle_royale_results_pay_placement_once() -> void:
	var rows: Array = []
	for i in 4:
		rows.append({"id": 10 + i, "bot": false, "name": "P%d" % i, "score": 4 - i, "ticks_played": 600, "kills": 0,
				"kills_vs_bots": 0, "deaths": 0, "deaths_vs_bots": 0, "assists": 0, "assists_vs_bots": 0, "suicides": 0,
				"headshot_kills": 0, "shots": 0, "hits": 0, "damage_dealt": 0.0, "damage_taken": 0.0, "best_streak": 0,
				"weapon_kills": {}, "team": GameMode.NO_TEAM})
	var results := {"result_id": "x-1", "players": rows, "winner": 10, "humans": 4, "mode": GameMode.BR}
	var winner := ProfileData.fresh()
	var second := ProfileData.fresh()
	var base := ProfileData.xp_for(rows[0], true, true, 4)
	assert_eq(winner.apply_results(results, 10), base + 100)
	assert_eq(winner.apply_results(results, 10), -1, "idempotent")
	assert_eq(second.apply_results(results, 11), ProfileData.xp_for(rows[1], false, true, 4) + 90)
	var ffa := results.duplicate()
	ffa.mode = GameMode.FFA
	ffa.result_id = "x-2"
	assert_eq(ProfileData.fresh().apply_results(ffa, 10), base, "other modes get no placement bonus")


func test_disconnect_during_helicopter_ride_is_safe() -> void:
	server._set_phase(MatchPhase.COUNTDOWN, world.tick + 2)
	_tick(4)
	assert_not_null(server.br_deploy, "helicopter is flying")
	var ids: Array = server.bots.keys()
	server.remove_bot(ids[0])
	_tick(30)
	# a second one leaves after the first jumps
	var s: PlayerSimState = world.players[ids[1]].state if world.players.has(ids[1]) else null
	if s != null:
		s.move_state = PlayerSimState.Move.FALL
	server.remove_bot(ids[1])
	_tick(60 * 70)  # long enough for the route to end
	assert_null(server.br_deploy, "route finished without a crash")
	assert_false(bool(server.br_roster.alive_ids.get(ids[0], false)))
	assert_false(bool(server.br_roster.alive_ids.get(ids[1], false)))
