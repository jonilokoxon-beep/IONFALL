extends GutTest
## Pure deterministic rules tests for the VANTAFRONT Battle Royale zone.
## The server is the only authority; client-side visuals consume snapshots.

var director: BattleRoyaleDirector


func before_each() -> void:
	director = BattleRoyaleDirector.new()
	var phases: Array[Dictionary] = [
		{"radius": 60.0, "warning_ticks": 10, "shrink_ticks": 20, "hold_ticks": 5, "damage_per_second": 4.0},
		{"radius": 20.0, "warning_ticks": 10, "shrink_ticks": 20, "hold_ticks": 0, "damage_per_second": 12.0},
	]
	assert_true(director.configure(Vector2(100.0, 100.0), 100.0, phases, 12345))


func test_starts_with_warning_and_server_tick_snapshot() -> void:
	director.start(50)
	var s := director.snapshot(50)
	assert_eq(s.phase, BattleRoyaleDirector.Phase.WARNING)
	assert_eq(s.server_tick, 50)
	assert_eq(s.seconds_remaining, 10.0 / 60.0)
	assert_eq(s.radius, 100.0)


func test_zone_shrinks_to_target_and_does_not_expand() -> void:
	director.start(0)
	director.advance(10)
	assert_eq(director.phase, BattleRoyaleDirector.Phase.SHRINKING)
	var start_radius := director.current_radius
	director.advance(20)
	assert_lt(director.current_radius, start_radius)
	director.advance(30)
	assert_almost_eq(director.current_radius, 60.0, 0.001)
	assert_eq(director.phase, BattleRoyaleDirector.Phase.HOLDING)


func test_selected_target_is_inside_previous_circle() -> void:
	director.start(0)
	assert_true(director.target_center.distance_to(director.current_center) + director.target_radius <= director.current_radius + 0.001)


func test_toxic_damage_is_zero_inside_and_increases_by_phase() -> void:
	director.start(0)
	assert_eq(director.outside_damage(Vector2(100.0, 100.0), 60), 0.0)
	assert_almost_eq(director.outside_damage(Vector2(500.0, 500.0), 60), 4.0, 0.001)
	director.advance(35) # first shrink + hold end, next warning
	assert_eq(director.phase_index, 1)
	assert_almost_eq(director.outside_damage(Vector2(500.0, 500.0), 60), 12.0, 0.001)


func test_match_can_finish_and_stops_zone_damage() -> void:
	director.start(0)
	director.finish()
	assert_eq(director.phase, BattleRoyaleDirector.Phase.ENDED)
	assert_eq(director.outside_damage(Vector2(500.0, 500.0), 60), 0.0)


func test_invalid_phase_data_is_rejected() -> void:
	assert_false(director.configure(Vector2.ZERO, 100.0, [{"radius": 0.0, "warning_ticks": 1, "shrink_ticks": 1, "hold_ticks": 0, "damage_per_second": 1.0}]))


func test_shrink_is_linear_and_independent_of_call_frequency() -> void:
	var stepped := BattleRoyaleDirector.new()
	var phases: Array[Dictionary] = [{"radius": 60.0, "warning_ticks": 10, "shrink_ticks": 20, "hold_ticks": 5, "damage_per_second": 4.0}]
	assert_true(stepped.configure(Vector2.ZERO, 100.0, phases, 9))
	stepped.start(0)
	for t in range(0, 21):
		stepped.advance(t)
	director.start(0)
	director.advance(20)  # one call, jumping through the warning phase
	var jumped := BattleRoyaleDirector.new()
	assert_true(jumped.configure(Vector2.ZERO, 100.0, phases, 9))
	jumped.start(0)
	jumped.advance(20)
	assert_almost_eq(stepped.current_radius, jumped.current_radius, 0.001, "same radius stepped or jumped")
	assert_almost_eq(jumped.current_radius, 80.0, 0.001, "halfway through a 100 -> 60 shrink")
