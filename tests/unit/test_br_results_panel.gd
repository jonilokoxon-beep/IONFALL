extends GutTest
## The results panel for Battle Royale shows placement: a victory for the
## winner, "Eliminated - #N" and "N of M" for everybody else.


func _results(winner: int) -> Dictionary:
	var players := []
	for i in 5:
		players.append({"id": i + 1, "name": "P%d" % (i + 1), "bot": i > 0, "score": 50 - i * 10, "team": 255,
				"kills": 0, "deaths": 0, "assists": 0, "shots": 0, "hits": 0, "damage_dealt": 0})
	return {"mode": GameMode.BR, "winner": winner, "winner_team": GameMode.NO_TEAM, "players": players,
			"team_scores": PackedInt32Array([0, 0])}


func test_winner_sees_victory() -> void:
	var panel := MatchPanel.new()
	add_child_autofree(panel)
	panel.show_results(_results(1), 1)
	assert_true(panel.title.text.contains("LAST ONE STANDING"), panel.title.text)
	assert_true(panel.footer.text.contains("1 of 5"), panel.footer.text)


func test_eliminated_player_sees_placement() -> void:
	var panel := MatchPanel.new()
	add_child_autofree(panel)
	panel.show_results(_results(1), 4)
	assert_true(panel.title.text.contains("#4"), panel.title.text)
	assert_true(panel.footer.text.contains("4 of 5"), panel.footer.text)
