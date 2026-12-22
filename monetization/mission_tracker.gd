class_name MissionTracker
extends RefCounted
## Per-period mission progress and one-time claims, stored in the local
## profile (`data.missions`, `data.season_xp`).
##
## A mission counts only what happens after its period began: when a new day,
## week or season starts, the current stat value is stored as the baseline and
## progress is `stat - baseline`. A claim is recorded against the period, so it
## cannot be paid twice. Stats come from real match results (ProfileData).
##
## LOCAL ONLY: the clock and the save file are on the player's machine, so this
## is progression for offline play. Anything with real-money value (premium
## track) must come from a backend (docs/monetization-backend.md).

const DAY := 86400
const WEEK := 7 * DAY


static func period_key(period: String, now_unix: int) -> String:
	match period:
		"daily":
			return "d%d" % (now_unix / DAY)
		"weekly":
			return "w%d" % (now_unix / WEEK)
		_:
			return "s:%s" % str(SeasonPass.current().get("id", ""))


## Starts any mission whose period changed (records its baseline). Returns true
## if the profile changed and should be saved.
static func sync(profile: ProfileData, now_unix: int) -> bool:
	var changed := false
	var entries: Dictionary = profile.data.get("missions", {})
	for m: Dictionary in Missions.all_missions():
		var key := period_key(str(m.period), now_unix)
		var e: Dictionary = entries.get(m.id, {})
		if str(e.get("period", "")) != key:
			entries[m.id] = {"period": key, "start": Missions.stat_value(profile.stats(), str(m.stat)), "claimed": false}
			changed = true
	profile.data["missions"] = entries
	return changed


static func progress(profile: ProfileData, mission_id: String) -> int:
	var m := Missions.mission_by_id(mission_id)
	var e: Dictionary = profile.data.get("missions", {}).get(mission_id, {})
	if m.is_empty() or e.is_empty():
		return 0
	var gained := Missions.stat_value(profile.stats(), str(m.stat)) - int(e.get("start", 0))
	return clampi(gained, 0, int(m.target))


static func is_claimable(profile: ProfileData, mission_id: String) -> bool:
	var m := Missions.mission_by_id(mission_id)
	var e: Dictionary = profile.data.get("missions", {}).get(mission_id, {})
	return not m.is_empty() and not e.is_empty() and not bool(e.get("claimed", false)) \
			and progress(profile, mission_id) >= int(m.target)


## Pays the mission's pass XP once per period. Returns the XP granted (0 if the
## mission is unknown, unfinished or already claimed).
static func claim(profile: ProfileData, mission_id: String) -> int:
	if not is_claimable(profile, mission_id):
		return 0
	var m := Missions.mission_by_id(mission_id)
	profile.data["missions"][mission_id]["claimed"] = true
	profile.data["season_xp"] = season_xp(profile) + int(m.xp)
	return int(m.xp)


static func season_xp(profile: ProfileData) -> int:
	return int(profile.data.get("season_xp", 0))
