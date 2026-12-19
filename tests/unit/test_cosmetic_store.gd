extends GutTest
## Store catalog and offline inventory must remain cosmetic-only.

func test_catalog_has_a_real_selection_of_cosmetics() -> void:
	assert_gte(CosmeticStore.item_count(), 16, "store should not feel like a five-item placeholder")
	for item in CosmeticStore.all_items():
		assert_true(bool(item.get("cosmetic_only", false)), "catalog item must be cosmetic")
		assert_false(str(item.id).is_empty())


func test_unknown_item_is_not_valid() -> void:
	assert_true(CosmeticStore.item_by_id("not_a_real_item").is_empty())
	assert_false(CosmeticStore.is_cosmetic("not_a_real_item"))


func test_real_money_is_disabled_without_backend() -> void:
	assert_false(CosmeticStore.PAYMENT_ENABLED)
	assert_eq(CosmeticStore.purchase_status(), "REAL_MONEY_PURCHASES_DISABLED_BACKEND_REQUIRED")


func test_inventory_unlock_equip_and_persistence_shape() -> void:
	var profile := ProfileData.fresh()
	assert_true(CosmeticInventory.unlock_local(profile, "desert_camo"))
	assert_true(CosmeticInventory.is_owned(profile, "desert_camo"))
	assert_false(CosmeticInventory.unlock_local(profile, "desert_camo"), "duplicate unlock rejected")
	assert_false(CosmeticInventory.equip(profile, "crimson_armor"), "unowned item cannot equip")
	assert_true(CosmeticInventory.equip(profile, "desert_camo"))
	assert_eq(CosmeticInventory.equipped_id(profile, "weapon"), "desert_camo")
	var parsed := ProfileData.from_text(profile.to_text())
	assert_false(parsed.is_empty())
	assert_true(CosmeticInventory.is_owned(parsed.profile, "desert_camo"))
	assert_eq(CosmeticInventory.equipped_id(parsed.profile, "weapon"), "desert_camo")


func test_inventory_rejects_non_cosmetic_and_invalid_slots() -> void:
	var profile := ProfileData.fresh()
	assert_false(CosmeticInventory.unlock_local(profile, "not-a-cosmetic"))
	assert_false(CosmeticInventory.unequip(profile, "combat_stats"))
