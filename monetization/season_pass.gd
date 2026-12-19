class_name SeasonPass
extends RefCounted
## Battle pass data and pure rules: levels from XP, which rewards a given
## level unlocks on the free and premium tracks, and a validator that keeps
## every reward a cosmetic from the catalog (never a gameplay advantage).
##
## This is configuration plus maths. Online, the SERVER owns the player's pass
## XP, level, premium entitlement and claimed rewards; the client only renders
## them. Nothing here grants an item or sells the premium track, and the
## premium track is not purchasable until a backend and a payment provider
## exist (docs/monetization-backend.md).

## Seasons are data: add an entry, flip `active`, no code change. Dates are
## left empty on purpose: the server decides when a season starts and ends.
const SEASONS := [
	{
		"id": "season_0_front_line",
		"name": "Season 0: Front Line",
		"active": true,
		"starts_utc": "",
		"ends_utc": "",
		"max_level": 30,
		"xp_per_level": 1000,
		## level -> reward item ids per track ("" = no reward at that level).
		## Founder-rarity items are never pass rewards.
		"rewards": {
			2: {"free": "ghost_grid", "premium": ""},
			4: {"free": "", "premium": "nightwatch"},
			6: {"free": "iron_emblem", "premium": ""},
			8: {"free": "", "premium": "redline_insignia"},
			10: {"free": "frontier_title", "premium": "desert_camo"},
			14: {"free": "", "premium": "arctic_signal"},
			18: {"free": "", "premium": "stormborn"},
			22: {"free": "", "premium": "emberline"},
			26: {"free": "", "premium": "sandstorm_operator"},
			30: {"free": "", "premium": "sunbreaker"},
		},
	},
]


static func current() -> Dictionary:
	for season: Dictionary in SEASONS:
		if bool(season.get("active", false)):
			return season.duplicate(true)
	return {}


static func season_by_id(season_id: String) -> Dictionary:
	for season: Dictionary in SEASONS:
		if str(season.id) == season_id:
			return season.duplicate(true)
	return {}


## Pass level for an XP total (0 at the start, capped at max_level).
static func level_for_xp(season: Dictionary, xp: int) -> int:
	if season.is_empty() or xp <= 0:
		return 0
	return mini(xp / int(season.xp_per_level), int(season.max_level))


## 0..1 progress through the current level (1.0 at the cap).
static func level_progress(season: Dictionary, xp: int) -> float:
	if season.is_empty():
		return 0.0
	if level_for_xp(season, xp) >= int(season.max_level):
		return 1.0
	return float(maxi(xp, 0) % int(season.xp_per_level)) / float(season.xp_per_level)


## The reward item id at `level` on `track` ("free" or "premium"), or "".
static func reward_at(season: Dictionary, level: int, track: String) -> String:
	if season.is_empty() or not season.rewards.has(level):
		return ""
	return str((season.rewards[level] as Dictionary).get(track, ""))


## Every reward unlocked at `level`. `premium_owned` comes from the server; it
## only decides whether premium rewards are listed here.
static func unlocked_rewards(season: Dictionary, level: int, premium_owned: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if season.is_empty():
		return out
	var levels: Array = season.rewards.keys()
	levels.sort()
	for lv: int in levels:
		if lv > level:
			break
		for track in ["free", "premium"]:
			if track == "premium" and not premium_owned:
				continue
			var item_id := reward_at(season, lv, track)
			if not item_id.is_empty():
				out.append({"level": lv, "track": track, "item_id": item_id})
	return out


## Problems that would make a season unsafe or broken to ship (empty = ok).
static func validate(season: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	if season.is_empty():
		errors.append("empty season")
		return errors
	if int(season.get("max_level", 0)) <= 0 or int(season.get("xp_per_level", 0)) <= 0:
		errors.append("max_level and xp_per_level must be positive")
	var seen := {}
	for level: int in season.rewards:
		if level < 1 or level > int(season.max_level):
			errors.append("reward level %d outside 1..%d" % [level, season.max_level])
		for track: String in season.rewards[level]:
			if track != "free" and track != "premium":
				errors.append("unknown track '%s' at level %d" % [track, level])
				continue
			var item_id := str(season.rewards[level][track])
			if item_id.is_empty():
				continue
			var item := CosmeticStore.item_by_id(item_id)
			if item.is_empty() or not bool(item.get("cosmetic_only", false)):
				errors.append("reward '%s' (level %d) is not a catalog cosmetic" % [item_id, level])
			elif str(item.get("rarity", "")) == "founder":
				errors.append("reward '%s' is founder-exclusive" % item_id)
			if seen.has(item_id):
				errors.append("reward '%s' appears twice" % item_id)
			seen[item_id] = true
	return errors
