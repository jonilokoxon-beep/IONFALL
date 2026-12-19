extends GutTest
## Guards the free-to-play rules: everything sold or rewarded is a cosmetic, no
## entry can carry a gameplay stat, nothing is purchasable without a backend,
## and mission stats refer to fields the profile really has.


func test_catalog_entries_are_unique_valid_and_have_only_cosmetic_fields() -> void:
	var seen := {}
	for item in CosmeticStore.all_items():
		assert_false(seen.has(item.id), "duplicate id %s" % item.id)
		seen[item.id] = true
		for key: String in item:
			assert_true(CosmeticStore.ALLOWED_FIELDS.has(key), "%s has non-cosmetic field '%s'" % [item.id, key])
		assert_true(CosmeticStore.TYPES.has(item.type), "%s has unknown type %s" % [item.id, item.type])
		assert_true(bool(item.cosmetic_only), "%s must be cosmetic" % item.id)
		assert_true(int(item.price_coins) >= 0, "%s has a negative price" % item.id)
		assert_true(CosmeticInventory.SLOT_BY_TYPE.has(item.type), "%s type has no equip slot" % item.id)


func test_founder_items_are_free_of_a_price_and_flagged() -> void:
	var founder := 0
	for item in CosmeticStore.all_items():
		if CosmeticStore.is_founder_item(item):
			founder += 1
			assert_eq(int(item.price_coins), 0, "founder items are not sold for coins")
	assert_gte(founder, 4, "founder armor, emblem, title and camo exist")


func test_payments_stay_disabled() -> void:
	assert_false(CosmeticStore.PAYMENT_ENABLED)
	for bundle in Bundles.all_bundles():
		assert_false(bool(bundle.purchasable), "%s must not be purchasable without a backend" % bundle.id)


# --- Season pass ---

func test_the_current_season_is_valid_and_cosmetic_only() -> void:
	var season := SeasonPass.current()
	assert_false(season.is_empty(), "one season is active")
	assert_eq(SeasonPass.validate(season), PackedStringArray(), "no validation errors")
	for season_data: Dictionary in SeasonPass.SEASONS:
		assert_eq(SeasonPass.validate(season_data), PackedStringArray(), "season %s" % season_data.id)


func test_pass_level_math() -> void:
	var s := SeasonPass.current()
	assert_eq(SeasonPass.level_for_xp(s, -5), 0)
	assert_eq(SeasonPass.level_for_xp(s, 0), 0)
	assert_eq(SeasonPass.level_for_xp(s, 999), 0)
	assert_eq(SeasonPass.level_for_xp(s, 1000), 1)
	assert_eq(SeasonPass.level_for_xp(s, 1999), 1)
	assert_eq(SeasonPass.level_for_xp(s, 10 * 1000 ** 2), int(s.max_level), "capped at max level")
	assert_almost_eq(SeasonPass.level_progress(s, 1500), 0.5, 0.001)
	assert_eq(SeasonPass.level_progress(s, 99999), 1.0, "full at the cap")
	assert_eq(SeasonPass.level_for_xp({}, 5000), 0, "no season, no level")


func test_free_track_never_lists_premium_rewards() -> void:
	var s := SeasonPass.current()
	var free_only := SeasonPass.unlocked_rewards(s, int(s.max_level), false)
	var with_premium := SeasonPass.unlocked_rewards(s, int(s.max_level), true)
	assert_gt(free_only.size(), 0)
	assert_gt(with_premium.size(), free_only.size())
	for r in free_only:
		assert_eq(r.track, "free")
	assert_eq(SeasonPass.unlocked_rewards(s, 0, true).size(), 0, "level 0 unlocks nothing")
	assert_eq(SeasonPass.unlocked_rewards(s, 2, true).size(), 1, "level 2 unlocks its one free reward")


func test_validator_rejects_unsafe_seasons() -> void:
	var bad := {"id": "x", "max_level": 5, "xp_per_level": 100, "rewards": {
		1: {"free": "not_in_catalog", "premium": ""},
		2: {"free": "founder_sentinel", "premium": "desert_camo"},
		3: {"free": "desert_camo", "premium": ""},
		9: {"free": "", "premium": "iron_emblem"},
	}}
	var errors := SeasonPass.validate(bad)
	var text := "\n".join(errors)
	assert_string_contains(text, "not_in_catalog")
	assert_string_contains(text, "founder-exclusive")
	assert_string_contains(text, "appears twice")
	assert_string_contains(text, "outside")
	assert_gt(SeasonPass.validate({}).size(), 0)


