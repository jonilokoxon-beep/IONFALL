extends GutTest
## Mission periods, baselines and one-time claims.

const T0 := 1_800_000_000


func _profile_with_wins(wins: int) -> ProfileData:
	var p := ProfileData.fresh()
	p.data.stats["wins"] = wins
	return p


func test_progress_counts_only_after_period_start() -> void:
	var p := _profile_with_wins(10)
	MissionTracker.sync(p, T0)
	assert_eq(MissionTracker.progress(p, "m_first_blood"), 0, "old wins do not count")
	p.data.stats["wins"] = 11
	assert_eq(MissionTracker.progress(p, "m_first_blood"), 1)
	assert_true(MissionTracker.is_claimable(p, "m_first_blood"))


func test_claim_pays_once_per_period() -> void:
	var p := _profile_with_wins(0)
	MissionTracker.sync(p, T0)
	p.data.stats["wins"] = 1
	assert_eq(MissionTracker.claim(p, "m_first_blood"), 300)
	assert_eq(MissionTracker.claim(p, "m_first_blood"), 0, "no double payment")
	assert_eq(MissionTracker.season_xp(p), 300)
	MissionTracker.sync(p, T0 + 100)  # same day: nothing resets
	assert_eq(MissionTracker.claim(p, "m_first_blood"), 0)


func test_new_day_resets_daily_but_not_season() -> void:
	var p := _profile_with_wins(0)
	MissionTracker.sync(p, T0)
	p.data.stats["wins"] = 1
	MissionTracker.claim(p, "m_first_blood")
	assert_true(MissionTracker.sync(p, T0 + MissionTracker.DAY))
	assert_false(MissionTracker.is_claimable(p, "m_first_blood"), "new day starts from the current total")
	assert_eq(MissionTracker.progress(p, "m_first_blood"), 0)
	assert_eq(MissionTracker.period_key("season", T0), MissionTracker.period_key("season", T0 + 400 * MissionTracker.DAY))


func test_unknown_and_unfinished_pay_nothing() -> void:
	var p := _profile_with_wins(0)
	MissionTracker.sync(p, T0)
	assert_eq(MissionTracker.claim(p, "nope"), 0)
	assert_eq(MissionTracker.claim(p, "m_veteran"), 0)


func test_saved_profile_roundtrip_keeps_claims() -> void:
	var p := _profile_with_wins(0)
	MissionTracker.sync(p, T0)
	p.data.stats["wins"] = 1
	MissionTracker.claim(p, "m_first_blood")
	var back: Dictionary = ProfileData.from_text(p.to_text())
	assert_false(back.is_empty())
	var q: ProfileData = back.profile
	assert_eq(MissionTracker.season_xp(q), 300)
	assert_false(MissionTracker.is_claimable(q, "m_first_blood"))
