extends GutTest
## An eliminated battle royale player keeps watching the living (never respawns),
## still gets results and XP, and the camera follows someone alive.

const MATCH := preload("res://game/match.tscn")
var m: Node


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _start_br() -> void:
	var config := MatchConfig.make(MatchConfig.Mode.OFFLINE, "Me", 3)
	config.game_mode = GameMode.BR
	MatchConfig.pending = config
	m = MATCH.instantiate()
	add_child_autofree(m)
	await wait_seconds(0.5)
	m.server.br_time_scale = 0.02
	m.server._set_phase(MatchPhase.COUNTDOWN, m.server.world.tick + 2)
	await wait_physics_frames(6)
	m.server.skip_deployment()


func test_alive_player_is_not_spectating() -> void:
	await _start_br()
	assert_eq(m.server.phase, MatchPhase.PLAYING)
	assert_false(m.spectating())
	assert_true(m.input.enabled)


func test_eliminated_player_watches_someone_alive() -> void:
	await _start_br()
	var world: SimWorld = m.server.world
	var me: SimPlayer = world.players[ServerSession.LOCAL_PLAYER_ID]
	me.state.spawn_protection_ticks = 0
	world.environment_damage(me, 100000.0)
	await wait_physics_frames(4)
	await wait_seconds(0.3)
	assert_true(m.spectating(), "out of the match: watching")
	assert_eq(m.local_id(), ServerSession.LOCAL_PLAYER_ID, "events stay ours")
	assert_ne(m._spec_target, ServerSession.LOCAL_PLAYER_ID)
	assert_true(m._watchable(m._spec_target), "the watched player is alive")
	assert_false(m.input.enabled, "no input while out")
	# The watched player dies: the camera moves to another one still alive.
	var watched: int = m._spec_target
	var victim: SimPlayer = world.players[watched]
	victim.state.spawn_protection_ticks = 0
	world.environment_damage(victim, 100000.0)
	await wait_physics_frames(4)
	await wait_seconds(0.3)
	assert_ne(m._spec_target, watched, "switched away from the fallen player")


func test_eliminated_player_still_earns_the_results_xp() -> void:
	await _start_br()
	var world: SimWorld = m.server.world
	var me: SimPlayer = world.players[ServerSession.LOCAL_PLAYER_ID]
	me.state.spawn_protection_ticks = 0
	world.environment_damage(me, 100000.0)
	await wait_physics_frames(4)
	assert_true(m.spectating())
	var before := Profile.data.xp()
	var row := {"id": ServerSession.LOCAL_PLAYER_ID, "bot": false, "name": "Me", "score": 1, "team": GameMode.NO_TEAM,
			"ticks_played": 3000, "weapon_kills": {}}
	for k in Protocol.RESULT_COUNTERS:
		row[k] = 0
	var results := {"type": "results", "id": "r:br-spectate", "match_id": 1, "result_id": "br-spectate-%d" % Time.get_ticks_usec(),
			"winner": 1001, "duration_ticks": 3000, "humans": 1, "mode": GameMode.BR,
			"winner_team": GameMode.NO_TEAM, "team_scores": PackedInt32Array([0, 0]), "players": [row]}
	m._handle_event(results)
	assert_gt(Profile.data.xp(), before, "eliminated players are paid, unlike pure spectators")
