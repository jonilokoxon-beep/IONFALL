class_name LootTable
extends RefCounted
## What the ground holds in a battle royale. Pure and seeded: the same seed gives
## the same loot everywhere, and the server is the only one that rolls it.
## Item codes are SimWorld item kinds: a Weapons index, or a negative supply.

const ITEM_GRENADE := -1
const ITEM_SHIELD := -2  ## Shield Cell: refills 50 shield
const ITEM_MEDKIT := -3  ## Medkit: heals 50 health
const SUPPLY_AMOUNT := 50.0

enum Rarity { COMMON, UNCOMMON, RARE, EPIC }
const RARITY_WEIGHTS := [58, 27, 11, 4]
const RARITY_KEYS := ["common", "uncommon", "rare", "epic"]

## Per rarity: item (weapon id, or a supply code) and its weight.
const TABLE := [
	[[&"mag_pistol", 3], [&"flux_smg", 4], [ITEM_SHIELD, 4], [ITEM_GRENADE, 3]],
	[[&"pulse_rifle", 4], [&"burst_rifle", 3], [ITEM_MEDKIT, 3], [ITEM_SHIELD, 2]],
	[[&"scatter_gun", 3], [&"arc_launcher", 2], [ITEM_MEDKIT, 2]],
	[[&"rail_sniper", 1]],
]


static func rarity_of_item(item: int) -> int:
	for r in TABLE.size():
		for e: Array in TABLE[r]:
			if _code(e[0]) == item:
				return r
	return Rarity.COMMON


static func _code(entry: Variant) -> int:
	return Weapons.index_of(entry) if entry is StringName else int(entry)


## One item code and its rarity tier.
static func roll(rng: RandomNumberGenerator) -> Dictionary:
	var r := _pick(rng, RARITY_WEIGHTS)
	var entries: Array = TABLE[r]
	var weights: Array = []
	for e: Array in entries:
		weights.append(e[1])
	var e: Array = entries[_pick(rng, weights)]
	return {"item": _code(e[0]), "rarity": r}


static func _pick(rng: RandomNumberGenerator, weights: Array) -> int:
	var total := 0
	for w: int in weights:
		total += w
	var x := rng.randi_range(0, total - 1)
	for i in weights.size():
		x -= int(weights[i])
		if x < 0:
			return i
	return weights.size() - 1


## How many items a match of `players` contestants scatters over a zone of
## `radius` metres: dense enough to arm everyone, thin enough that choices matter.
static func count_for(players: int, radius: float) -> int:
	var by_area := int(radius * radius * PI / 450.0)  # about one per 450 m2
	return clampi(maxi(players * 4, by_area), 24, 220)