# --- Missions ---

func test_mission_stats_exist_in_the_real_profile() -> void:
	var stats: Dictionary = ProfileData.fresh().data.stats
	var ids := {}
	for m in Missions.all_missions():
		assert_false(ids.has(m.id), "duplicate mission %s" % m.id)
		ids[m.id] = true
		var node: Variant = stats
		for key in str(m.stat).split("."):
			assert_true(typeof(node) == TYPE_DICTIONARY and (node as Dictionary).has(key), "%s: stat '%s' exists" % [m.id, m.stat])
			node = (node as Dictionary)[key]
		assert_gt(int(m.target), 0)
		assert_gt(int(m.xp), 0)
		assert_true(["daily", "weekly", "season"].has(m.period))


func test_mission_progress_and_completion() -> void:
	var stats := {"wins": 5, "vs_bots": {"kills": 10, "deaths": 1, "assists": 0}}
	assert_eq(Missions.stat_value(stats, "vs_bots.kills"), 10)
	assert_eq(Missions.stat_value(stats, "vs_bots.missing"), 0)
	assert_eq(Missions.stat_value(stats, "nope.deeper"), 0)
	var veteran := Missions.mission_by_id("m_veteran")
	assert_true(Missions.is_complete(veteran, stats))
	var hunter := Missions.mission_by_id("m_bot_hunter")
	assert_false(Missions.is_complete(hunter, stats))
	assert_eq(Missions.progress(hunter, stats), 10)
	assert_eq(Missions.progress(veteran, {"wins": 999}), 5, "progress is capped at the target")
	assert_true(Missions.mission_by_id("nope").is_empty())


# --- Bundles ---

func test_bundles_are_cosmetic_and_the_founder_pack_is_founder_only() -> void:
	for bundle in Bundles.all_bundles():
		assert_eq(Bundles.validate(bundle), PackedStringArray(), "bundle %s" % bundle.id)
	var pack := Bundles.bundle_by_id("founder_pack")
	assert_false(pack.is_empty())
	for item_id in pack.items:
		assert_true(CosmeticStore.is_founder_item(CosmeticStore.item_by_id(str(item_id))), "%s is founder" % item_id)
	assert_gt(Bundles.validate({"items": ["not_in_catalog"]}).size(), 0)
	assert_gt(Bundles.validate({"items": []}).size(), 0)
	assert_gt(Bundles.validate({"items": ["desert_camo"], "purchasable": true}).size(), 0, "no sale while payments are off")


# --- Local inventory hardening ---

func test_sanitize_drops_tampered_inventory_entries() -> void:
	var dirty := {
		"owned": ["desert_camo", "desert_camo", "godmode_skin", "crimson_armor"],
		"equipped": {"weapon": "desert_camo", "armor": "obsidian_plate", "soldier": "desert_camo", "effect": "not_owned"},
	}
	var clean := CosmeticInventory.sanitize_data(dirty)
	assert_eq(clean.owned, ["desert_camo", "crimson_armor"], "unknown and duplicate ids removed")
	assert_eq(clean.equipped, {"weapon": "desert_camo"}, "unowned, wrong-slot and unknown entries removed")
	assert_eq(CosmeticInventory.sanitize_data({}), {"owned": [], "equipped": {}})


func test_a_tampered_save_is_cleaned_when_loaded() -> void:
	var profile := ProfileData.fresh()
	profile.data.cosmetics = {"owned": ["desert_camo", "free_money_skin"], "equipped": {"weapon": "free_money_skin"}}
	var parsed := ProfileData.from_text(profile.to_text())
	assert_false(parsed.is_empty())
	assert_eq(CosmeticInventory.owned_ids(parsed.profile), PackedStringArray(["desert_camo"]))
	assert_eq(CosmeticInventory.equipped_id(parsed.profile, "weapon"), "")


func test_visual_effect_items_equip_into_their_own_slot() -> void:
	var profile := ProfileData.fresh()
	assert_true(CosmeticInventory.unlock_local(profile, "ember_tint"))
	assert_true(CosmeticInventory.equip(profile, "ember_tint"))
	assert_eq(CosmeticInventory.equipped_id(profile, "effect"), "ember_tint")
	assert_true(CosmeticInventory.unequip(profile, "effect"))
