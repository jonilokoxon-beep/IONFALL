class_name CosmeticStore
extends RefCounted
## VANTAFRONT cosmetic catalog. Offline-safe foundation only: no real-money
## purchases, premium currency grants, or authoritative online inventory.
## All products are cosmetic; catalog prices are display metadata until a
## trusted backend and payment provider are integrated.

const PAYMENT_ENABLED := false
const CATALOG := [
	{"id":"founder_sentinel","name":"Founder Sentinel","type":"soldier_skin","rarity":"founder","price_coins":0,"currency":"VFC","cosmetic_only":true,"description":"Exclusive founder-style armor look. Not currently for sale."},
	{"id":"desert_camo","name":"Red Canyon Camo","type":"weapon_camo","rarity":"rare","price_coins":800,"currency":"VFC","cosmetic_only":true,"description":"Desert-inspired weapon finish."},
	{"id":"iron_emblem","name":"Iron Vanguard","type":"emblem","rarity":"uncommon","price_coins":250,"currency":"VFC","cosmetic_only":true,"description":"A profile emblem for your player card."},
	{"id":"frontier_title","name":"Frontier Pioneer","type":"player_title","rarity":"uncommon","price_coins":300,"currency":"VFC","cosmetic_only":true,"description":"A cosmetic title displayed beside your name."},
	{"id":"crimson_armor","name":"Crimson Armor","type":"armor_skin","rarity":"epic","price_coins":1200,"currency":"VFC","cosmetic_only":true,"description":"A bold red armor appearance."}
]

static func all_items() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in CATALOG:
		out.append(item.duplicate(true))
	return out

static func item_by_id(item_id: String) -> Dictionary:
	for item in CATALOG:
		if str(item.id) == item_id:
			return item.duplicate(true)
	return {}

static func is_cosmetic(item_id: String) -> bool:
	var item := item_by_id(item_id)
	return not item.is_empty() and bool(item.get("cosmetic_only", false))

static func purchase_status() -> String:
	return "REAL_MONEY_PURCHASES_DISABLED_BACKEND_REQUIRED"
