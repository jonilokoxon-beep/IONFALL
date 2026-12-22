extends GutTest
const MatchScript := preload("res://game/match.gd")
## The full-screen battle royale result: winner/eliminated title, placement and
## the local player's real numbers.


func _results(winner: int) -> Dictionary:
	return {"mode": GameMode.BR, "winner": winner, "team_scores": PackedInt32Array([0, 0]), "players": [
		{"id": 1, "name": "A", "bot": false, "score": 3, "kills": 2, "deaths": 1, "assists": 0, "shots": 10, "hits": 5, "damage_dealt": 240, "best_streak": 2},
		{"id": 2, "name": "B", "bot": true, "score": 4, "kills": 5, "deaths": 0, "assists": 0, "shots": 0, "hits": 0, "damage_dealt": 500, "best_streak": 5}]}


func test_placement_ranks_by_score() -> void:
	assert_eq(BrResultsScreen.placement_of(_results(2), 1), 2)
	assert_eq(BrResultsScreen.placement_of(_results(2), 2), 1)


func test_defeat_shows_placement_and_stats() -> void:
	var s := BrResultsScreen.new()
	add_child_autofree(s)
	s.show_results(_results(2), 1, 2)
	assert_true(s.visible)
	assert_false(s.won())
	assert_eq(s._title.text, tr("BR_DEFEAT_BIG"))
	assert_eq(s._place.text, "#2 / 2")
	assert_eq(s._stats.get_child_count(), 4)
	var texts := []
	for t in s._stats.get_children():
		texts.append((t.get_child(0).get_child(0) as Label).text)
	assert_eq(texts, ["2", "240", "50%", "2"])


func test_victory_and_buttons() -> void:
	var s := BrResultsScreen.new()
	add_child_autofree(s)
	s.show_results(_results(1), 1, 1)
	assert_true(s.won())
	assert_eq(s._title.text, tr("BR_VICTORY_BIG"))
	watch_signals(s)
	s._again.pressed.emit()
	assert_signal_emitted(s, "play_again")
	s.set_countdown(7)
	assert_true(s._footer.text.contains("7"))


func test_touch_buttons_follow_the_deployment_state() -> void:
	assert_eq(MatchScript._deploy_mode_of(_state(PlayerSimState.Move.TRANSPORT)), "ride")
	assert_eq(MatchScript._deploy_mode_of(_state(PlayerSimState.Move.FALL)), "fall")
	assert_eq(MatchScript._deploy_mode_of(_state(PlayerSimState.Move.GLIDE)), "glide")
	assert_eq(MatchScript._deploy_mode_of(_state(PlayerSimState.Move.GROUND)), "")
	var t := TouchControls.new()
	add_child_autofree(t)
	t.deploy_mode = "ride"
	assert_eq(t.deploy_caption(), tr("TOUCH_DROP"))
	t.deploy_mode = "fall"
	assert_eq(t.deploy_caption(), tr("TOUCH_CHUTE"))


func _state(m: int) -> PlayerSimState:
	var s := PlayerSimState.new()
	s.move_state = m
	return s
