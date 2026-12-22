class_name Missions
extends RefCounted
## Mission definitions and the pure check "is this mission complete for these
## stats". Stat paths use the real ProfileData stats ("wins", "vs_bots.kills").
##
## Offline, MissionTracker counts real match stats per period and pays pass XP
## once per claim (stored locally). Online, the server
## evaluates missions from its own match results (the client never reports
## progress), rotates daily/weekly sets and pays the pass XP.
## XP here feeds the cosmetic battle pass only.

const MISSIONS := [
	{"id": "m_first_blood", "title": "Win 1 match", "stat": "wins", "target": 1, "xp": 300, "period": "daily"},
	{"id": "m_play_three", "title": "Play 3 matches", "stat": "matches", "target": 3, "xp": 250, "period": "daily"},
	{"id": "m_bot_hunter", "title": "Defeat 25 bots", "stat": "vs_bots.kills", "target": 25, "xp": 400, "period": "daily"},
	{"id": "m_headhunter", "title": "Get 10 headshot kills", "stat": "headshot_kills", "target": 10, "xp": 500, "period": "weekly"},
	{"id": "m_veteran", "title": "Win 5 matches", "stat": "wins", "target": 5, "xp": 800, "period": "weekly"},
	{"id": "m_duelist", "title": "Defeat 20 players", "stat": "vs_players.kills", "target": 20, "xp": 800, "period": "weekly"},
	{"id": "m_streak", "title": "Reach a 7 kill streak", "stat": "best_streak", "target": 7, "xp": 1000, "period": "season"},
]


static func all_missions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Dictionary in MISSIONS:
		out.append(m.duplicate(true))
	return out


static func mission_by_id(mission_id: String) -> Dictionary:
	for m: Dictionary in MISSIONS:
		if str(m.id) == mission_id:
			return m.duplicate(true)
	return {}


## Value at a dotted path ("vs_bots.kills") in a stats dictionary, 0 if absent.
static func stat_value(stats: Dictionary, path: String) -> int:
	var node: Variant = stats
	for key in path.split("."):
		if typeof(node) != TYPE_DICTIONARY or not (node as Dictionary).has(key):
			return 0
		node = (node as Dictionary)[key]
	return int(node) if typeof(node) in [TYPE_INT, TYPE_FLOAT] else 0


static func progress(mission: Dictionary, stats: Dictionary) -> int:
	return clampi(stat_value(stats, str(mission.stat)), 0, int(mission.target))


static func is_complete(mission: Dictionary, stats: Dictionary) -> bool:
	return stat_value(stats, str(mission.stat)) >= int(mission.target)
