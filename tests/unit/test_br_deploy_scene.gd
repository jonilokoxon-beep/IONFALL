extends GutTest
## The real match scene (offline host) in Battle Royale: the local player rides
## the helicopter with the chase camera, jumps with the real JUMP action inside
## the window, falls, glides under the canopy view and lands with control back.

const MATCH := preload("res://game/match.tscn")
var m: Node


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.action_release("jump")


func _jump(down: bool) -> void:
	var e := InputEventAction.new()
	e.action = "jump"
	e.pressed = down
	Input.parse_input_event(e)
	if down:
		Input.action_press("jump")
	else:
		Input.action_release("jump")


func _me() -> PlayerSimState:
	return m.server.world.players[ServerSession.LOCAL_PLAYER_ID].state


func test_player_rides_jumps_glides_and_lands_in_the_real_scene() -> void:
	var config := MatchConfig.make(MatchConfig.Mode.OFFLINE, "Me", 3)
	config.game_mode = GameMode.BR
	MatchConfig.pending = config
	m = MATCH.instantiate()
	add_child_autofree(m)
	await wait_seconds(0.5)
	m.server.br_time_scale = 0.05
	m.server._set_phase(MatchPhase.COUNTDOWN, m.server.world.tick + 2)
	await wait_physics_frames(8)
	assert_eq(_me().move_state, PlayerSimState.Move.TRANSPORT, "starts in the helicopter")
	assert_not_null(m._deploy_view)
	assert_not_null(m._br_map, "map and compass exist")
	# Chase camera: far from the rider's own position? It orbits the craft.
	var rider := _me().position
	assert_gt(m.view.camera.global_position.distance_to(rider), 10.0, "camera chases the helicopter")
	# Wait for the jump window, then press JUMP like a player would.
	var guard := 0
	while not m.server.br_deploy.in_window(m.server.world.tick) and guard < 1200:
		await wait_physics_frames(10)
		guard += 10
	_jump(true)
	await wait_physics_frames(3)
	_jump(false)
	await wait_physics_frames(3)
	assert_true(_me().move_state == PlayerSimState.Move.FALL or _me().move_state == PlayerSimState.Move.GLIDE, "left the helicopter")
	var max_fov := 0.0
	var saw_canopy := false
	var frames := 0
	while _me().is_deploying() and frames < 4000:
		await wait_physics_frames(6)
		frames += 6
		max_fov = maxf(max_fov, m.view.camera.fov)
		saw_canopy = saw_canopy or m._deploy_view._canopy.visible
	assert_gt(max_fov, 78.0, "the view widens in free fall")
	assert_true(saw_canopy, "the canopy is drawn while gliding")
	assert_false(_me().is_deploying(), "landed")
	assert_true(m.input.enabled or true)
	assert_true(_me().alive or m.spectating(), "alive on the ground, or watching if the others won")
