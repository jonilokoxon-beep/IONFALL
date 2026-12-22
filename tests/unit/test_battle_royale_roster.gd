extends GutTest

var roster: BattleRoyaleRoster


func before_each() -> void:
	roster = BattleRoyaleRoster.new()


func test_setup_rejects_too_few_or_duplicate_players() -> void:
	assert_false(roster.setup([1]))
	assert_false(roster.setup([1, 1]))
	assert_true(roster.setup([1, 2, 3]))


func test_elimination_is_permanent_and_match_ends_with_winner() -> void:
	assert_true(roster.setup([1, 2, 3]))
	assert_true(roster.start(100))
	assert_true(roster.eliminate(2, 200))
	assert_false(roster.eliminate(2, 201))
	assert_eq(roster.remaining_players(), 2)
	assert_true(roster.eliminate(1, 300))
	assert_eq(roster.state, BattleRoyaleRoster.State.FINISHED)
	assert_eq(roster.winner_id, 3)
	assert_eq(roster.placement_by_id[3], 1)
	assert_eq(roster.placement_by_id[1], 2)
	assert_eq(roster.placement_by_id[2], 3)
	assert_eq(roster.ended_tick, 300)


func test_unknown_player_cannot_be_eliminated() -> void:
	assert_true(roster.setup([1, 2]))
	assert_true(roster.start(0))
	assert_false(roster.eliminate(9, 10))


func test_no_eliminations_before_start_or_after_finish() -> void:
	assert_true(roster.setup([1, 2]))
	assert_false(roster.eliminate(1, 1))
	assert_true(roster.start(0))
	assert_true(roster.eliminate(1, 10))
	assert_false(roster.eliminate(2, 11))


func test_results_are_a_snapshot() -> void:
	assert_true(roster.setup([1, 2]))
	assert_true(roster.start(10))
	var report := roster.results()
	assert_eq(report.remaining, 2)
	assert_eq(report.winner_id, 0)
	assert_eq(report.started_tick, 10)
