extends GutTest
## VANTAFRONT storefront foundation must stay cosmetic-only and offline-safe.

func test_catalog_items_are_cosmetic_only() -> void:
	for item in CosmeticStore.all_items():
		assert_true(bool(item.get("cosmetic_only", false)), "catalog item must be cosmetic")
		assert_false(str(item.id).is_empty())

func test_unknown_item_is_not_valid() -> void:
	assert_true(CosmeticStore.item_by_id("not_a_real_item").is_empty())
	assert_false(CosmeticStore.is_cosmetic("not_a_real_item"))

func test_real_money_is_disabled_without_backend() -> void:
	assert_false(CosmeticStore.PAYMENT_ENABLED)
	assert_eq(CosmeticStore.purchase_status(), "REAL_MONEY_PURCHASES_DISABLED_BACKEND_REQUIRED")
